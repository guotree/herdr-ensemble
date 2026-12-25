[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$WorkspaceRoot,
    [Parameter(Mandatory = $true)][string]$Slug,
    [Parameter(Mandatory = $true)][string]$Goal,
    [string]$Constraints = '',
    [string[]]$AllowedPaths = @(),
    [string[]]$ProtectedPaths = @(),
    [string]$RecordRoot = '',
    [string]$TaskId = '',
    [string]$ParentTaskDir = '',
    [string]$Slot = '',
    [string]$BaseRef = 'HEAD',
    [string]$BackupDir = '',
    [switch]$PrivatePatches,
    [switch]$CoordinatingOnly,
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

function Get-PathRecord {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][string]$RelPath,
        [string]$Scope = 'workspace',
        [string]$BackupTaskDir = ''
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
                $backupPrefix = $BackupTaskDir.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
                $dest = [IO.Path]::GetFullPath((Join-Path $BackupTaskDir $normRel))
                if (-not $dest.StartsWith($backupPrefix, [StringComparison]::OrdinalIgnoreCase)) {
                    $safeRel = $normRel -replace '(^|/)\.\.(?=/|$)', '$1_parent'
                    $dest = [IO.Path]::GetFullPath((Join-Path $BackupTaskDir $safeRel))
                }
                $destParent = Split-Path -Parent $dest
                if (-not (Test-Path -LiteralPath $destParent -PathType Container)) {
                    New-Item -ItemType Directory -Path $destParent -Force | Out-Null
                }
                [IO.File]::Copy($fullPath, $dest, $true)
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

$wsFull = (Resolve-CallerPath -PathText $WorkspaceRoot).TrimEnd('\', '/')
if (-not (Test-Path -LiteralPath $wsFull -PathType Container)) {
    throw "WorkspaceRoot does not exist: $wsFull"
}
$usingDefaultRecordRoot = [string]::IsNullOrWhiteSpace($RecordRoot)
$hcRootFull = if ($usingDefaultRecordRoot) {
    Join-Path $wsFull '.hc'
}
else {
    (Resolve-CallerPath -PathText $RecordRoot).TrimEnd('\', '/')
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
    if ($isGit -and $usingDefaultRecordRoot) {
        $giPath = Join-Path $hcRootFull '.gitignore'
        if (Test-Path -LiteralPath $giPath -PathType Leaf) {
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

if ($isChild) {
    $parentFull = (Resolve-CallerPath -PathText $ParentTaskDir).TrimEnd('\', '/')
    Assert-NoReparseAncestor -PathToCheck $parentFull -Label '-ParentTaskDir'
    $parentManifestPath = Join-Path $parentFull 'manifest.json'
    if (-not (Test-Path -LiteralPath $parentManifestPath -PathType Leaf)) {
        throw "Parent manifest.json not found: $parentManifestPath"
    }
    $parentManifest = [IO.File]::ReadAllText($parentManifestPath, $script:Utf8NoBom) | ConvertFrom-Json -ErrorAction Stop
    $hcRootFull = (Resolve-CallerPath -PathText ([string]$parentManifest.hc_root)).TrimEnd('\', '/')
    Assert-NoReparseAncestor -PathToCheck $hcRootFull -Label 'Record root'
    $safeSlot = ($Slot.Trim().ToLowerInvariant() -replace '[^a-z0-9-]+', '-').Trim('-')
    if (-not $safeSlot) {
        throw "Invalid -Slot value: $Slot"
    }
    $tasksParent = Join-Path $parentFull 'tasks'
    if (-not (Test-Path -LiteralPath $tasksParent -PathType Container)) {
        New-Item -ItemType Directory -Path $tasksParent -Force | Out-Null
    }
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
    $null = [IO.Directory]::CreateDirectory($candidateDir)
    $taskDirFull = [IO.Path]::GetFullPath($candidateDir).TrimEnd('\', '/')
    $fullTaskId = "{0}/{1}" -f [string]$parentManifest.task_id, $safeSlot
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
            $null = [IO.Directory]::CreateDirectory($candidateDir)
            $fullTaskId = $candidateId
            $taskDirFull = $candidateDir.TrimEnd('\', '/')
            break
        }
    }
    if (-not $fullTaskId) {
        throw "Could not allocate a unique task directory for base ID '$baseId' under $hcRootFull"
    }
}

$ownedPaths = [Collections.Generic.List[string]]::new()
$ownedPaths.Add('task.md')
$ownedPaths.Add('baseline.json')
$ownedPaths.Add('manifest.json')

$backupTaskDir = ''
if ($backupRootFull) {
    $safeBackupName = $fullTaskId -replace '[/\\:]', '__'
    $backupTaskDir = [IO.Path]::GetFullPath((Join-Path $backupRootFull $safeBackupName)).TrimEnd('\', '/')
}

$createdAt = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ssK')
$baseline = $null

if ($isGit) {
    $repoRootRes = Invoke-Git -RepoDir $wsFull -Arguments @('rev-parse', '--show-toplevel')
    if (-not $repoRootRes.Ok -or [string]::IsNullOrWhiteSpace($repoRootRes.Output)) {
        Remove-NewEmptyTaskDir -DirPath $taskDirFull
        throw ("git rev-parse --show-toplevel failed (exit {0}): {1}" -f $repoRootRes.Code, $repoRootRes.Output)
    }
    $gitTopFull = [IO.Path]::GetFullPath($repoRootRes.Output.Trim()).TrimEnd('\', '/')
    $branchRes = Invoke-Git -RepoDir $wsFull -Arguments @('branch', '--show-current')
    $headRes = Invoke-Git -RepoDir $wsFull -Arguments @('rev-parse', '--verify', 'HEAD')
    $baseRes = Invoke-Git -RepoDir $wsFull -Arguments @('rev-parse', '--verify', ("{0}^{{commit}}" -f $BaseRef))
    if (-not $baseRes.Ok -and ($headRes.Ok -or $BaseRef -cne 'HEAD')) {
        Remove-NewEmptyTaskDir -DirPath $taskDirFull
        throw ("Failed to resolve -BaseRef '{0}' as a commit (exit {1}): {2}" -f $BaseRef, $baseRes.Code, $baseRes.Output)
    }
    $statusZRes = Invoke-GitUtf8 -RepoDir $wsFull -ArgumentsLine '-c core.quotepath=false status --porcelain=v1 --untracked-files=all -z'
    if (-not $statusZRes.Ok) {
        Remove-NewEmptyTaskDir -DirPath $taskDirFull
        throw ("git status -z failed (exit {0}): {1}" -f $statusZRes.Code, $statusZRes.Error)
    }
    $statusRes = Invoke-Git -RepoDir $wsFull -Arguments @('-c', 'core.quotepath=false', 'status', '--porcelain=v1', '--untracked-files=all')
    if (-not $statusRes.Ok) {
        Remove-NewEmptyTaskDir -DirPath $taskDirFull
        throw ("git status failed (exit {0}): {1}" -f $statusRes.Code, $statusRes.Output)
    }
    $patchDir = if ($PrivatePatches) { $backupTaskDir } else { $taskDirFull }
    if ($PrivatePatches -and -not (Test-Path -LiteralPath $patchDir -PathType Container)) {
        New-Item -ItemType Directory -Path $patchDir -Force | Out-Null
    }

    $privateCachedPath = $null
    $cachedPatchName = $null
    $cachedPatchFile = Join-Path $patchDir 'baseline-cached.patch'
    $cachedDiffRes = Invoke-Git -RepoDir $wsFull -Arguments @('diff', '--cached', '--binary', ('--output=' + $cachedPatchFile))
    if (-not $cachedDiffRes.Ok) {
        Remove-NewEmptyTaskDir -DirPath $taskDirFull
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
    $unstagedDiffRes = Invoke-Git -RepoDir $wsFull -Arguments @('diff', '--binary', ('--output=' + $unstagedPatchFile))
    if (-not $unstagedDiffRes.Ok) {
        if (-not $PrivatePatches -and (Test-Path -LiteralPath $cachedPatchFile -PathType Leaf)) {
            [IO.File]::Delete($cachedPatchFile)
        }
        Remove-NewEmptyTaskDir -DirPath $taskDirFull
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

    $wsCandidateRels = [Collections.Generic.List[string]]::new()
    foreach ($pp in @($AllowedPaths) + @($ProtectedPaths)) {
        if (-not [string]::IsNullOrWhiteSpace($pp)) {
            $wsCandidateRels.Add((Normalize-RelPath -PathText $pp))
        }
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
        $rec = Get-PathRecord -BaseDir $wsFull -RelPath $rel -Scope 'workspace' -BackupTaskDir $backupTaskDir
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
        $rec = Get-PathRecord -BaseDir $gitTopFull -RelPath $rel -Scope 'git_root' -BackupTaskDir $backupTaskDir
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
        Write-Utf8Lf -Path (Join-Path $backupTaskDir 'backup-manifest.json') -Content (($privManifest | ConvertTo-Json -Depth 5) + "`n")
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
    $seenPaths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($p in @($AllowedPaths) + @($ProtectedPaths)) {
        if (-not [string]::IsNullOrWhiteSpace($p)) {
            $null = $seenPaths.Add((Normalize-RelPath -PathText $p))
        }
    }
    $pathRecords = @()
    $privateBackupFiles = @()
    foreach ($rel in @($seenPaths | Sort-Object)) {
        $rec = Get-PathRecord -BaseDir $wsFull -RelPath $rel -Scope 'workspace' -BackupTaskDir $backupTaskDir
        if ($PrivatePatches -and $null -ne $rec.backup_path) {
            $privateBackupFiles += [ordered]@{ path = $rec.path; backup_path = $rec.backup_path }
            $rec.backup_path = '<private>'
        }
        $pathRecords += $rec
    }
    if ($PrivatePatches) {
        if (-not (Test-Path -LiteralPath $backupTaskDir -PathType Container)) {
            New-Item -ItemType Directory -Path $backupTaskDir -Force | Out-Null
        }
        $privManifest = [ordered]@{
            schema_version = 1
            task_id        = $fullTaskId
            cached_patch   = $null
            unstaged_patch = $null
            files          = @($privateBackupFiles)
        }
        Write-Utf8Lf -Path (Join-Path $backupTaskDir 'backup-manifest.json') -Content (($privManifest | ConvertTo-Json -Depth 5) + "`n")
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

$templatePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'templates\task.md'
if (-not (Test-Path -LiteralPath $templatePath -PathType Leaf)) {
    throw "Template not found: $templatePath"
}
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
