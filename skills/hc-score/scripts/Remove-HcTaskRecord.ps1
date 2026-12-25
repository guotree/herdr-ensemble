[CmdletBinding(DefaultParameterSetName = 'Direct')]
param(
    [Parameter(ParameterSetName = 'Direct', Mandatory = $true)][string]$TaskDir,
    [Parameter(ParameterSetName = 'Direct', Mandatory = $true)][ValidateSet('active', 'fenced', 'released', 'readonly')][string]$WriteOwnership,
    [Parameter(ParameterSetName = 'Direct', Mandatory = $true)][ValidateSet('pending', 'accepted', 'reopened')][string]$Acceptance,
    [Parameter(ParameterSetName = 'Direct')][switch]$ArtifactsCollected,
    [Parameter(ParameterSetName = 'Direct')][switch]$HasLiveTerminal,
    [Parameter(ParameterSetName = 'Direct')][switch]$HasActiveDependents,
    [Parameter(ParameterSetName = 'Direct')][switch]$UserTakeover,
    [Parameter(ParameterSetName = 'Direct')][switch]$Interrupted,
    [Parameter(ParameterSetName = 'Direct')][string]$RecordOutputPath = '',
    [Parameter(ParameterSetName = 'Direct')][string[]]$ExtraOwnedPaths = @(),
    [Parameter(ParameterSetName = 'Spec', Mandatory = $true)][string]$SpecJson,
    [switch]$WhatIfRun,
    [switch]$Json
)

# Deterministic, non-recursive, reparse-point-safe cleanup for owned .hc/<id> records.
# Intentionally never invokes recursive directory deletion.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:Utf8NoBom = [Text.UTF8Encoding]::new($false)
$script:Outcomes = [Collections.Generic.List[object]]::new()

function Add-Outcome {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Status,
        [Parameter(Mandatory = $true)][string]$Reason
    )
    $script:Outcomes.Add([ordered]@{
        path   = $Path
        status = $Status
        reason = $Reason
    })
}

function Resolve-CallerPath {
    param([Parameter(Mandatory = $true)][string]$PathText)
    return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PathText)
}

function Find-ReparseAncestor {
    param([Parameter(Mandatory = $true)][string]$FullPath)
    $cur = $FullPath
    while ($cur) {
        if (Test-Path -LiteralPath $cur) {
            if (Test-IsReparsePoint -FullPath $cur) {
                return $cur
            }
        }
        $next = Split-Path -Parent $cur
        if (-not $next -or $next -eq $cur) { break }
        $cur = $next
    }
    return $null
}

