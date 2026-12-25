[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$TaskDir,
    [Parameter(Mandatory = $true)][ValidateSet('active', 'fenced', 'released', 'readonly')][string]$WriteOwnership,
    [Parameter(Mandatory = $true)][ValidateSet('pending', 'accepted', 'reopened')][string]$Acceptance,
    [switch]$ArtifactsCollected,
    [switch]$HasLiveTerminal,
    [switch]$HasActiveDependents,
    [switch]$UserTakeover,
    [switch]$Interrupted,
    [string]$RecordOutputPath = '',
    [string[]]$ExtraOwnedPaths = @(),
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
    if ([string]::IsNullOrWhiteSpace($LogPath)) { return }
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
        Add-Outcome -Path $e.RelPath -Status $delStatus -Reason $(if ($WhatIfRun) { 'would unlink owned reparse point' } else { 'unlinked owned reparse point' })
    }
    else {
        if (-not $WhatIfRun) {
            [IO.File]::Delete($e.FullPath)
        }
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
    $remaining = @([IO.Directory]::GetFileSystemEntries($d))
    if ($remaining.Count -eq 0) {
        if (-not $WhatIfRun) {
            [IO.Directory]::Delete($d, $false)
        }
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
