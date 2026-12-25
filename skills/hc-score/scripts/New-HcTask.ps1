[CmdletBinding(DefaultParameterSetName = 'Direct')]
param(
    [Parameter(ParameterSetName = 'Direct', Mandatory = $true)][string]$WorkspaceRoot,
    [Parameter(ParameterSetName = 'Direct', Mandatory = $true)][string]$Slug,
    [Parameter(ParameterSetName = 'Direct', Mandatory = $true)][string]$Goal,
    [Parameter(ParameterSetName = 'Direct')][string]$Constraints = '',
    [Parameter(ParameterSetName = 'Direct')][string[]]$AllowedPaths = @(),
    [Parameter(ParameterSetName = 'Direct')][string[]]$ProtectedPaths = @(),
    [Parameter(ParameterSetName = 'Direct')][string]$RecordRoot = '',
    [Parameter(ParameterSetName = 'Direct')][string]$TaskId = '',
    [Parameter(ParameterSetName = 'Direct')][string]$ParentTaskDir = '',
    [Parameter(ParameterSetName = 'Direct')][string]$Slot = '',
    [Parameter(ParameterSetName = 'Direct')][string]$BaseRef = 'HEAD',
    [Parameter(ParameterSetName = 'Direct')][string]$BackupDir = '',
    [Parameter(ParameterSetName = 'Direct')][switch]$PrivatePatches,
    [Parameter(ParameterSetName = 'Direct')][switch]$CoordinatingOnly,
    [Parameter(ParameterSetName = 'Spec', Mandatory = $true)][string]$SpecJson,
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:Utf8NoBom = [Text.UTF8Encoding]::new($false)
$script:EmDash = [string][char]0x2014

function Write-Utf8Lf {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content
    )
    $normalized = $Content -replace "`r`n", "`n" -replace "`r", "`n"
    [IO.File]::WriteAllText($Path, $normalized, $script:Utf8NoBom)
}

function Get-Sha256Hex {
    param([Parameter(Mandatory = $true)][string]$FilePath)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = $null
    try {
        $stream = [IO.File]::OpenRead($FilePath)
        $hashBytes = $sha.ComputeHash($stream)
        return [BitConverter]::ToString($hashBytes).Replace('-', '').ToLowerInvariant()
    }
    finally {
        if ($null -ne $stream) { $stream.Dispose() }
        $sha.Dispose()
    }
}

function Invoke-Git {
    param(
        [Parameter(Mandatory = $true)][string]$RepoDir,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $raw = & git -C $RepoDir @Arguments 2>$null
        $code = $LASTEXITCODE
        $text = ''
        if ($null -ne $raw) {
            $lines = @($raw | ForEach-Object { [string]$_ })
            $text = $lines -join "`n"
        }
        return [pscustomobject]@{
            Ok     = ($code -eq 0)
            Code   = $code
            Output = $text
        }
    }
    catch {
        return [pscustomobject]@{
            Ok     = $false
            Code   = -1
            Output = $_.Exception.Message
        }
    }
    finally {
        $ErrorActionPreference = $prev
    }
}

function Invoke-GitUtf8 {
    param(
        [Parameter(Mandatory = $true)][string]$RepoDir,
        [Parameter(Mandatory = $true)][string]$ArgumentsLine
    )
    $psi = [Diagnostics.ProcessStartInfo]::new('git', ('-C "' + $RepoDir.Replace('"', '\"') + '" ' + $ArgumentsLine))
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $script:Utf8NoBom
    $psi.StandardErrorEncoding = $script:Utf8NoBom
    $psi.CreateNoWindow = $true
    $proc = [Diagnostics.Process]::Start($psi)
    try {
        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $stderrTask = $proc.StandardError.ReadToEndAsync()
        $proc.WaitForExit()
        $out = $stdoutTask.Result
        $err = $stderrTask.Result
        return [pscustomobject]@{
            Ok     = ($proc.ExitCode -eq 0)
            Code   = $proc.ExitCode
            Output = $out
            Error  = $err
        }
    }
    finally {
        $proc.Dispose()
    }
}

function Resolve-CallerPath {
    param([Parameter(Mandatory = $true)][string]$PathText)
    return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PathText)
}