function Append-LogText {
    param(
        [Parameter(Mandatory = $true)][string]$LogFullPath,
        [Parameter(Mandatory = $true)][string]$Content
    )
    $parent = Split-Path -Parent $LogFullPath
    if ($parent -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $existing = ''
    if (Test-Path -LiteralPath $LogFullPath -PathType Leaf) {
        $existing = [IO.File]::ReadAllText($LogFullPath, $script:Utf8NoBom) -replace "`r`n", "`n"
        if ($existing.Length -gt 0 -and -not $existing.EndsWith("`n")) {
            $existing += "`n"
        }
    }
    [IO.File]::WriteAllText($LogFullPath, $existing + $Content, $script:Utf8NoBom)
}

function Write-RecordLog {
    param(
        [string]$LogPath,
        [Parameter(Mandatory = $true)][string]$ResolvedTaskDir,
        [Parameter(Mandatory = $true)][string]$Summary
    )
    if ($WhatIfRun -or [string]::IsNullOrWhiteSpace($LogPath)) { return }
    $lines = [Collections.Generic.List[string]]::new()
    $lines.Add(("## Cleanup record ({0}) {1}" -f (Get-Date -Format 'yyyy-MM-ddTHH:mm:ssK'), $ResolvedTaskDir))
    $lines.Add(("- summary: {0}" -f $Summary))
    foreach ($o in $script:Outcomes) {
        $lines.Add(("- {0}: {1} ({2})" -f $o.status, $o.path, $o.reason))
    }
    $lines.Add('')
    Append-LogText -LogFullPath $LogPath -Content ($lines -join "`n")
}

function Emit-Result {
    param(
        [Parameter(Mandatory = $true)][int]$ExitCode,
        [Parameter(Mandatory = $true)][string]$Summary,
        [Parameter(Mandatory = $true)][string]$ResolvedTaskDir
    )
    if ($Json) {
        Write-Output (([ordered]@{
            exit_code = $ExitCode
            summary   = $Summary
            task_dir  = $ResolvedTaskDir
            what_if   = [bool]$WhatIfRun
            outcomes  = @($script:Outcomes)
        }) | ConvertTo-Json -Depth 5 -Compress)
    }
    else {
        Write-Host ("[{0}] {1}" -f $(if ($ExitCode -eq 0) { 'PASS' } elseif ($ExitCode -eq 2) { 'SKIP' } else { 'FAIL' }), $Summary)
        foreach ($o in $script:Outcomes) {
            Write-Host ("  - {0}: {1} ({2})" -f $o.status, $o.path, $o.reason)
        }
    }
    exit $ExitCode
}

function Test-IsReparsePoint {
    param([Parameter(Mandatory = $true)][string]$FullPath)
    $attrs = [IO.File]::GetAttributes($FullPath)
    return (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Test-HasReparseAncestor {
    param(
        [Parameter(Mandatory = $true)][string]$RootDir,
        [Parameter(Mandatory = $true)][string]$FullPath
    )
    $rootNorm = $RootDir.TrimEnd('\', '/')
    $cur = Split-Path -Parent $FullPath
    while ($cur -and $cur.Length -ge $rootNorm.Length) {
        if (Test-IsReparsePoint -FullPath $cur) {
            return $true
        }
        if ($cur.TrimEnd('\', '/').Equals($rootNorm, [StringComparison]::OrdinalIgnoreCase)) {
            break
        }
        $next = Split-Path -Parent $cur
        if ($next -eq $cur) { break }
        $cur = $next
    }
    return $false
}

function Test-ValidOwnedRelPath {
    param(
        [Parameter(Mandatory = $true)][string]$RootDir,
        [Parameter(Mandatory = $true)][string]$Candidate
    )
    $trimmed = $Candidate.Trim()
    if (-not $trimmed) { return $null }
    if ([IO.Path]::IsPathRooted($trimmed)) { return $null }
    $norm = ($trimmed -replace '\\', '/')
    while ($norm.StartsWith('./', [StringComparison]::Ordinal)) {
        $norm = $norm.Substring(2)
    }
    if (-not $norm) { return $null }
    $segments = @($norm -split '/')
    foreach ($seg in $segments) {
        if ($seg -eq '..' -or $seg -eq '' -or $seg -eq '.') { return $null }
    }
    if ($segments[$segments.Count - 1].Equals('.gitignore', [StringComparison]::OrdinalIgnoreCase)) {
        return $null
    }
    $rootPrefix = $RootDir.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $resolved = [IO.Path]::GetFullPath((Join-Path $RootDir $norm))
    if (-not $resolved.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        return $null
    }
    return $norm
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

if ($PSCmdlet.ParameterSetName -eq 'Spec') {
    $specDisplay = $SpecJson
    try {
        $specFull = Resolve-CallerPath -PathText $SpecJson
        $specDisplay = $specFull
        $specReparse = Find-ReparseAncestor -FullPath $specFull
        if ($null -ne $specReparse) {
            throw ("SpecJson path component is a reparse point (refused): '{0}'" -f $specReparse)
        }
        if (-not (Test-Path -LiteralPath $specFull -PathType Leaf)) {
            throw ("SpecJson file not found: '{0}'" -f $specFull)
        }
        $specRawText = [IO.File]::ReadAllText($specFull, $script:Utf8NoBom)
        Assert-JsonNoDuplicateKeys -JsonText $specRawText
        $specObj = $specRawText | ConvertFrom-Json -ErrorAction Stop
        if ($null -eq $specObj -or $specObj -isnot [pscustomobject]) {
            throw 'SpecJson root value must be a JSON object.'
        }
        $specAliasMap = [Collections.Hashtable]::new([StringComparer]::Ordinal)
        foreach ($pair in @(
            @('TaskDir', 'TaskDir'), @('task_dir', 'TaskDir'),
            @('WriteOwnership', 'WriteOwnership'), @('write_ownership', 'WriteOwnership'),
            @('Acceptance', 'Acceptance'), @('acceptance', 'Acceptance'),
            @('ArtifactsCollected', 'ArtifactsCollected'), @('artifacts_collected', 'ArtifactsCollected'),
            @('HasLiveTerminal', 'HasLiveTerminal'), @('has_live_terminal', 'HasLiveTerminal'),
            @('HasActiveDependents', 'HasActiveDependents'), @('has_active_dependents', 'HasActiveDependents'),
            @('UserTakeover', 'UserTakeover'), @('user_takeover', 'UserTakeover'),
            @('Interrupted', 'Interrupted'), @('interrupted', 'Interrupted'),
            @('RecordOutputPath', 'RecordOutputPath'), @('record_output_path', 'RecordOutputPath'),
            @('ExtraOwnedPaths', 'ExtraOwnedPaths'), @('extra_owned_paths', 'ExtraOwnedPaths'),
            @('WhatIfRun', 'WhatIfRun'), @('what_if_run', 'WhatIfRun'),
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
        $specTaskDir = & $getSpecString 'TaskDir' $true
        $specWriteOwnership = & $getSpecString 'WriteOwnership' $true
        $specAcceptance = & $getSpecString 'Acceptance' $true
        if ($specWriteOwnership -cnotin @('active', 'fenced', 'released', 'readonly')) {
            throw ("Invalid SpecJson WriteOwnership '{0}'" -f $specWriteOwnership)
        }
        if ($specAcceptance -cnotin @('pending', 'accepted', 'reopened')) {
            throw ("Invalid SpecJson Acceptance '{0}'" -f $specAcceptance)
        }
        $specRecordOutputPath = & $getSpecString 'RecordOutputPath' $false
        $specExtraOwnedPaths = @(& $getSpecStringArray 'ExtraOwnedPaths')
        $specArtifactsCollected = & $getSpecBool 'ArtifactsCollected'
        $specHasLiveTerminal = & $getSpecBool 'HasLiveTerminal'
        $specHasActiveDependents = & $getSpecBool 'HasActiveDependents'
        $specUserTakeover = & $getSpecBool 'UserTakeover'
        $specInterrupted = & $getSpecBool 'Interrupted'
        $specWhatIfRun = & $getSpecBool 'WhatIfRun'
        $specJsonFlag = & $getSpecBool 'Json'

        $TaskDir = $specTaskDir
        $WriteOwnership = $specWriteOwnership
        $Acceptance = $specAcceptance
        $RecordOutputPath = $specRecordOutputPath
        $ExtraOwnedPaths = $specExtraOwnedPaths
        $ArtifactsCollected = [switch]$specArtifactsCollected
        $HasLiveTerminal = [switch]$specHasLiveTerminal
        $HasActiveDependents = [switch]$specHasActiveDependents
        $UserTakeover = [switch]$specUserTakeover
        $Interrupted = [switch]$specInterrupted
        $WhatIfRun = [switch]($WhatIfRun.IsPresent -or $specWhatIfRun)
        $Json = [switch]($Json.IsPresent -or $specJsonFlag)
    }
    catch {
        Add-Outcome -Path $specDisplay -Status 'skipped/retained' -Reason $_.Exception.Message
        Emit-Result -ExitCode 1 -Summary ("Refused: invalid -SpecJson ({0})" -f $_.Exception.Message) -ResolvedTaskDir $specDisplay
    }
}

$WriteOwnership = $WriteOwnership.ToLowerInvariant()
$Acceptance = $Acceptance.ToLowerInvariant()

# 1. Hard safety refusals
$taskDirFull = (Resolve-CallerPath -PathText $TaskDir).TrimEnd('\', '/')
if (-not (Test-Path -LiteralPath $taskDirFull -PathType Container)) {
    Add-Outcome -Path $taskDirFull -Status 'skipped/retained' -Reason 'task directory does not exist'
    Emit-Result -ExitCode 1 -Summary 'Refused: task directory does not exist' -ResolvedTaskDir $taskDirFull
}

$baseName = Split-Path -Leaf $taskDirFull
if ($baseName -ieq '.hc' -or $baseName -ieq '.git') {
    Add-Outcome -Path $taskDirFull -Status 'skipped/retained' -Reason 'refused shared .hc or .git root'
    Emit-Result -ExitCode 1 -Summary ("Refused: cannot clean shared '{0}' root directory" -f $baseName) -ResolvedTaskDir $taskDirFull
}

$taskPrefix = $taskDirFull + [IO.Path]::DirectorySeparatorChar
$recordLogFull = ''
if (-not [string]::IsNullOrWhiteSpace($RecordOutputPath)) {
    $recordLogFull = Resolve-CallerPath -PathText $RecordOutputPath
    if ($recordLogFull.Equals($taskDirFull, [StringComparison]::OrdinalIgnoreCase) -or
        $recordLogFull.StartsWith($taskPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        Add-Outcome -Path $recordLogFull -Status 'skipped/retained' -Reason 'RecordOutputPath must be outside TaskDir'
        Emit-Result -ExitCode 1 -Summary 'Refused: RecordOutputPath resolves inside TaskDir' -ResolvedTaskDir $taskDirFull
    }
    $logReparse = Find-ReparseAncestor -FullPath $recordLogFull
    if ($null -ne $logReparse) {
        Add-Outcome -Path $logReparse -Status 'skipped/retained' -Reason 'RecordOutputPath contains a reparse point ancestor'
        Emit-Result -ExitCode 1 -Summary ("Refused: RecordOutputPath contains reparse point '{0}'" -f $logReparse) -ResolvedTaskDir $taskDirFull
    }
    if (Test-Path -LiteralPath $recordLogFull -PathType Container) {
        Add-Outcome -Path $recordLogFull -Status 'skipped/retained' -Reason 'RecordOutputPath is a directory'
        Emit-Result -ExitCode 1 -Summary ("Refused: RecordOutputPath is a directory '{0}'" -f $recordLogFull) -ResolvedTaskDir $taskDirFull
    }
}

# 2. TaskDir or any existing ancestor is a reparse point (H7)
$taskReparse = Find-ReparseAncestor -FullPath $taskDirFull
if ($null -ne $taskReparse) {
    $skipMsg = if ($taskReparse.Equals($taskDirFull, [StringComparison]::OrdinalIgnoreCase)) {
        'task directory is a reparse point'
    }
    else {
        ("task directory ancestor is a reparse point: {0}" -f $taskReparse)
    }
    Add-Outcome -Path $taskDirFull -Status 'skipped/retained' -Reason $skipMsg
    try { Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary ("skipped: {0}" -f $skipMsg) } catch { }
    Emit-Result -ExitCode 2 -Summary ("Skipped: {0}" -f $skipMsg) -ResolvedTaskDir $taskDirFull
}

# 3. Release preconditions (H8, H9)
$blockers = [Collections.Generic.List[string]]::new()
if ($Acceptance -cne 'accepted') { $blockers.Add(("acceptance={0}" -f $Acceptance)) }
if (-not $ArtifactsCollected) { $blockers.Add('artifacts_not_collected') }
if ($WriteOwnership -notin @('released', 'readonly')) { $blockers.Add(("write_ownership={0}" -f $WriteOwnership)) }
if ($HasLiveTerminal) { $blockers.Add('live_terminal') }
if ($HasActiveDependents) { $blockers.Add('active_dependents') }
if ($UserTakeover) { $blockers.Add('user_takeover') }
if ($Interrupted) { $blockers.Add('interrupted') }

if ($blockers.Count -gt 0) {
    $reason = $blockers -join ', '
    Add-Outcome -Path $taskDirFull -Status 'skipped/retained' -Reason $reason
    try { Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary ("skipped: {0}" -f $reason) } catch { }
    Emit-Result -ExitCode 2 -Summary ("Skipped cleanup: {0}" -f $reason) -ResolvedTaskDir $taskDirFull
}

# 4. Ownership manifest verification (H10)
$manifestPath = Join-Path $taskDirFull 'manifest.json'
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf) -or (Test-IsReparsePoint -FullPath $manifestPath)) {
    Add-Outcome -Path $taskDirFull -Status 'skipped/retained' -Reason 'missing or invalid ownership manifest'
    try { Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary 'skipped: missing or invalid ownership manifest' } catch { }
    Emit-Result -ExitCode 2 -Summary 'Skipped cleanup: missing or invalid ownership manifest' -ResolvedTaskDir $taskDirFull
}

$manifest = $null
try {
    $manifest = [IO.File]::ReadAllText($manifestPath, $script:Utf8NoBom) | ConvertFrom-Json -ErrorAction Stop
}
catch {
    Add-Outcome -Path $taskDirFull -Status 'skipped/retained' -Reason 'unparseable manifest.json'
    try { Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary 'skipped: unparseable manifest.json' } catch { }
    Emit-Result -ExitCode 2 -Summary 'Skipped cleanup: unparseable manifest.json' -ResolvedTaskDir $taskDirFull
}

$manifestDir = ''
$schemaVer = -1
try {
    if ($manifest.PSObject.Properties['task_dir'] -and $null -ne $manifest.task_dir) {
        $manifestDir = [IO.Path]::GetFullPath([string]$manifest.task_dir).TrimEnd('\', '/')
    }
    if ($manifest.PSObject.Properties['schema_version'] -and $null -ne $manifest.schema_version) {
        $schemaVer = [int]$manifest.schema_version
    }
}
catch {
    Add-Outcome -Path $taskDirFull -Status 'skipped/retained' -Reason 'invalid manifest fields'
    try { Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary 'skipped: invalid manifest fields' } catch { }
    Emit-Result -ExitCode 2 -Summary 'Skipped cleanup: invalid manifest fields' -ResolvedTaskDir $taskDirFull
}
if ($schemaVer -ne 1 -or -not $manifestDir.Equals($taskDirFull, [StringComparison]::OrdinalIgnoreCase)) {
    Add-Outcome -Path $taskDirFull -Status 'skipped/retained' -Reason 'manifest schema or task_dir mismatch'
    try { Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary 'skipped: manifest schema or task_dir mismatch' } catch { }
    Emit-Result -ExitCode 2 -Summary 'Skipped cleanup: manifest schema or task_dir mismatch' -ResolvedTaskDir $taskDirFull
}

# 4b. Block parent cleanup while child tasks remain under tasks/
$tasksChildDir = Join-Path $taskDirFull 'tasks'
if ((Test-Path -LiteralPath $tasksChildDir -PathType Container) -and -not (Test-IsReparsePoint -FullPath $tasksChildDir)) {
    $childEntries = @([IO.Directory]::GetFileSystemEntries($tasksChildDir))
    if ($childEntries.Count -gt 0) {
        Add-Outcome -Path 'tasks' -Status 'skipped/retained' -Reason 'uncleaned child tasks present'
        try { Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary 'skipped: uncleaned child tasks present' } catch { }
        Emit-Result -ExitCode 2 -Summary 'Skipped cleanup: uncleaned child tasks present under tasks/' -ResolvedTaskDir $taskDirFull
    }
}

# 5. Build validated owned relative path set
$ownedSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$rawOwned = @()
if ($manifest.PSObject.Properties['owned_disposable_paths']) {
    $rawOwned += @($manifest.owned_disposable_paths | ForEach-Object { [string]$_ })
}
if (@($ExtraOwnedPaths).Count -gt 0) {
    $rawOwned += @($ExtraOwnedPaths)
}

$ownedDirSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$null = $ownedDirSet.Add('.')
foreach ($cand in $rawOwned) {
    $valid = Test-ValidOwnedRelPath -RootDir $taskDirFull -Candidate $cand
    if ($null -eq $valid) {
        Add-Outcome -Path $cand -Status 'skipped/retained' -Reason 'invalid owned path'
    }
    else {
        $null = $ownedSet.Add($valid)
        $parts = @($valid -split '/')
        $prefix = ''
        for ($pi = 0; $pi -lt $parts.Count - 1; $pi++) {
            $prefix = if ($prefix) { "{0}/{1}" -f $prefix, $parts[$pi] } else { $parts[$pi] }
            $null = $ownedDirSet.Add($prefix)
        }
        $candidateFull = Join-Path $taskDirFull $valid
        if ((Test-Path -LiteralPath $candidateFull -PathType Container) -and -not (Test-IsReparsePoint -FullPath $candidateFull)) {
            $null = $ownedDirSet.Add($valid)
        }
    }
}

# 6. Explicit non-recursive stack walk (never descend into reparse-point directories)
$entries = [Collections.Generic.List[object]]::new()
$subdirs = [Collections.Generic.List[string]]::new()
$stack = [Collections.Generic.Stack[string]]::new()
$stack.Push($taskDirFull)

while ($stack.Count -gt 0) {
    $currentDir = $stack.Pop()
    $di = [IO.DirectoryInfo]::new($currentDir)
    $children = @($di.GetFileSystemInfos())
    foreach ($child in $children) {
        $childFull = [IO.Path]::GetFullPath($child.FullName)
        $rel = $childFull.Substring($taskPrefix.Length) -replace '\\', '/'
        $attrs = [IO.File]::GetAttributes($childFull)
        $isDir = (($attrs -band [IO.FileAttributes]::Directory) -ne 0)
        $isReparse = (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0)

        if ($isReparse) {
            $entries.Add([pscustomobject]@{ FullPath = $childFull; RelPath = $rel; IsDir = $isDir; IsReparse = $true })
        }
        elseif ($isDir) {
            $subdirs.Add($childFull)
            $stack.Push($childFull)
        }
        else {
            $entries.Add([pscustomobject]@{ FullPath = $childFull; RelPath = $rel; IsDir = $false; IsReparse = $false })
        }
    }
}

# Pre-flight RecordOutputPath before deleting any files
if (-not $WhatIfRun -and $recordLogFull) {
    try {
        $intentLine = "## Cleanup intent ({0}) {1}`n- status: starting`n`n" -f (Get-Date -Format 'yyyy-MM-ddTHH:mm:ssK'), $taskDirFull
        Append-LogText -LogFullPath $recordLogFull -Content $intentLine
    }
    catch {
        Add-Outcome -Path $recordLogFull -Status 'skipped/retained' -Reason ("RecordOutputPath not writable: {0}" -f $_.Exception.Message)
        Emit-Result -ExitCode 1 -Summary ("Refused: RecordOutputPath is not writable '{0}'" -f $recordLogFull) -ResolvedTaskDir $taskDirFull
    }
}

# Delete owned files / unlink owned reparse points one by one after re-verification (manifest.json LAST)
$plannedDeleted = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$manifestEntry = $null
$sortedEntries = @($entries | Sort-Object RelPath)
foreach ($e in $sortedEntries) {
    if ($e.RelPath.Equals('manifest.json', [StringComparison]::OrdinalIgnoreCase)) {
        $manifestEntry = $e
        continue
    }
    if (-not (Test-Path -LiteralPath $e.FullPath)) {
        continue
    }
    if ($null -ne (Find-ReparseAncestor -FullPath (Split-Path -Parent $e.FullPath))) {
        Add-Outcome -Path $e.RelPath -Status 'skipped/retained' -Reason 'reparse point ancestor detected'
        continue
    }
    if (-not $ownedSet.Contains($e.RelPath)) {
        $reason = if ($e.IsReparse) { 'unowned reparse point' } else { 'unowned entry' }
        Add-Outcome -Path $e.RelPath -Status 'skipped/retained' -Reason $reason
        continue
    }

    $delStatus = if ($WhatIfRun) { 'would-delete' } else { 'deleted' }
    if ($e.IsReparse) {
        if (-not $WhatIfRun) {
            if ($e.IsDir) {
                [IO.Directory]::Delete($e.FullPath)
            }
            else {
                [IO.File]::Delete($e.FullPath)
            }
        }
        $null = $plannedDeleted.Add([IO.Path]::GetFullPath($e.FullPath))
        Add-Outcome -Path $e.RelPath -Status $delStatus -Reason $(if ($WhatIfRun) { 'would unlink owned reparse point' } else { 'unlinked owned reparse point' })
    }
    else {
        if (-not $WhatIfRun) {
            [IO.File]::Delete($e.FullPath)
        }
        $null = $plannedDeleted.Add([IO.Path]::GetFullPath($e.FullPath))
        Add-Outcome -Path $e.RelPath -Status $delStatus -Reason $(if ($WhatIfRun) { 'would delete owned file' } else { 'owned disposable file' })
    }
}

# Flush non-manifest outcomes before deleting manifest.json
if (-not $WhatIfRun -and $recordLogFull) {
    Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary 'checkpoint: non-manifest entries processed before removing manifest.json'
}

if ($null -ne $manifestEntry -and (Test-Path -LiteralPath $manifestEntry.FullPath)) {
    if ($null -ne (Find-ReparseAncestor -FullPath (Split-Path -Parent $manifestEntry.FullPath))) {
        Add-Outcome -Path $manifestEntry.RelPath -Status 'skipped/retained' -Reason 'reparse point ancestor detected'
    }
    elseif (-not $ownedSet.Contains($manifestEntry.RelPath)) {
        Add-Outcome -Path $manifestEntry.RelPath -Status 'skipped/retained' -Reason 'unowned entry'
    }
    else {
        $delStatus = if ($WhatIfRun) { 'would-delete' } else { 'deleted' }
        if (-not $WhatIfRun) {
            [IO.File]::Delete($manifestEntry.FullPath)
        }
        $null = $plannedDeleted.Add([IO.Path]::GetFullPath($manifestEntry.FullPath))
        Add-Outcome -Path $manifestEntry.RelPath -Status $delStatus -Reason $(if ($WhatIfRun) { 'would delete owned file (last)' } else { 'owned disposable file (last)' })
    }
}

# Bottom-up non-recursive empty directory pruning (owned dirs only; never touches parent .hc/)
$dirsToPrune = @($subdirs | Sort-Object { $_.Length } -Descending) + @($taskDirFull)
$dirDelStatus = if ($WhatIfRun) { 'would-delete' } else { 'deleted' }
foreach ($d in $dirsToPrune) {
    if (-not (Test-Path -LiteralPath $d -PathType Container)) { continue }
    if (Test-IsReparsePoint -FullPath $d) {
        Add-Outcome -Path $d -Status 'skipped/retained' -Reason 'directory became reparse point'
        continue
    }
    $displayPath = if ($d.Equals($taskDirFull, [StringComparison]::OrdinalIgnoreCase)) { '.' } else { $d.Substring($taskPrefix.Length) -replace '\\', '/' }
    if (-not $ownedDirSet.Contains($displayPath)) {
        Add-Outcome -Path $displayPath -Status 'skipped/retained' -Reason 'unowned directory'
        continue
    }
    $remaining = @([IO.Directory]::GetFileSystemEntries($d) | Where-Object {
        -not $WhatIfRun -or -not $plannedDeleted.Contains([IO.Path]::GetFullPath($_))
    })
    if ($remaining.Count -eq 0) {
        if (-not $WhatIfRun) {
            [IO.Directory]::Delete($d, $false)
        }
        $null = $plannedDeleted.Add([IO.Path]::GetFullPath($d))
        Add-Outcome -Path $displayPath -Status $dirDelStatus -Reason $(if ($WhatIfRun) { 'would prune empty owned dir' } else { 'empty owned dir' })
    }
    else {
        Add-Outcome -Path $displayPath -Status 'skipped/retained' -Reason 'directory not empty'
    }
}

if ($WhatIfRun) {
    $wouldCount = @($script:Outcomes | Where-Object { $_.status -eq 'would-delete' }).Count
    $skipCount = @($script:Outcomes | Where-Object { $_.status -eq 'skipped/retained' }).Count
    $summary = "dry-run preview: {0} would-delete, {1} skipped/retained" -f $wouldCount, $skipCount
}
else {
    $delCount = @($script:Outcomes | Where-Object { $_.status -eq 'deleted' }).Count
    $skipCount = @($script:Outcomes | Where-Object { $_.status -eq 'skipped/retained' }).Count
    $summary = "cleanup complete: {0} deleted, {1} skipped/retained" -f $delCount, $skipCount
}
Write-RecordLog -LogPath $recordLogFull -ResolvedTaskDir $taskDirFull -Summary $summary
Emit-Result -ExitCode 0 -Summary $summary -ResolvedTaskDir $taskDirFull