function Assert-NoReparseAncestor {
    param(
        [Parameter(Mandatory = $true)][string]$PathToCheck,
        [Parameter(Mandatory = $true)][string]$Label
    )
    $probe = $PathToCheck
    while ($probe) {
        if (Test-Path -LiteralPath $probe) {
            $pAttrs = [IO.File]::GetAttributes($probe)
            if (($pAttrs -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw ("{0} path component is a reparse point (refused): '{1}'" -f $Label, $probe)
            }
        }
        $nextProbe = Split-Path -Parent $probe
        if (-not $nextProbe -or $nextProbe -eq $probe) { break }
        $probe = $nextProbe
    }
}

function Remove-NewEmptyTaskDir {
    param([string]$DirPath)
    if ([string]::IsNullOrWhiteSpace($DirPath)) { return }
    try {
        if (Test-Path -LiteralPath $DirPath -PathType Container) {
            $items = @([IO.Directory]::GetFileSystemEntries($DirPath))
            if ($items.Count -eq 0) {
                [IO.Directory]::Delete($DirPath, $false)
            }
        }
    }
    catch { }
}

function Normalize-RelPath {
    param([Parameter(Mandatory = $true)][string]$PathText)
    $p = ($PathText.Trim() -replace '\\', '/')
    while ($p.StartsWith('./', [StringComparison]::Ordinal)) {
        $p = $p.Substring(2)
    }
    return $p
}

function Assert-NoReparseInsideBase {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][string]$FullPath,
        [Parameter(Mandatory = $true)][string]$Label
    )
    $baseNorm = $BaseDir.TrimEnd('\', '/')
    $basePrefix = $baseNorm + [IO.Path]::DirectorySeparatorChar
    $targetNorm = [IO.Path]::GetFullPath($FullPath).TrimEnd('\', '/')
    if (-not $targetNorm.StartsWith($basePrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw ("{0} escapes base root '{1}': '{2}'" -f $Label, $baseNorm, $FullPath)
    }
    $relPart = $targetNorm.Substring($basePrefix.Length)
    $parts = @($relPart -split '[\\/]')
    $cur = $baseNorm
    for ($i = 0; $i -lt $parts.Count - 1; $i++) {
        $cur = Join-Path $cur $parts[$i]
        if (Test-Path -LiteralPath $cur) {
            $attrs = [IO.File]::GetAttributes($cur)
            if (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw ("{0} ancestor is a reparse point (refused): '{1}'" -f $Label, $cur)
            }
        }
    }
}

function Test-IsReparsePoint {
    param([Parameter(Mandatory = $true)][string]$FullPath)
    $attrs = [IO.File]::GetAttributes($FullPath)
    return (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Assert-JsonNoDuplicateKeys {
    param([Parameter(Mandatory = $true)][string]$JsonText)
    $len = $JsonText.Length
    $i = 0
    $stack = [Collections.Generic.Stack[object]]::new()
    while ($i -lt $len) {
        $ch = $JsonText[$i]
        if ($ch -eq '{') {
            $stack.Push([Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal))
            $i++
        }
        elseif ($ch -eq '}') {
            if ($stack.Count -gt 0) { $null = $stack.Pop() }
            $i++
        }
        elseif ($ch -eq '[') {
            $stack.Push('array')
            $i++
        }
        elseif ($ch -eq ']') {
            if ($stack.Count -gt 0) { $null = $stack.Pop() }
            $i++
        }
        elseif ($ch -eq '"') {
            $i++
            $sb = [Text.StringBuilder]::new()
            while ($i -lt $len) {
                $sc = $JsonText[$i]
                if ($sc -eq '\') {
                    $i++
                    if ($i -ge $len) { break }
                    $esc = $JsonText[$i]
                    switch ($esc) {
                        '"'  { $null = $sb.Append('"') }
                        '\'  { $null = $sb.Append('\') }
                        '/'  { $null = $sb.Append('/') }
                        'b'  { $null = $sb.Append([char]8) }
                        'f'  { $null = $sb.Append([char]12) }
                        'n'  { $null = $sb.Append([char]10) }
                        'r'  { $null = $sb.Append([char]13) }
                        't'  { $null = $sb.Append([char]9) }
                        'u'  {
                            if ($i + 4 -lt $len) {
                                $hex = $JsonText.Substring($i + 1, 4)
                                try { $null = $sb.Append([char][Convert]::ToInt32($hex, 16)) } catch { $null = $sb.Append('\u' + $hex) }
                                $i += 4
                            }
                        }
                        default { $null = $sb.Append($esc) }
                    }
                    $i++
                }
                elseif ($sc -eq '"') {
                    $i++
                    break
                }
                else {
                    $null = $sb.Append($sc)
                    $i++
                }
            }
            $j = $i
            while ($j -lt $len -and [char]::IsWhiteSpace($JsonText[$j])) { $j++ }
            if ($j -lt $len -and $JsonText[$j] -eq ':' -and $stack.Count -gt 0 -and ($stack.Peek() -is [Collections.Generic.HashSet[string]])) {
                $keyName = $sb.ToString()
                if (-not $stack.Peek().Add($keyName)) {
                    throw ("Duplicate JSON key: '{0}'" -f $keyName)
                }
            }
        }
        else {
            $i++
        }
    }
}

function Expand-CandidateRelPaths {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [string[]]$RelPaths = @(),
        [int]$MaxFiles = 500,
        [int]$MaxDirs = 200
    )
    $baseNorm = $BaseDir.TrimEnd('\', '/')
    $basePrefix = $baseNorm + [IO.Path]::DirectorySeparatorChar
    $expanded = [Collections.Generic.List[string]]::new()
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $visitedDirs = 0

    $addExpanded = {
        param([string]$RelItem)
        if ($seen.Add($RelItem)) {
            if ($expanded.Count -ge $MaxFiles) {
                throw ("Directory expansion exceeded maximum of {0} entries; specify narrower file paths." -f $MaxFiles)
            }
            $expanded.Add($RelItem)
        }
    }

    foreach ($rawRel in @($RelPaths)) {
        if ([string]::IsNullOrWhiteSpace($rawRel)) { continue }
        $normRel = Normalize-RelPath -PathText $rawRel
        if (-not $normRel -or [IO.Path]::IsPathRooted($normRel) -or $normRel -match '^[A-Za-z]:') {
            throw ("Path must be relative to workspace root: '{0}'" -f $rawRel)
        }
        if ($normRel.Equals('.git', [StringComparison]::OrdinalIgnoreCase) -or $normRel.StartsWith('.git/', [StringComparison]::OrdinalIgnoreCase)) {
            continue
        }
        foreach ($seg in @($normRel -split '/')) {
            if ($seg -eq '..' -or $seg -eq '.' -or $seg -eq '') {
                throw ("Path contains disallowed segment (must stay inside workspace): '{0}'" -f $rawRel)
            }
        }
        $fullPath = [IO.Path]::GetFullPath((Join-Path $baseNorm $normRel))
        if (-not $fullPath.StartsWith($basePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw ("Path escapes workspace root: '{0}'" -f $rawRel)
        }
        Assert-NoReparseInsideBase -BaseDir $baseNorm -FullPath $fullPath -Label 'Path'
        if (-not (Test-Path -LiteralPath $fullPath)) {
            & $addExpanded $normRel
            continue
        }
        $attrs = [IO.File]::GetAttributes($fullPath)
        $isDir = (($attrs -band [IO.FileAttributes]::Directory) -ne 0)
        $isReparse = (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0)
        if ($isReparse -or -not $isDir) {
            & $addExpanded $normRel
            continue
        }
        $stack = [Collections.Generic.Stack[string]]::new()
        $stack.Push($fullPath)
        $emittedAny = $false
        while ($stack.Count -gt 0) {
            $visitedDirs++
            if ($visitedDirs -gt $MaxDirs) {
                throw ("Directory expansion exceeded maximum of {0} directories; specify narrower paths." -f $MaxDirs)
            }
            $curDir = $stack.Pop()
            $di = [IO.DirectoryInfo]::new($curDir)
            foreach ($child in @($di.GetFileSystemInfos())) {
                if ($child.Name.Equals('.git', [StringComparison]::OrdinalIgnoreCase)) {
                    continue
                }
                $childFull = [IO.Path]::GetFullPath($child.FullName)
                $childAttrs = [IO.File]::GetAttributes($childFull)
                $childIsDir = (($childAttrs -band [IO.FileAttributes]::Directory) -ne 0)
                $childIsReparse = (($childAttrs -band [IO.FileAttributes]::ReparsePoint) -ne 0)
                $childRel = $childFull.Substring($basePrefix.Length) -replace '\\', '/'
                if ($childIsReparse -or -not $childIsDir) {
                    & $addExpanded $childRel
                    $emittedAny = $true
                }
                else {
                    $stack.Push($childFull)
                }
            }
        }
        if (-not $emittedAny) {
            & $addExpanded $normRel
        }
    }
    return @($expanded)
}

function Get-PathRecord {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][string]$RelPath,
        [string]$Scope = 'workspace',
        [string]$BackupTaskDir = '',
        [Collections.Generic.List[string]]$CreatedFiles = $null,
        [Collections.Generic.List[string]]$CreatedDirs = $null
    )
    $normRel = Normalize-RelPath -PathText $RelPath
    if (-not $normRel -or [IO.Path]::IsPathRooted($normRel) -or $normRel -match '^[A-Za-z]:') {
        throw ("Path must be relative to workspace root: '{0}'" -f $RelPath)
    }
    $segments = @($normRel -split '/')
    foreach ($seg in $segments) {
        if ($seg -eq '..' -or $seg -eq '.' -or $seg -eq '') {
            throw ("Path contains disallowed segment (must stay inside workspace): '{0}'" -f $RelPath)
        }
    }
    $basePrefix = $BaseDir.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $fullPath = [IO.Path]::GetFullPath((Join-Path $BaseDir $normRel))
    if (-not $fullPath.StartsWith($basePrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw ("Path escapes workspace root: '{0}'" -f $RelPath)
    }
    Assert-NoReparseInsideBase -BaseDir $BaseDir -FullPath $fullPath -Label 'Path'
    $exists = Test-Path -LiteralPath $fullPath
    $isDir = $false
    $isReparse = $false
    $sha256 = $null
    $backupPath = $null
    $linkTarget = $null

    if ($exists) {
        $attrs = [IO.File]::GetAttributes($fullPath)
        $isDir = (($attrs -band [IO.FileAttributes]::Directory) -ne 0)
        $isReparse = (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0)
        if ($isReparse) {
            try {
                $itemInfo = Get-Item -LiteralPath $fullPath -Force -ErrorAction Stop
                if ($itemInfo.PSObject.Properties['Target'] -and $null -ne $itemInfo.Target) {
                    $linkTarget = (@($itemInfo.Target) | ForEach-Object { [string]$_ }) -join ', '
                }
            }
            catch {
                $linkTarget = $null
            }
        }
        elseif (-not $isDir) {
            $sha256 = Get-Sha256Hex -FilePath $fullPath
            if ($BackupTaskDir) {
                $backupScopeRoot = Join-Path (Join-Path $BackupTaskDir 'files') $Scope
                $backupPrefix = $backupScopeRoot.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
                $dest = [IO.Path]::GetFullPath((Join-Path $backupScopeRoot $normRel))
                if (-not $dest.StartsWith($backupPrefix, [StringComparison]::OrdinalIgnoreCase)) {
                    $safeRel = $normRel -replace '(^|/)\.\.(?=/|$)', '$1_parent'
                    $dest = [IO.Path]::GetFullPath((Join-Path $backupScopeRoot $safeRel))
                }
                $destParent = Split-Path -Parent $dest
                if (-not (Test-Path -LiteralPath $destParent -PathType Container)) {
                    $missingDirs = [Collections.Generic.List[string]]::new()
                    $dpProbe = $destParent
                    while ($dpProbe -and -not (Test-Path -LiteralPath $dpProbe -PathType Container)) {
                        $missingDirs.Add($dpProbe)
                        $nextDp = Split-Path -Parent $dpProbe
                        if (-not $nextDp -or $nextDp -eq $dpProbe) { break }
                        $dpProbe = $nextDp
                    }
                    New-Item -ItemType Directory -Path $destParent -Force | Out-Null
                    if ($null -ne $CreatedDirs) {
                        for ($mi = $missingDirs.Count - 1; $mi -ge 0; $mi--) {
                            $CreatedDirs.Add($missingDirs[$mi])
                        }
                    }
                }
                $destExisted = Test-Path -LiteralPath $dest -PathType Leaf
                if ($destExisted -and (Test-IsReparsePoint -FullPath $dest)) {
                    throw ("Refused: backup destination is a reparse point: '{0}'" -f $dest)
                }
                [IO.File]::Copy($fullPath, $dest, $true)
                if (-not $destExisted -and $null -ne $CreatedFiles) {
                    $CreatedFiles.Add($dest)
                }
                $backupPath = $dest
            }
        }
    }

    return [ordered]@{
        path             = $normRel
        scope            = $Scope
        exists           = $exists
        is_directory     = $isDir
        is_reparse_point = $isReparse
        link_target      = $linkTarget
        sha256           = $sha256
        backup_path      = $backupPath
    }
}

if ($PSCmdlet.ParameterSetName -eq 'Spec') {
    $specFull = Resolve-CallerPath -PathText $SpecJson
    Assert-NoReparseAncestor -PathToCheck $specFull -Label '-SpecJson'
    if (-not (Test-Path -LiteralPath $specFull -PathType Leaf)) {
        throw "SpecJson file not found: $specFull"
    }
    $specRawText = [IO.File]::ReadAllText($specFull, $script:Utf8NoBom)
    Assert-JsonNoDuplicateKeys -JsonText $specRawText
    $specObj = $specRawText | ConvertFrom-Json -ErrorAction Stop
    if ($null -eq $specObj -or $specObj -isnot [pscustomobject]) {
        throw 'SpecJson root value must be a JSON object.'
    }
    $specAliasMap = [Collections.Hashtable]::new([StringComparer]::Ordinal)
    foreach ($pair in @(
        @('WorkspaceRoot', 'WorkspaceRoot'), @('workspace_root', 'WorkspaceRoot'),
        @('Slug', 'Slug'), @('slug', 'Slug'),
        @('Goal', 'Goal'), @('goal', 'Goal'),
        @('Constraints', 'Constraints'), @('constraints', 'Constraints'),
        @('AllowedPaths', 'AllowedPaths'), @('allowed_paths', 'AllowedPaths'),
        @('ProtectedPaths', 'ProtectedPaths'), @('protected_paths', 'ProtectedPaths'),
        @('RecordRoot', 'RecordRoot'), @('record_root', 'RecordRoot'),
        @('TaskId', 'TaskId'), @('task_id', 'TaskId'),
        @('ParentTaskDir', 'ParentTaskDir'), @('parent_task_dir', 'ParentTaskDir'),
        @('Slot', 'Slot'), @('slot', 'Slot'),
        @('BaseRef', 'BaseRef'), @('base_ref', 'BaseRef'),
        @('BackupDir', 'BackupDir'), @('backup_dir', 'BackupDir'),
        @('PrivatePatches', 'PrivatePatches'), @('private_patches', 'PrivatePatches'),
        @('CoordinatingOnly', 'CoordinatingOnly'), @('coordinating_only', 'CoordinatingOnly'),
        @('Json', 'Json'), @('json', 'Json')
    )) {
        $specAliasMap.Add($pair[0], $pair[1])
    }
    $specValues = [Collections.Hashtable]::new([StringComparer]::Ordinal)
    foreach ($prop in $specObj.PSObject.Properties) {
        if (-not $specAliasMap.ContainsKey($prop.Name)) {
            throw ("Unknown SpecJson property: '{0}'" -f $prop.Name)
        }
        $canon = $specAliasMap[$prop.Name]
        if ($specValues.ContainsKey($canon)) {
            throw ("Duplicate SpecJson property alias for '{0}' ('{1}')" -f $canon, $prop.Name)
        }
        $specValues[$canon] = $prop.Value
    }
    $getSpecString = {
        param([string]$Key, [bool]$Required)
        if (-not $specValues.ContainsKey($Key) -or $null -eq $specValues[$Key]) {
            if ($Required) { throw ("SpecJson missing required string property '{0}'" -f $Key) }
            return ''
        }
        if ($specValues[$Key] -isnot [string]) {
            throw ("SpecJson property '{0}' must be a string" -f $Key)
        }
        $str = [string]$specValues[$Key]
        if ($Required -and [string]::IsNullOrWhiteSpace($str)) {
            throw ("SpecJson property '{0}' must be a non-empty string" -f $Key)
        }
        return $str
    }
    $getSpecStringArray = {
        param([string]$Key)
        if (-not $specValues.ContainsKey($Key) -or $null -eq $specValues[$Key]) {
            return @()
        }
        $rawVal = $specValues[$Key]
        if ($rawVal -is [string]) {
            if ([string]::IsNullOrWhiteSpace($rawVal)) { return @() }
            return @($rawVal)
        }
        if ($rawVal -is [System.Collections.IEnumerable]) {
            $items = [Collections.Generic.List[string]]::new()
            foreach ($el in $rawVal) {
                if ($null -eq $el -or $el -isnot [string]) {
                    throw ("SpecJson property '{0}' must contain only strings" -f $Key)
                }
                $items.Add([string]$el)
            }
            return @($items)
        }
        throw ("SpecJson property '{0}' must be a string array or string" -f $Key)
    }
    $getSpecBool = {
        param([string]$Key)
        if (-not $specValues.ContainsKey($Key)) {
            return $false
        }
        if ($null -eq $specValues[$Key] -or $specValues[$Key] -isnot [bool]) {
            throw ("SpecJson property '{0}' must be a boolean (not null)" -f $Key)
        }
        return [bool]$specValues[$Key]
    }
    $WorkspaceRoot = & $getSpecString 'WorkspaceRoot' $true
    $Slug = & $getSpecString 'Slug' $true
    $Goal = & $getSpecString 'Goal' $true
    $Constraints = & $getSpecString 'Constraints' $false
    $AllowedPaths = @(& $getSpecStringArray 'AllowedPaths')
    $ProtectedPaths = @(& $getSpecStringArray 'ProtectedPaths')
    $RecordRoot = & $getSpecString 'RecordRoot' $false
    $TaskId = & $getSpecString 'TaskId' $false
    $ParentTaskDir = & $getSpecString 'ParentTaskDir' $false
    $Slot = & $getSpecString 'Slot' $false
    $specBaseRef = & $getSpecString 'BaseRef' $false
    $BaseRef = if ([string]::IsNullOrWhiteSpace($specBaseRef)) { 'HEAD' } else { $specBaseRef }
    $BackupDir = & $getSpecString 'BackupDir' $false
    $PrivatePatches = [switch](& $getSpecBool 'PrivatePatches')
    $CoordinatingOnly = [switch](& $getSpecBool 'CoordinatingOnly')
    $specJsonFlag = & $getSpecBool 'Json'
    $Json = [switch]($Json.IsPresent -or $specJsonFlag)
}

$wsFull = (Resolve-CallerPath -PathText $WorkspaceRoot).TrimEnd('\', '/')
if (-not (Test-Path -LiteralPath $wsFull -PathType Container)) {
    throw "WorkspaceRoot does not exist: $wsFull"
}
$defaultHcRoot = [IO.Path]::GetFullPath((Join-Path $wsFull '.hc')).TrimEnd('\', '/')
$hcRootFull = if ([string]::IsNullOrWhiteSpace($RecordRoot)) {
    $defaultHcRoot
}
else {
    (Resolve-CallerPath -PathText $RecordRoot).TrimEnd('\', '/')
}
$isDefaultRecordRoot = $hcRootFull.Equals($defaultHcRoot, [StringComparison]::OrdinalIgnoreCase)

$templatePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'templates\task.md'
if (-not (Test-Path -LiteralPath $templatePath -PathType Leaf)) {
    throw "Template not found: $templatePath"
}

$isChild = (-not [string]::IsNullOrWhiteSpace($ParentTaskDir) -or -not [string]::IsNullOrWhiteSpace($Slot))
if ($isChild -and ([string]::IsNullOrWhiteSpace($ParentTaskDir) -or [string]::IsNullOrWhiteSpace($Slot))) {
    throw 'Both -ParentTaskDir and -Slot are required when creating a child task.'
}
if ($PrivatePatches -and [string]::IsNullOrWhiteSpace($BackupDir)) {
    throw '-PrivatePatches requires -BackupDir (outside shared .hc/).'
}

if (-not $isChild) {
    Assert-NoReparseAncestor -PathToCheck $hcRootFull -Label 'Record root'
}

$backupRootFull = ''
if (-not [string]::IsNullOrWhiteSpace($BackupDir)) {
    $backupRootFull = (Resolve-CallerPath -PathText $BackupDir).TrimEnd('\', '/')
    Assert-NoReparseAncestor -PathToCheck $backupRootFull -Label '-BackupDir'
}

$gitCheck = Invoke-Git -RepoDir $wsFull -Arguments @('rev-parse', '--is-inside-work-tree')
$isGit = ($gitCheck.Ok -and $gitCheck.Output.Trim() -eq 'true')

if (-not $isChild) {
    if (-not (Test-Path -LiteralPath $hcRootFull -PathType Container)) {
        New-Item -ItemType Directory -Path $hcRootFull -Force | Out-Null
    }
    if ($isGit -and $isDefaultRecordRoot) {
        $giPath = Join-Path $hcRootFull '.gitignore'
        if (Test-Path -LiteralPath $giPath) {
            if (Test-IsReparsePoint -FullPath $giPath) {
                throw ("Refused: .gitignore is a reparse point: '{0}'" -f $giPath)
            }
            $giText = [IO.File]::ReadAllText($giPath, $script:Utf8NoBom)
            $giLines = @($giText -split "`r?`n")
            if ($giLines -cnotcontains '*') {
                $prefix = if ($giText.Length -gt 0 -and -not $giText.EndsWith("`n")) { "`n" } else { '' }
                Write-Utf8Lf -Path $giPath -Content ($giText + $prefix + "*`n")
            }
        }
        else {
            Write-Utf8Lf -Path $giPath -Content "*`n"
        }
    }
}

$fullTaskId = $null
$taskDirFull = $null
$parentManifestPath = ''
$parentManifest = $null
$backupTaskDir = ''
$createdTasksParent = $false
$parentManifestUpdated = $false
$origParentManifestBytes = $null
$createdFiles = [Collections.Generic.List[string]]::new()
$createdDirs = [Collections.Generic.List[string]]::new()
$ownedPaths = [Collections.Generic.List[string]]::new()
$ownedPaths.Add('task.md')
$ownedPaths.Add('baseline.json')
$ownedPaths.Add('manifest.json')
$createdAt = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ssK')
$baseline = $null

try {
    if ($isChild) {
        $parentFull = (Resolve-CallerPath -PathText $ParentTaskDir).TrimEnd('\', '/')
        Assert-NoReparseAncestor -PathToCheck $parentFull -Label '-ParentTaskDir'
        $parentManifestPath = Join-Path $parentFull 'manifest.json'
        if (-not (Test-Path -LiteralPath $parentManifestPath -PathType Leaf)) {
            throw "Parent manifest.json not found: $parentManifestPath"
        }
        if (Test-IsReparsePoint -FullPath $parentManifestPath) {
            throw ("Refused: parent manifest.json is a reparse point: '{0}'" -f $parentManifestPath)
        }
        $parentManifestRaw = [IO.File]::ReadAllText($parentManifestPath, $script:Utf8NoBom)
        Assert-JsonNoDuplicateKeys -JsonText $parentManifestRaw
        $parentManifest = $parentManifestRaw | ConvertFrom-Json -ErrorAction Stop
        $parentSchema = if ($parentManifest.PSObject.Properties['schema_version'] -and $null -ne $parentManifest.schema_version) { [int]$parentManifest.schema_version } else { -1 }
        $parentTaskId = if ($parentManifest.PSObject.Properties['task_id'] -and $null -ne $parentManifest.task_id) { [string]$parentManifest.task_id } else { '' }
        $parentManifestDir = if ($parentManifest.PSObject.Properties['task_dir'] -and $null -ne $parentManifest.task_dir) { [IO.Path]::GetFullPath([string]$parentManifest.task_dir).TrimEnd('\', '/') } else { '' }
        if ($parentSchema -ne 1 -or [string]::IsNullOrWhiteSpace($parentTaskId) -or -not $parentManifestDir.Equals($parentFull, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Invalid parent manifest.json: schema_version, task_id, or task_dir mismatch in '$parentManifestPath'"
        }
        $hcRootFull = (Resolve-CallerPath -PathText ([string]$parentManifest.hc_root)).TrimEnd('\', '/')
        Assert-NoReparseAncestor -PathToCheck $hcRootFull -Label 'Record root'
        $safeSlot = ($Slot.Trim().ToLowerInvariant() -replace '[^a-z0-9-]+', '-').Trim('-')
        if (-not $safeSlot) {
            throw "Invalid -Slot value: $Slot"
        }
        $tasksParent = Join-Path $parentFull 'tasks'
        Assert-NoReparseAncestor -PathToCheck $tasksParent -Label 'Child tasks container'
        $candidateDir = Join-Path $tasksParent $safeSlot
        if (Test-Path -LiteralPath $candidateDir) {
            throw "Child task directory already exists: $candidateDir"
        }
        if ($backupRootFull) {
            $hcRootPrefixCheck = $hcRootFull.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
            if ($backupRootFull.Equals($hcRootFull.TrimEnd('\', '/'), [StringComparison]::OrdinalIgnoreCase) -or
                $backupRootFull.StartsWith($hcRootPrefixCheck, [StringComparison]::OrdinalIgnoreCase)) {
                throw '-BackupDir must be outside the shared .hc/ record directory.'
            }
        }
        $fullTaskId = "{0}/{1}" -f $parentTaskId, $safeSlot
        if ($backupRootFull) {
            $safeBackupName = $fullTaskId -replace '[/\\:]', '__'
            $backupTaskDir = [IO.Path]::GetFullPath((Join-Path $backupRootFull $safeBackupName)).TrimEnd('\', '/')
            Assert-NoReparseAncestor -PathToCheck $backupTaskDir -Label '-BackupDir task folder'
            if (Test-Path -LiteralPath $backupTaskDir) {
                throw ("Backup task directory already exists (refused to protect prior recovery evidence): '{0}'" -f $backupTaskDir)
            }
        }
        if (-not (Test-Path -LiteralPath $tasksParent -PathType Container)) {
            $null = [IO.Directory]::CreateDirectory($tasksParent)
            $createdDirs.Add($tasksParent)
            $createdTasksParent = $true
        }
        $null = [IO.Directory]::CreateDirectory($candidateDir)
        $taskDirFull = [IO.Path]::GetFullPath($candidateDir).TrimEnd('\', '/')
        $createdDirs.Add($taskDirFull)
    }
    else {
        if ($backupRootFull) {
            $hcRootPrefixCheck = $hcRootFull.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
            if ($backupRootFull.Equals($hcRootFull.TrimEnd('\', '/'), [StringComparison]::OrdinalIgnoreCase) -or
                $backupRootFull.StartsWith($hcRootPrefixCheck, [StringComparison]::OrdinalIgnoreCase)) {
                throw '-BackupDir must be outside the shared .hc/ record directory.'
            }
        }
        $baseId = if (-not [string]::IsNullOrWhiteSpace($TaskId)) {
            $trimmedId = $TaskId.Trim()
            if ($trimmedId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' -or $trimmedId.Contains('..')) {
                throw ("Invalid -TaskId '{0}': must match ^[A-Za-z0-9][A-Za-z0-9._-]*$ without path separators or '..'." -f $TaskId)
            }
            $trimmedId
        }
        else {
            $cleanSlug = ($Slug.Trim().ToLowerInvariant() -replace '[^a-z0-9-]+', '-').Trim('-')
            if (-not $cleanSlug) { $cleanSlug = 'task' }
            "{0}-{1}" -f (Get-Date -Format 'yyyyMMddHHmmss'), $cleanSlug
        }

        $hcPrefixCheck = $hcRootFull.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
        for ($n = 1; $n -le 99; $n++) {
            $candidateId = if ($n -eq 1) { $baseId } else { "{0}-{1}" -f $baseId, $n }
            $candidateDir = [IO.Path]::GetFullPath((Join-Path $hcRootFull $candidateId))
            if (-not $candidateDir.StartsWith($hcPrefixCheck, [StringComparison]::OrdinalIgnoreCase)) {
                throw ("Resolved task directory escapes record root: '{0}'" -f $candidateDir)
            }
            if (-not (Test-Path -LiteralPath $candidateDir)) {
                if ($backupRootFull) {
                    $safeBackupName = $candidateId -replace '[/\\:]', '__'
                    $candidateBackup = [IO.Path]::GetFullPath((Join-Path $backupRootFull $safeBackupName)).TrimEnd('\', '/')
                    Assert-NoReparseAncestor -PathToCheck $candidateBackup -Label '-BackupDir task folder'
                    if (Test-Path -LiteralPath $candidateBackup) {
                        throw ("Backup task directory already exists (refused to protect prior recovery evidence): '{0}'" -f $candidateBackup)
                    }
                    $backupTaskDir = $candidateBackup
                }
                $null = [IO.Directory]::CreateDirectory($candidateDir)
                $fullTaskId = $candidateId
                $taskDirFull = $candidateDir.TrimEnd('\', '/')
                $createdDirs.Add($taskDirFull)
                break
            }
        }
        if (-not $fullTaskId) {
            throw "Could not allocate a unique task directory for base ID '$baseId' under $hcRootFull"
        }
    }

    if ($isGit) {
        $repoRootRes = Invoke-Git -RepoDir $wsFull -Arguments @('rev-parse', '--show-toplevel')
        if (-not $repoRootRes.Ok -or [string]::IsNullOrWhiteSpace($repoRootRes.Output)) {
            throw ("git rev-parse --show-toplevel failed (exit {0}): {1}" -f $repoRootRes.Code, $repoRootRes.Output)
        }
        $gitTopFull = [IO.Path]::GetFullPath($repoRootRes.Output.Trim()).TrimEnd('\', '/')
        $branchRes = Invoke-Git -RepoDir $wsFull -Arguments @('branch', '--show-current')
        $headRes = Invoke-Git -RepoDir $wsFull -Arguments @('rev-parse', '--verify', 'HEAD')
        $baseRes = Invoke-Git -RepoDir $wsFull -Arguments @('rev-parse', '--verify', ("{0}^{{commit}}" -f $BaseRef))
        if (-not $baseRes.Ok -and ($headRes.Ok -or $BaseRef -cne 'HEAD')) {
            throw ("Failed to resolve -BaseRef '{0}' as a commit (exit {1}): {2}" -f $BaseRef, $baseRes.Code, $baseRes.Output)
        }
        $statusZRes = Invoke-GitUtf8 -RepoDir $wsFull -ArgumentsLine '-c core.quotepath=false status --porcelain=v1 --untracked-files=all -z'
        if (-not $statusZRes.Ok) {
            throw ("git status -z failed (exit {0}): {1}" -f $statusZRes.Code, $statusZRes.Error)
        }
        $statusRes = Invoke-Git -RepoDir $wsFull -Arguments @('-c', 'core.quotepath=false', 'status', '--porcelain=v1', '--untracked-files=all')
        if (-not $statusRes.Ok) {
            throw ("git status failed (exit {0}): {1}" -f $statusRes.Code, $statusRes.Output)
        }

        $wsCandidateRels = @(Expand-CandidateRelPaths -BaseDir $wsFull -RelPaths (@($AllowedPaths) + @($ProtectedPaths)))

        $patchDir = if ($PrivatePatches) { $backupTaskDir } else { $taskDirFull }
        if ($PrivatePatches -and -not (Test-Path -LiteralPath $patchDir -PathType Container)) {
            $null = [IO.Directory]::CreateDirectory($patchDir)
            $createdDirs.Add($patchDir)
        }

        $privateCachedPath = $null
        $cachedPatchName = $null
        $cachedPatchFile = Join-Path $patchDir 'baseline-cached.patch'
        $createdFiles.Add($cachedPatchFile)
        $cachedDiffRes = Invoke-Git -RepoDir $wsFull -Arguments @('diff', '--cached', '--binary', ('--output=' + $cachedPatchFile))
        if (-not $cachedDiffRes.Ok) {
            throw ("git diff --cached failed (exit {0}): {1}" -f $cachedDiffRes.Code, $cachedDiffRes.Output)
        }
        if (Test-Path -LiteralPath $cachedPatchFile -PathType Leaf) {
            if ((Get-Item -LiteralPath $cachedPatchFile).Length -gt 0) {
                if ($PrivatePatches) {
                    $privateCachedPath = $cachedPatchFile
                    $cachedPatchName = '<private>'
                }
                else {
                    $cachedPatchName = 'baseline-cached.patch'
                    $ownedPaths.Add($cachedPatchName)
                }
            }
            else {
                [IO.File]::Delete($cachedPatchFile)
            }
        }

        $privateUnstagedPath = $null
        $unstagedPatchName = $null
        $unstagedPatchFile = Join-Path $patchDir 'baseline-unstaged.patch'
        $createdFiles.Add($unstagedPatchFile)
        $unstagedDiffRes = Invoke-Git -RepoDir $wsFull -Arguments @('diff', '--binary', ('--output=' + $unstagedPatchFile))
        if (-not $unstagedDiffRes.Ok) {
            throw ("git diff failed (exit {0}): {1}" -f $unstagedDiffRes.Code, $unstagedDiffRes.Output)
        }
        if (Test-Path -LiteralPath $unstagedPatchFile -PathType Leaf) {
            if ((Get-Item -LiteralPath $unstagedPatchFile).Length -gt 0) {
                if ($PrivatePatches) {
                    $privateUnstagedPath = $unstagedPatchFile
                    $unstagedPatchName = '<private>'
                }
                else {
                    $unstagedPatchName = 'baseline-unstaged.patch'
                    $ownedPaths.Add($unstagedPatchName)
                }
            }
            else {
                [IO.File]::Delete($unstagedPatchFile)
            }
        }

        $statusLines = @()
        if (-not [string]::IsNullOrWhiteSpace($statusRes.Output)) {
            $statusLines = @($statusRes.Output -split "`n" | Where-Object { $_ -ne '' })
        }

        $gitCandidateRels = [Collections.Generic.List[string]]::new()
        if (-not [string]::IsNullOrEmpty($statusZRes.Output)) {
            $tokens = @($statusZRes.Output.Split([char]0))
            for ($ti = 0; $ti -lt $tokens.Count; $ti++) {
                $tok = $tokens[$ti]
                if ($tok.Length -lt 4) { continue }
                $xy = $tok.Substring(0, 2)
                $p1 = $tok.Substring(3)
                if ($p1) { $gitCandidateRels.Add((Normalize-RelPath -PathText $p1)) }
                if ($xy.Contains('R') -or $xy.Contains('C')) {
                    if ($ti + 1 -lt $tokens.Count) {
                        $ti++
                        $p2 = $tokens[$ti]
                        if ($p2) { $gitCandidateRels.Add((Normalize-RelPath -PathText $p2)) }
                    }
                }
            }
        }

        $seenFullPaths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $pathRecords = @()
        $privateBackupFiles = @()
        foreach ($rel in @($wsCandidateRels | Sort-Object)) {
            $rec = Get-PathRecord -BaseDir $wsFull -RelPath $rel -Scope 'workspace' -BackupTaskDir $backupTaskDir -CreatedFiles $createdFiles -CreatedDirs $createdDirs
            $resolvedFull = [IO.Path]::GetFullPath((Join-Path $wsFull $rec.path))
            if ($seenFullPaths.Add($resolvedFull)) {
                if ($PrivatePatches -and $null -ne $rec.backup_path) {
                    $privateBackupFiles += [ordered]@{ path = $rec.path; backup_path = $rec.backup_path }
                    $rec.backup_path = '<private>'
                }
                $pathRecords += $rec
            }
        }
        foreach ($rel in @($gitCandidateRels | Sort-Object)) {
            $rec = Get-PathRecord -BaseDir $gitTopFull -RelPath $rel -Scope 'git_root' -BackupTaskDir $backupTaskDir -CreatedFiles $createdFiles -CreatedDirs $createdDirs
            $resolvedFull = [IO.Path]::GetFullPath((Join-Path $gitTopFull $rec.path))
            if ($seenFullPaths.Add($resolvedFull)) {
                if ($PrivatePatches -and $null -ne $rec.backup_path) {
                    $privateBackupFiles += [ordered]@{ path = $rec.path; backup_path = $rec.backup_path }
                    $rec.backup_path = '<private>'
                }
                $pathRecords += $rec
            }
        }

        if ($PrivatePatches) {
            $privManifest = [ordered]@{
                schema_version = 1
                task_id        = $fullTaskId
                cached_patch   = $privateCachedPath
                unstaged_patch = $privateUnstagedPath
                files          = @($privateBackupFiles)
            }
            $privManifestPath = Join-Path $backupTaskDir 'backup-manifest.json'
            Write-Utf8Lf -Path $privManifestPath -Content (($privManifest | ConvertTo-Json -Depth 5) + "`n")
            $createdFiles.Add($privManifestPath)
        }

        $baseline = [ordered]@{
            schema_version   = 1
            captured_at      = $createdAt
            is_git           = $true
            workspace_root   = $wsFull
            repo_root        = $gitTopFull
            branch           = if ($branchRes.Ok -and $branchRes.Output.Trim()) { $branchRes.Output.Trim() } else { $null }
            head_sha         = if ($headRes.Ok -and $headRes.Output.Trim()) { $headRes.Output.Trim() } else { $null }
            base_sha         = if ($baseRes.Ok -and $baseRes.Output.Trim()) { $baseRes.Output.Trim() } else { $null }
            status_porcelain = @($statusLines)
            cached_patch     = $cachedPatchName
            unstaged_patch   = $unstagedPatchName
            patches_private  = [bool]$PrivatePatches
            paths            = @($pathRecords)
        }
    }
    else {
        $expandedNonGit = @(Expand-CandidateRelPaths -BaseDir $wsFull -RelPaths (@($AllowedPaths) + @($ProtectedPaths)))
        $seenPaths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($p in $expandedNonGit) {
            if (-not [string]::IsNullOrWhiteSpace($p)) {
                $null = $seenPaths.Add((Normalize-RelPath -PathText $p))
            }
        }
        $pathRecords = @()
        $privateBackupFiles = @()
        foreach ($rel in @($seenPaths | Sort-Object)) {
            $rec = Get-PathRecord -BaseDir $wsFull -RelPath $rel -Scope 'workspace' -BackupTaskDir $backupTaskDir -CreatedFiles $createdFiles -CreatedDirs $createdDirs
            if ($PrivatePatches -and $null -ne $rec.backup_path) {
                $privateBackupFiles += [ordered]@{ path = $rec.path; backup_path = $rec.backup_path }
                $rec.backup_path = '<private>'
            }
            $pathRecords += $rec
        }
        if ($PrivatePatches) {
            if (-not (Test-Path -LiteralPath $backupTaskDir -PathType Container)) {
                $null = [IO.Directory]::CreateDirectory($backupTaskDir)
                $createdDirs.Add($backupTaskDir)
            }
            $privManifest = [ordered]@{
                schema_version = 1
                task_id        = $fullTaskId
                cached_patch   = $null
                unstaged_patch = $null
                files          = @($privateBackupFiles)
            }
            $privManifestPath = Join-Path $backupTaskDir 'backup-manifest.json'
            Write-Utf8Lf -Path $privManifestPath -Content (($privManifest | ConvertTo-Json -Depth 5) + "`n")
            $createdFiles.Add($privManifestPath)
        }
        $baseline = [ordered]@{
            schema_version  = 1
            captured_at     = $createdAt
            is_git          = $false
            workspace_root  = $wsFull
            patches_private = [bool]$PrivatePatches
            paths           = @($pathRecords)
        }
    }

    $baselinePath = Join-Path $taskDirFull 'baseline.json'
    Write-Utf8Lf -Path $baselinePath -Content (($baseline | ConvertTo-Json -Depth 6) + "`n")
    $createdFiles.Add($baselinePath)

    $manifest = [ordered]@{
        schema_version         = 1
        task_id                = $fullTaskId
        created_at             = $createdAt
        workspace_root         = $wsFull
        hc_root                = $hcRootFull
        task_dir               = $taskDirFull
        owned_disposable_paths = @($ownedPaths)
    }
    $manifestPath = Join-Path $taskDirFull 'manifest.json'
    Write-Utf8Lf -Path $manifestPath -Content (($manifest | ConvertTo-Json -Depth 4) + "`n")
    $createdFiles.Add($manifestPath)

    $taskText = [IO.File]::ReadAllText($templatePath, $script:Utf8NoBom) -replace "`r`n", "`n"
    $constraintsText = if ([string]::IsNullOrWhiteSpace($Constraints)) { '<none specified>' } else { $Constraints.Trim() }
    $allowedText = if (@($AllowedPaths).Count -gt 0) { (@($AllowedPaths) -join ', ') } else { '<specify allowed writable paths>' }
    $protectedText = if (@($ProtectedPaths).Count -gt 0) { (@($ProtectedPaths) -join ', ') } else { '<see baseline.json>' }
    $scopeLine = "workspace={0}; allowed={1}; protected={2}; baseline={3}" -f $wsFull, $allowedText, $protectedText, $baselinePath

    $headerLine = "# {0} {1} {2}" -f $fullTaskId, $script:EmDash, $Goal.Trim()
    $taskText = $taskText.Replace(("# <full task ID> {0} <goal>" -f $script:EmDash), $headerLine)
    $taskText = $taskText.Replace('- Goal: <user wording or durable source, delivery endpoint, Git and retention policy>', ("- Goal: {0}" -f $Goal.Trim()))
    $taskText = $taskText.Replace('- Constraints: <hard requirements, user corrections, exclusions, user-level acceptance goals (not pre-diagnosed defect lists)>', ("- Constraints: {0}" -f $constraintsText))
    $taskText = $taskText.Replace('- Scope and baseline: <machine, workspace path, allowed writable paths, protected work, mechanical pre-write baseline reference>', ("- Scope and baseline: {0}" -f $scopeLine))
    if ($CoordinatingOnly) {
        $taskText = $taskText -replace "(?m)^-\s+attempt:\s*A1\r?\n", ''
    }

    $taskMdPath = Join-Path $taskDirFull 'task.md'
    Write-Utf8Lf -Path $taskMdPath -Content $taskText
    $createdFiles.Add($taskMdPath)

    if ($isChild -and $createdTasksParent) {
        if (Test-IsReparsePoint -FullPath $parentManifestPath) {
            throw ("Refused: parent manifest.json became a reparse point: '{0}'" -f $parentManifestPath)
        }
        $origParentManifestBytes = [IO.File]::ReadAllBytes($parentManifestPath)
        $freshParentRaw = [Text.Encoding]::UTF8.GetString($origParentManifestBytes)
        Assert-JsonNoDuplicateKeys -JsonText $freshParentRaw
        $freshParentManifest = $freshParentRaw | ConvertFrom-Json -ErrorAction Stop
        $parentOwned = [Collections.Generic.List[string]]::new()
        if ($freshParentManifest.PSObject.Properties['owned_disposable_paths'] -and $null -ne $freshParentManifest.owned_disposable_paths) {
            foreach ($op in @($freshParentManifest.owned_disposable_paths)) {
                $parentOwned.Add([string]$op)
            }
        }
        if ($parentOwned -cnotcontains 'tasks') {
            $parentOwned.Add('tasks')
            $freshParentManifest | Add-Member -NotePropertyName 'owned_disposable_paths' -NotePropertyValue @($parentOwned) -Force
            $tmpParentManifest = "{0}.tmp.{1}" -f $parentManifestPath, $PID
            $createdFiles.Add($tmpParentManifest)
            Write-Utf8Lf -Path $tmpParentManifest -Content (($freshParentManifest | ConvertTo-Json -Depth 4) + "`n")
            [IO.File]::Copy($tmpParentManifest, $parentManifestPath, $true)
            $parentManifestUpdated = $true
            [IO.File]::Delete($tmpParentManifest)
        }
    }
}
catch {
    if ($parentManifestUpdated -and $null -ne $origParentManifestBytes -and $parentManifestPath) {
        try {
            if (-not (Test-IsReparsePoint -FullPath $parentManifestPath)) {
                [IO.File]::WriteAllBytes($parentManifestPath, $origParentManifestBytes)
            }
        }
        catch { }
    }
    for ($fi = $createdFiles.Count - 1; $fi -ge 0; $fi--) {
        $fp = $createdFiles[$fi]
        try {
            if (Test-Path -LiteralPath $fp -PathType Leaf) {
                $fAttrs = [IO.File]::GetAttributes($fp)
                if (($fAttrs -band [IO.FileAttributes]::ReparsePoint) -eq 0) {
                    [IO.File]::Delete($fp)
                }
            }
        }
        catch { }
    }
    for ($di = $createdDirs.Count - 1; $di -ge 0; $di--) {
        Remove-NewEmptyTaskDir -DirPath $createdDirs[$di]
    }
    throw
}

$result = [ordered]@{
    task_id       = $fullTaskId
    task_dir      = $taskDirFull
    task_md       = $taskMdPath
    baseline_json = $baselinePath
    manifest_json = $manifestPath
    is_git        = $isGit
}

if ($Json) {
    Write-Output ($result | ConvertTo-Json -Compress)
}
else {
    foreach ($k in $result.Keys) {
        Write-Output ("{0}={1}" -f $k, $result[$k])
    }
}
exit 0
