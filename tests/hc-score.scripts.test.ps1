# Automated tests for skills/hc-score/scripts/*.ps1 (Windows PowerShell 5.1+).
# Covers New-HcTask (including H4), Test-HcTaskState, and Remove-HcTaskRecord (H5-H10).

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptsDir = Join-Path $repoRoot 'skills\hc-score\scripts'
$newTaskScript = Join-Path $scriptsDir 'New-HcTask.ps1'
$testStateScript = Join-Path $scriptsDir 'Test-HcTaskState.ps1'
$removeScript = Join-Path $scriptsDir 'Remove-HcTaskRecord.ps1'
$utf8NoBom = [Text.UTF8Encoding]::new($false)
$emDash = [string][char]0x2014

$passCount = 0
$skipCount = 0
$failCount = 0

function Write-Utf8Lf {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content
    )
    [IO.File]::WriteAllText($Path, ($Content -replace "`r`n", "`n"), $utf8NoBom)
}

function Get-Sha256Hex {
    param([Parameter(Mandatory = $true)][string]$FilePath)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [IO.File]::ReadAllBytes($FilePath)
        return [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
    }
    finally {
        $sha.Dispose()
    }
}

function Invoke-PsScript {
    param(
        [Parameter(Mandatory = $true)][string]$ScriptPath,
        [string[]]$Arguments = @()
    )
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = & powershell -NoProfile -File $ScriptPath @Arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prev
    }
    return [pscustomobject]@{
        Code   = $code
        Output = $output
    }
}

function Invoke-GitLocal {
    param(
        [Parameter(Mandatory = $true)][string]$Dir,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = & git -C $Dir @Arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prev
    }
    if ($code -ne 0) {
        throw ("git {0} failed ({1}): {2}" -f ($Arguments -join ' '), $code, $output.Trim())
    }
    return $output
}

function Assert-True {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][bool]$Condition,
        [string]$Detail = ''
    )
    if ($Condition) {
        $script:passCount++
        Write-Host ("[PASS] {0}" -f $Name)
    }
    else {
        $script:failCount++
        Write-Host ("[FAIL] {0}: {1}" -f $Name, $Detail)
    }
}

function Write-Skip {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Detail
    )
    $script:skipCount++
    Write-Host ("[SKIP] {0}: {1}" -f $Name, $Detail)
}

function New-CleanTestTask {
    param(
        [Parameter(Mandatory = $true)][string]$Workspace,
        [Parameter(Mandatory = $true)][string]$Id
    )
    $res = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $Workspace,
        '-Slug', 'test',
        '-Goal', 'Test task',
        '-TaskId', $Id,
        '-Json'
    )
    if ($res.Code -ne 0) {
        throw ("New-HcTask failed for {0}: {1}" -f $Id, $res.Output)
    }
    return ($res.Output.Trim() | ConvertFrom-Json)
}

$tmpBase = Join-Path ([IO.Path]::GetTempPath()) ('hc-score-test-' + [guid]::NewGuid().ToString('N').Substring(0, 12))
$createdJunctions = [Collections.Generic.List[string]]::new()

try {
    New-Item -ItemType Directory -Path $tmpBase -Force | Out-Null

    # T1: New-HcTask Git + H4 baseline & backup
    $gitRepo = Join-Path $tmpBase 'git-repo'
    $extBackup = Join-Path $tmpBase 'ext-backup'
    New-Item -ItemType Directory -Path (Join-Path $gitRepo '.hc') -Force | Out-Null
    Write-Utf8Lf -Path (Join-Path $gitRepo '.hc\.gitignore') -Content "custom.tmp`n"
    Write-Utf8Lf -Path (Join-Path $gitRepo 'tracked.txt') -Content "line1`n"
    $null = Invoke-GitLocal -Dir $gitRepo -Arguments @('init')
    $null = Invoke-GitLocal -Dir $gitRepo -Arguments @('config', 'user.email', 'test@example.com')
    $null = Invoke-GitLocal -Dir $gitRepo -Arguments @('config', 'user.name', 'Test User')
    $null = Invoke-GitLocal -Dir $gitRepo -Arguments @('add', 'tracked.txt')
    $null = Invoke-GitLocal -Dir $gitRepo -Arguments @('commit', '-m', 'init')

    # Staged edit, unstaged edit, untracked file
    Write-Utf8Lf -Path (Join-Path $gitRepo 'staged.txt') -Content "staged-v1`n"
    $null = Invoke-GitLocal -Dir $gitRepo -Arguments @('add', 'staged.txt')
    Write-Utf8Lf -Path (Join-Path $gitRepo 'tracked.txt') -Content "line1-modified`n"
    $fixturePath = Join-Path $gitRepo 'fixture.txt'
    Write-Utf8Lf -Path $fixturePath -Content "original-fixture`n"
    $origFixtureHash = Get-Sha256Hex -FilePath $fixturePath

    $r1 = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $gitRepo,
        '-Slug', 'h4-check',
        '-Goal', 'Verify H4 baseline',
        '-TaskId', '20261225080000-h4',
        '-BackupDir', $extBackup,
        '-Json'
    )
    Assert-True -Name 'T1 New-HcTask Git exit 0' -Condition ($r1.Code -eq 0) -Detail $r1.Output
    $t1 = $r1.Output.Trim() | ConvertFrom-Json

    $giLines = @(([IO.File]::ReadAllText((Join-Path $gitRepo '.hc\.gitignore'), $utf8NoBom)) -split "`n")
    Assert-True -Name 'T1 .hc/.gitignore preserves custom.tmp and adds *' -Condition (($giLines -ccontains 'custom.tmp') -and ($giLines -ccontains '*')) -Detail ($giLines -join ',')
    Assert-True -Name 'T1 creates baseline patches and metadata' -Condition (
        (Test-Path -LiteralPath $t1.task_md) -and
        (Test-Path -LiteralPath $t1.baseline_json) -and
        (Test-Path -LiteralPath $t1.manifest_json) -and
        (Test-Path -LiteralPath (Join-Path $t1.task_dir 'baseline-cached.patch')) -and
        (Test-Path -LiteralPath (Join-Path $t1.task_dir 'baseline-unstaged.patch'))
    ) -Detail 'missing expected artifact'

    # Overwrite untracked fixture while keeping git status listing identical (H4)
    $statusBefore = Invoke-GitLocal -Dir $gitRepo -Arguments @('status', '--porcelain=v1', '--untracked-files=all')
    Write-Utf8Lf -Path $fixturePath -Content "tampered-fixture`n"
    $statusAfter = Invoke-GitLocal -Dir $gitRepo -Arguments @('status', '--porcelain=v1', '--untracked-files=all')
    $baselineObj = [IO.File]::ReadAllText($t1.baseline_json, $utf8NoBom) | ConvertFrom-Json
    $fixtureEntry = @($baselineObj.paths | Where-Object { $_.path -eq 'fixture.txt' })[0]
    $afterHash = Get-Sha256Hex -FilePath $fixturePath
    $backupHash = Get-Sha256Hex -FilePath $fixtureEntry.backup_path
    Assert-True -Name 'T1 H4 detects overwritten untracked file and keeps restorable backup' -Condition (
        ($statusBefore -ceq $statusAfter) -and
        ($fixtureEntry.sha256 -ceq $origFixtureHash) -and
        ($afterHash -cne $fixtureEntry.sha256) -and
        ($backupHash -ceq $origFixtureHash)
    ) -Detail "before=$origFixtureHash after=$afterHash backup=$backupHash"

    # T2: Collision suffix + non-Git external RecordRoot
    $t2a = New-CleanTestTask -Workspace $gitRepo -Id '20261225080000-dup'
    $t2b = New-CleanTestTask -Workspace $gitRepo -Id '20261225080000-dup'
    Assert-True -Name 'T2 collision retries with -2 suffix' -Condition ($t2b.task_id -ceq '20261225080000-dup-2' -and (Test-Path -LiteralPath $t2a.task_md)) -Detail $t2b.task_id

    $nonGitDir = Join-Path $tmpBase 'non-git'
    $extRecords = Join-Path $tmpBase 'ext-records'
    New-Item -ItemType Directory -Path $nonGitDir -Force | Out-Null
    Write-Utf8Lf -Path (Join-Path $nonGitDir 'note.txt') -Content "hello`n"
    $r2 = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $nonGitDir,
        '-RecordRoot', $extRecords,
        '-Slug', 'nongit',
        '-Goal', 'Non-Git task',
        '-AllowedPaths', 'note.txt',
        '-Json'
    )
    $t2ng = $r2.Output.Trim() | ConvertFrom-Json
    $ngBaseline = [IO.File]::ReadAllText($t2ng.baseline_json, $utf8NoBom) | ConvertFrom-Json
    Assert-True -Name 'T2 non-Git external RecordRoot hashes allowed file' -Condition (
        ($r2.Code -eq 0) -and (-not $ngBaseline.is_git) -and
        (@($ngBaseline.paths | Where-Object { $_.path -eq 'note.txt' -and $_.sha256 }).Count -eq 1)
    ) -Detail $r2.Output

    # T3: Test-HcTaskState positive & negative
    $stateWs = Join-Path $tmpBase 'state-ws'
    New-Item -ItemType Directory -Path $stateWs -Force | Out-Null
    $t3 = New-CleanTestTask -Workspace $stateWs -Id '20261225080000-state'
    $validReport = @"
# 20261225080000-state

## A1 R0 #1 $emDash 2026-12-25T08:00:00+08:00

- Status: checkpoint
- Read: baseline
- Result: drafted
- Evidence: ok
- Next: continue
- Ownership: handed back

## A1 R0 #2 $emDash 2026-12-25T08:05:00+08:00

- Status: done
- Read: baseline
- Result: completed
- Evidence: tests passed
- Next: accept
- Ownership: released
"@
    $reportPath = Join-Path $t3.task_dir 'report.md'
    Write-Utf8Lf -Path $reportPath -Content ($validReport + "`n")

    $sOk = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t3.task_dir,
        '-Notification', "20261225080000-state A1 R0 #2 done $reportPath",
        '-CheckAccept', '-WriteOwnership', 'released', '-DeliveryOutcome', 'confirmed'
    )
    Assert-True -Name 'T3 valid state + notification + accept gate passes' -Condition ($sOk.Code -eq 0) -Detail $sOk.Output

    $sFenced = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t3.task_dir, '-CheckAccept', '-WriteOwnership', 'fenced', '-DeliveryOutcome', 'confirmed'
    )
    Assert-True -Name 'T3 rejects accept when write_ownership=fenced' -Condition ($sFenced.Code -eq 1 -and $sFenced.Output -match 'fenced') -Detail $sFenced.Output

    $sUnconf = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t3.task_dir, '-CheckAccept', '-WriteOwnership', 'released', '-DeliveryOutcome', 'unconfirmed'
    )
    Assert-True -Name 'T3 rejects accept when delivery=unconfirmed' -Condition ($sUnconf.Code -eq 1 -and $sUnconf.Output -match 'unconfirmed') -Detail $sUnconf.Output

    $gapReport = $validReport.Replace('## A1 R0 #2', '## A1 R0 #3')
    Write-Utf8Lf -Path $reportPath -Content ($gapReport + "`n")
    $sGap = Invoke-PsScript -ScriptPath $testStateScript -Arguments @('-TaskDir', $t3.task_dir)
    Assert-True -Name 'T3 rejects report entry gap (#1 -> #3)' -Condition ($sGap.Code -eq 1 -and $sGap.Output -match '#2') -Detail $sGap.Output

    $badStatus = $validReport.Replace('Status: done', 'Status: bogus')
    Write-Utf8Lf -Path $reportPath -Content ($badStatus + "`n")
    $sBad = Invoke-PsScript -ScriptPath $testStateScript -Arguments @('-TaskDir', $t3.task_dir)
    Assert-True -Name 'T3 rejects invalid Status value' -Condition ($sBad.Code -eq 1 -and $sBad.Output -match 'bogus') -Detail $sBad.Output

    # T4: H5 sibling tasks preserved + external log
    $cleanWs = Join-Path $tmpBase 'cleanup-ws'
    $extLog = Join-Path $tmpBase 'cleanup-log.md'
    New-Item -ItemType Directory -Path $cleanWs -Force | Out-Null
    $h5This = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-this'
    $h5Other = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-other'
    Write-Utf8Lf -Path (Join-Path $cleanWs '.hc\.gitignore') -Content "*`n"
    $rH5 = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h5This.task_dir,
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected',
        '-RecordOutputPath', $extLog
    )
    Assert-True -Name 'T4 H5 cleans owned task and preserves sibling + .gitignore' -Condition (
        ($rH5.Code -eq 0) -and
        (-not (Test-Path -LiteralPath $h5This.task_dir)) -and
        (Test-Path -LiteralPath $h5Other.task_md) -and
        (Test-Path -LiteralPath (Join-Path $cleanWs '.hc\.gitignore')) -and
        (([IO.File]::ReadAllText($extLog, $utf8NoBom)) -match 'deleted:')
    ) -Detail $rH5.Output

    # T5: H6 unknown file preserved + parent dir kept non-empty
    $h6 = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-h6'
    $userNote = Join-Path $h6.task_dir 'user-note.txt'
    Write-Utf8Lf -Path $userNote -Content "keep me`n"
    $rH6 = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h6.task_dir,
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected',
        '-RecordOutputPath', $extLog
    )
    Assert-True -Name 'T5 H6 deletes owned files and preserves unknown user file' -Condition (
        ($rH6.Code -eq 0) -and
        (-not (Test-Path -LiteralPath $h6.task_md)) -and
        (Test-Path -LiteralPath $userNote) -and
        ($rH6.Output -match 'skipped/retained.*user-note\.txt')
    ) -Detail $rH6.Output

    # T6: H7 junction safety + path-escape refusal + .hc root refusal
    $rRoot = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', (Join-Path $cleanWs '.hc'),
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected'
    )
    Assert-True -Name 'T6 refuses cleaning shared .hc root' -Condition ($rRoot.Code -eq 1) -Detail $rRoot.Output

    $h7 = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-h7'
    $extTarget = Join-Path $tmpBase 'external-target'
    New-Item -ItemType Directory -Path $extTarget -Force | Out-Null
    $canary = Join-Path $extTarget 'canary.txt'
    Write-Utf8Lf -Path $canary -Content "do not delete`n"
    $unownedLink = Join-Path $h7.task_dir 'unowned-link'
    $ownedLink = Join-Path $h7.task_dir 'owned-link'

    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $null = & cmd /c mklink /J "`"$unownedLink`"" "`"$extTarget`"" 2>&1
    $jCode1 = $LASTEXITCODE
    $null = & cmd /c mklink /J "`"$ownedLink`"" "`"$extTarget`"" 2>&1
    $jCode2 = $LASTEXITCODE
    $ErrorActionPreference = $prevEap

    if ($jCode1 -ne 0 -or $jCode2 -ne 0) {
        Write-Skip -Name 'T6 H7 NTFS junction' -Detail 'sandbox blocked mklink /J; run outside sandbox to verify'
    }
    else {
        $createdJunctions.Add($unownedLink)
        $createdJunctions.Add($ownedLink)
        $rH7 = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
            '-TaskDir', $h7.task_dir,
            '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected',
            '-ExtraOwnedPaths', 'owned-link',
            '-RecordOutputPath', $extLog
        )
        Assert-True -Name 'T6 H7 unlinks owned junction, keeps unowned junction and external canary' -Condition (
            ($rH7.Code -eq 0) -and
            (Test-Path -LiteralPath $canary) -and
            (Test-Path -LiteralPath $unownedLink) -and
            (-not (Test-Path -LiteralPath $ownedLink))
        ) -Detail $rH7.Output
    }

    # T7: H8 fenced & active dependents block cleanup
    $h8 = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-h8'
    $rH8Fenced = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h8.task_dir,
        '-WriteOwnership', 'fenced', '-Acceptance', 'accepted', '-ArtifactsCollected',
        '-RecordOutputPath', $extLog
    )
    $rH8Deps = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h8.task_dir,
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected', '-HasActiveDependents',
        '-RecordOutputPath', $extLog
    )
    Assert-True -Name 'T7 H8 blocks cleanup when fenced or active dependents exist' -Condition (
        ($rH8Fenced.Code -eq 2) -and ($rH8Deps.Code -eq 2) -and (Test-Path -LiteralPath $h8.task_md)
    ) -Detail "$($rH8Fenced.Output) | $($rH8Deps.Output)"

    # T8: H9 interrupted / pending / takeover + RecordOutputPath inside TaskDir
    $h9 = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-h9'
    $rH9Int = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h9.task_dir,
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected', '-Interrupted'
    )
    $rH9Pend = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h9.task_dir,
        '-WriteOwnership', 'released', '-Acceptance', 'pending', '-ArtifactsCollected'
    )
    $rH9Take = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h9.task_dir,
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected', '-UserTakeover'
    )
    $rH9BadLog = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h9.task_dir,
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected',
        '-RecordOutputPath', (Join-Path $h9.task_dir 'inside.log')
    )
    Assert-True -Name 'T8 H9 preserves interrupted/pending/takeover records and rejects inside log path' -Condition (
        ($rH9Int.Code -eq 2) -and ($rH9Pend.Code -eq 2) -and ($rH9Take.Code -eq 2) -and
        ($rH9BadLog.Code -eq 1) -and (Test-Path -LiteralPath $h9.task_md)
    ) -Detail "int=$($rH9Int.Code) pend=$($rH9Pend.Code) take=$($rH9Take.Code) badLog=$($rH9BadLog.Code)"

    # T9: H10 legacy dir without manifest.json
    $legacyDir = Join-Path $cleanWs '.hc\legacy-old-task'
    New-Item -ItemType Directory -Path $legacyDir -Force | Out-Null
    $legacyTask = Join-Path $legacyDir 'task.md'
    Write-Utf8Lf -Path $legacyTask -Content "# legacy`n"
    $rH10 = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $legacyDir,
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected',
        '-RecordOutputPath', $extLog
    )
    Assert-True -Name 'T9 H10 preserves legacy directory lacking manifest.json' -Condition (
        ($rH10.Code -eq 2) -and (Test-Path -LiteralPath $legacyTask)
    ) -Detail $rH10.Output

    # T10: New-HcTask -ProtectedPaths missing path + -PrivatePatches enforcement
    $rPrivFail = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $gitRepo,
        '-Slug', 'priv-fail',
        '-Goal', 'Should fail without BackupDir',
        '-TaskId', '20261225080000-privfail',
        '-PrivatePatches'
    )
    Assert-True -Name 'T10 -PrivatePatches without -BackupDir fails' -Condition ($rPrivFail.Code -ne 0 -and $rPrivFail.Output -match 'BackupDir') -Detail $rPrivFail.Output

    $privBackup = Join-Path $tmpBase 'priv-backup'
    $dotEnvPath = Join-Path $gitRepo '.env'
    Write-Utf8Lf -Path $dotEnvPath -Content "SECRET_KEY=dummy`n"
    $dotEnvHash = Get-Sha256Hex -FilePath $dotEnvPath
    $ignoredFixPath = Join-Path $gitRepo 'ignored-fixture.bin'
    [IO.File]::WriteAllBytes($ignoredFixPath, [byte[]](0, 1, 2, 13, 10, 255))
    $ignoredFixHash = Get-Sha256Hex -FilePath $ignoredFixPath
    Write-Utf8Lf -Path (Join-Path $gitRepo '.gitignore') -Content ".env`nignored-fixture.bin`n"

    # Reject -BackupDir placed inside shared .hc/
    $rBadBackup = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $gitRepo,
        '-Slug', 'bad-backup',
        '-Goal', 'Backup inside .hc must fail',
        '-TaskId', '20261225080000-badbackup',
        '-BackupDir', (Join-Path $gitRepo '.hc\backups')
    )
    Assert-True -Name 'T10 rejects -BackupDir inside shared .hc/' -Condition ($rBadBackup.Code -ne 0 -and $rBadBackup.Output -match '\.hc/') -Detail $rBadBackup.Output

    $prevT10 = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $t10Cmd = "& '$newTaskScript' -WorkspaceRoot '$gitRepo' -Slug 'priv-ok' -Goal 'Private patches, dotfiles, ignored AllowedPaths, missing protected path' -TaskId '20261225080000-privok' -AllowedPaths 'ignored-fixture.bin' -ProtectedPaths @('.env', 'does-not-exist.dat') -BackupDir '$privBackup' -PrivatePatches -Json"
        $t10Out = & powershell -NoProfile -Command $t10Cmd 2>&1 | Out-String
        $t10Code = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prevT10
    }
    $rPrivOk = [pscustomobject]@{ Code = $t10Code; Output = $t10Out }
    Assert-True -Name 'T10 -PrivatePatches with -BackupDir exits 0' -Condition ($rPrivOk.Code -eq 0) -Detail $rPrivOk.Output
    $t10 = $rPrivOk.Output.Trim() | ConvertFrom-Json
    $t10BaseRaw = [IO.File]::ReadAllText($t10.baseline_json, $utf8NoBom)
    $t10Base = $t10BaseRaw | ConvertFrom-Json
    $missingEntry = @($t10Base.paths | Where-Object { $_.path -eq 'does-not-exist.dat' })
    $dotEnvEntry = @($t10Base.paths | Where-Object { $_.path -eq '.env' })
    $ignoredEntry = @($t10Base.paths | Where-Object { $_.path -eq 'ignored-fixture.bin' })
    $patchesInTaskDir = @(Get-ChildItem -LiteralPath $t10.task_dir -Filter '*.patch' -File)
    $privManifestPath = Join-Path (Join-Path $privBackup '20261225080000-privok') 'backup-manifest.json'
    $privManifest = [IO.File]::ReadAllText($privManifestPath, $utf8NoBom) | ConvertFrom-Json
    $privateCachedExists = ($privManifest.cached_patch -and (Test-Path -LiteralPath $privManifest.cached_patch))
    $privateUnstagedExists = ($privManifest.unstaged_patch -and (Test-Path -LiteralPath $privManifest.unstaged_patch))
    $noBackupPathLeak = (-not $t10BaseRaw.Contains($privBackup))
    Assert-True -Name 'T10 preserves .env/ignored AllowedPaths/missing path and hides private backup paths' -Condition (
        ($missingEntry.Count -eq 1) -and (-not $missingEntry[0].exists) -and
        ($missingEntry[0].PSObject.Properties['link_target'] -ne $null) -and
        ($dotEnvEntry.Count -eq 1) -and $dotEnvEntry[0].exists -and ($dotEnvEntry[0].sha256 -ceq $dotEnvHash) -and
        ($ignoredEntry.Count -eq 1) -and $ignoredEntry[0].exists -and ($ignoredEntry[0].sha256 -ceq $ignoredFixHash) -and
        ($t10Base.patches_private -eq $true) -and
        ($t10Base.cached_patch -ceq '<private>') -and
        ($t10Base.unstaged_patch -ceq '<private>') -and
        ($patchesInTaskDir.Count -eq 0) -and
        $privateCachedExists -and
        $privateUnstagedExists -and
        $noBackupPathLeak
    ) -Detail "missing=$($missingEntry.Count) dotenv=$($dotEnvEntry.Count) ignored=$($ignoredEntry.Count) inTask=$($patchesInTaskDir.Count) leak=$(-not $noBackupPathLeak)"

    # T11: Security traversal, non-Git -PrivatePatches, non-ASCII / '->' filenames, -CoordinatingOnly
    $rBadId = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $gitRepo, '-Slug', 'bad', '-Goal', 'Bad ID', '-TaskId', '..\..\escaped'
    )
    Assert-True -Name 'T11 rejects -TaskId traversal' -Condition ($rBadId.Code -ne 0) -Detail $rBadId.Output

    $rBadAllow = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $gitRepo, '-Slug', 'bad', '-Goal', 'Bad allow', '-TaskId', '20261225080000-badallow', '-AllowedPaths', '..\outside.txt'
    )
    $rBadProt = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $gitRepo, '-Slug', 'bad', '-Goal', 'Bad prot', '-TaskId', '20261225080000-badprot', '-ProtectedPaths', '..\outside.txt'
    )
    Assert-True -Name 'T11 rejects -AllowedPaths/-ProtectedPaths traversal' -Condition ($rBadAllow.Code -ne 0 -and $rBadProt.Code -ne 0) -Detail "allow=$($rBadAllow.Code) prot=$($rBadProt.Code)"

    # Non-Git -PrivatePatches must redact backup_path and emit backup-manifest.json
    $ngPrivBackup = Join-Path $tmpBase 'ng-priv-backup'
    $rNgPriv = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $nonGitDir, '-RecordRoot', $extRecords, '-Slug', 'ngpriv', '-Goal', 'Non-Git private',
        '-TaskId', '20261225080000-ngpriv', '-AllowedPaths', 'note.txt', '-BackupDir', $ngPrivBackup, '-PrivatePatches', '-Json'
    )
    $tNgPriv = $rNgPriv.Output.Trim() | ConvertFrom-Json
    $ngPrivRaw = [IO.File]::ReadAllText($tNgPriv.baseline_json, $utf8NoBom)
    $ngPrivBase = $ngPrivRaw | ConvertFrom-Json
    $ngPrivManifest = Join-Path (Join-Path $ngPrivBackup '20261225080000-ngpriv') 'backup-manifest.json'
    Assert-True -Name 'T11 non-Git -PrivatePatches redacts backup_path and writes backup-manifest.json' -Condition (
        ($rNgPriv.Code -eq 0) -and ($ngPrivBase.patches_private -eq $true) -and
        (-not $ngPrivRaw.Contains($ngPrivBackup)) -and
        (Test-Path -LiteralPath $ngPrivManifest)
    ) -Detail $ngPrivRaw

    # Git untracked non-ASCII filename (cafe) and filename with spaces/dashes
    $cafeName = 'caf' + [char]0x00E9 + '.txt'
    $spacedName = 'a - b with spaces.txt'
    $cafePath = Join-Path $gitRepo $cafeName
    $spacedPath = Join-Path $gitRepo $spacedName
    Write-Utf8Lf -Path $cafePath -Content "espresso`n"
    Write-Utf8Lf -Path $spacedPath -Content "spaced`n"
    $cafeHash = Get-Sha256Hex -FilePath $cafePath
    $spacedHash = Get-Sha256Hex -FilePath $spacedPath
    $rNames = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $gitRepo, '-Slug', 'names', '-Goal', 'Special names', '-TaskId', '20261225080000-names', '-CoordinatingOnly', '-Json'
    )
    $tNames = $rNames.Output.Trim() | ConvertFrom-Json
    $namesBase = [IO.File]::ReadAllText($tNames.baseline_json, $utf8NoBom) | ConvertFrom-Json
    $cafeEntry = @($namesBase.paths | Where-Object { $_.path -ceq $cafeName })
    $spacedEntry = @($namesBase.paths | Where-Object { $_.path -ceq $spacedName })
    $namesTaskText = [IO.File]::ReadAllText($tNames.task_md, $utf8NoBom)
    Assert-True -Name 'T11 Git -z handles non-ASCII and spaced filenames; -CoordinatingOnly omits attempt' -Condition (
        ($rNames.Code -eq 0) -and
        ($cafeEntry.Count -eq 1) -and $cafeEntry[0].exists -and ($cafeEntry[0].sha256 -ceq $cafeHash) -and
        ($spacedEntry.Count -eq 1) -and $spacedEntry[0].exists -and ($spacedEntry[0].sha256 -ceq $spacedHash) -and
        ($namesTaskText -notmatch '(?m)^-\s+attempt:\s*A1')
    ) -Detail "cafe=$($cafeEntry.Count) spaced=$($spacedEntry.Count)"

    # T12: Remove-HcTaskRecord unowned empty dir, uppercase .HC, -WhatIfRun, malformed manifest; Test-HcTaskState ## Checks & notification cross-check
    $h12 = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-h12'
    $userEmptyDir = Join-Path $h12.task_dir 'user-empty'
    New-Item -ItemType Directory -Path $userEmptyDir -Force | Out-Null
    $rWhatIf = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h12.task_dir, '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected', '-WhatIfRun'
    )
    Assert-True -Name 'T12 -WhatIfRun reports would-delete and deletes nothing' -Condition (
        ($rWhatIf.Code -eq 0) -and ($rWhatIf.Output -match 'would-delete') -and
        ($rWhatIf.Output -notmatch 'cleanup complete:') -and (Test-Path -LiteralPath $h12.task_md)
    ) -Detail $rWhatIf.Output

    $rEmptyKeep = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h12.task_dir, '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected', '-RecordOutputPath', $extLog
    )
    Assert-True -Name 'T12 preserves unowned empty directory' -Condition (
        ($rEmptyKeep.Code -eq 0) -and (Test-Path -LiteralPath $userEmptyDir) -and
        (-not (Test-Path -LiteralPath $h12.task_md)) -and ($rEmptyKeep.Output -match 'unowned directory')
    ) -Detail $rEmptyKeep.Output

    $rUpperHc = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', (Join-Path $cleanWs '.HC'), '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected'
    )
    Assert-True -Name 'T12 refuses uppercase .HC root' -Condition ($rUpperHc.Code -eq 1) -Detail $rUpperHc.Output

    $badManDir = Join-Path $cleanWs '.hc\20261225080000-badman'
    New-Item -ItemType Directory -Path $badManDir -Force | Out-Null
    Write-Utf8Lf -Path (Join-Path $badManDir 'manifest.json') -Content ('{"schema_version":"abc","task_dir":"' + ($badManDir -replace '\\', '\\\\') + '"}')
    $rBadMan = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $badManDir, '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected', '-RecordOutputPath', $extLog
    )
    Assert-True -Name 'T12 malformed manifest schema_version exits 2 cleanly' -Condition ($rBadMan.Code -eq 2) -Detail $rBadMan.Output

    # Report subheading ## Checks allowed; notification cross-check rejects ghost entry and status mismatch
    $subReport = @"
# 20261225080000-state

## A1 R0 #1 $emDash 2026-12-25T08:00:00+08:00

- Status: blocked
- Read: baseline
- Result: waiting
- Evidence: see below

## Checks

- unit: pending

- Next: wait
- Ownership: active
"@
    Write-Utf8Lf -Path $reportPath -Content ($subReport + "`n")
    $sSubOk = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t3.task_dir, '-Notification', "20261225080000-state A1 R0 #1 blocked $reportPath"
    )
    $sGhost = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t3.task_dir, '-Notification', "20261225080000-state A9 R9 #99 done $reportPath"
    )
    $sMismatch = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t3.task_dir, '-Notification', "20261225080000-state A1 R0 #1 done $reportPath"
    )
    Assert-True -Name 'T12 allows ## Checks subheading and rejects bogus/mismatched notifications' -Condition (
        ($sSubOk.Code -eq 0) -and ($sGhost.Code -eq 1) -and ($sMismatch.Code -eq 1)
    ) -Detail "sub=$($sSubOk.Code):$($sSubOk.Output) ghost=$($sGhost.Code) mismatch=$($sMismatch.Code)"

    # T13: New-HcTask caller-relative path from Push-Location subdir, git-root-relative dirty file, invalid -BaseRef
    $subpkgDir = Join-Path $gitRepo 'subpkg'
    New-Item -ItemType Directory -Path $subpkgDir -Force | Out-Null
    $prevT13 = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $t13Cmd = "Push-Location '$subpkgDir'; try { & '$newTaskScript' -WorkspaceRoot '.' -Slug 'subpkg' -Goal 'Subdir baseline' -TaskId '20261225080000-subpkg' -Json } finally { Pop-Location }"
        $t13Out = & powershell -NoProfile -Command $t13Cmd 2>&1 | Out-String
        $t13Code = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prevT13
    }
    Assert-True -Name 'T13 New-HcTask from subdir Push-Location exits 0' -Condition ($t13Code -eq 0) -Detail $t13Out
    $t13 = $t13Out.Trim() | ConvertFrom-Json
    $t13Base = [IO.File]::ReadAllText($t13.baseline_json, $utf8NoBom) | ConvertFrom-Json
    $trackedEntry = @($t13Base.paths | Where-Object { $_.path -ceq 'tracked.txt' })
    Assert-True -Name 'T13 resolves caller subdir and fingerprints dirty repo-root tracked.txt' -Condition (
        $t13Base.workspace_root.Equals($subpkgDir, [StringComparison]::OrdinalIgnoreCase) -and
        ($trackedEntry.Count -eq 1) -and
        ($trackedEntry[0].exists -eq $true) -and
        ($trackedEntry[0].scope -ceq 'git_root') -and
        ($null -ne $trackedEntry[0].sha256)
    ) -Detail "ws=$($t13Base.workspace_root) trackedCount=$($trackedEntry.Count)"

    $rBadRef = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $gitRepo, '-Slug', 'badref', '-Goal', 'Bad base ref',
        '-TaskId', '20261225080000-badref', '-BaseRef', 'no-such-ref'
    )
    Assert-True -Name 'T13 rejects invalid -BaseRef and cleans up empty task dir' -Condition (
        ($rBadRef.Code -ne 0) -and (-not (Test-Path -LiteralPath (Join-Path $gitRepo '.hc\20261225080000-badref')))
    ) -Detail $rBadRef.Output

    # T14: Test-HcTaskState missing report on notification, stale attempt/rev & path mismatch, -ReportPath, -LeadRecordedReply
    $t14 = New-CleanTestTask -Workspace $stateWs -Id '20261225080000-t14'
    $t14MissingRep = Join-Path $t14.task_dir 'report.md'
    $sNoRep = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t14.task_dir, '-Notification', "20261225080000-t14 A1 R0 #1 done $t14MissingRep"
    )
    Assert-True -Name 'T14 rejects -Notification when report.md is missing' -Condition ($sNoRep.Code -eq 1 -and $sNoRep.Output -match 'does not exist') -Detail $sNoRep.Output

    $t14TaskText = [IO.File]::ReadAllText($t14.task_md, $utf8NoBom)
    $t14TaskText = $t14TaskText -replace '(?m)^-\s+revision:\s*R0\s*$', '- revision: R2'
    $t14TaskText = $t14TaskText -replace '(?m)^-\s+attempt:\s*A1\s*$', '- attempt: A2'
    Write-Utf8Lf -Path $t14.task_md -Content $t14TaskText

    $staleReport = @"
# 20261225080000-t14

## A1 R0 #1 $emDash 2026-12-25T08:00:00+08:00

- Status: blocked
- Read: baseline
- Result: stale
- Evidence: none
- Next: wait
- Ownership: fenced
"@
    Write-Utf8Lf -Path $t14MissingRep -Content ($staleReport + "`n")
    $sStale = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t14.task_dir, '-CheckAccept', '-WriteOwnership', 'released', '-DeliveryOutcome', 'confirmed'
    )
    Assert-True -Name 'T14 rejects -CheckAccept on A2 R2 with stale A1 R0 #1 blocked' -Condition (
        ($sStale.Code -eq 1) -and ($sStale.Output -match 'blocked') -and ($sStale.Output -match 'A2') -and ($sStale.Output -match 'R2')
    ) -Detail $sStale.Output

    $a2Dir = Join-Path $t14.task_dir 'reports'
    New-Item -ItemType Directory -Path $a2Dir -Force | Out-Null
    $a2ReportPath = Join-Path $a2Dir 'A2.md'
    $a2Report = @"
# 20261225080000-t14

## A2 R2 #1 $emDash 2026-12-25T08:10:00+08:00

- Status: done
- Read: baseline
- Result: completed in replacement worktree
- Evidence: checks green
- Next: accept
- Ownership: released
"@
    Write-Utf8Lf -Path $a2ReportPath -Content ($a2Report + "`n")
    $sBadPath = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t14.task_dir, '-ReportPath', $a2ReportPath,
        '-Notification', "20261225080000-t14 A2 R2 #1 done $t14MissingRep",
        '-CheckAccept', '-WriteOwnership', 'released', '-DeliveryOutcome', 'confirmed'
    )
    $sA2Ok = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t14.task_dir, '-ReportPath', $a2ReportPath,
        '-Notification', "20261225080000-t14 A2 R2 #1 done $a2ReportPath",
        '-CheckAccept', '-WriteOwnership', 'released', '-DeliveryOutcome', 'confirmed'
    )
    Assert-True -Name 'T14 rejects mismatched report path and passes matching -ReportPath A2.md' -Condition (
        ($sBadPath.Code -eq 1) -and ($sA2Ok.Code -eq 0)
    ) -Detail "badPath=$($sBadPath.Code):$($sBadPath.Output) ok=$($sA2Ok.Code):$($sA2Ok.Output)"

    $t14Ro = New-CleanTestTask -Workspace $stateWs -Id '20261225080000-t14ro'
    $sRoOk = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t14Ro.task_dir, '-CheckAccept', '-WriteOwnership', 'readonly', '-DeliveryOutcome', 'confirmed', '-LeadRecordedReply'
    )
    $sRoBad = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t14Ro.task_dir, '-CheckAccept', '-WriteOwnership', 'released', '-DeliveryOutcome', 'confirmed', '-LeadRecordedReply'
    )
    Assert-True -Name 'T14 -LeadRecordedReply passes only for readonly without report file' -Condition (
        ($sRoOk.Code -eq 0) -and ($sRoBad.Code -eq 1)
    ) -Detail "roOk=$($sRoOk.Code):$($sRoOk.Output) roBad=$($sRoBad.Code)"

    # T15: Remove-HcTaskRecord with unwritable -RecordOutputPath (existing directory) deletes nothing
    $h15 = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-h15'
    $logIsDir = Join-Path $tmpBase 'log-is-a-dir'
    New-Item -ItemType Directory -Path $logIsDir -Force | Out-Null
    $rH15 = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h15.task_dir,
        '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected',
        '-RecordOutputPath', $logIsDir
    )
    Assert-True -Name 'T15 unwritable -RecordOutputPath (dir) exits 1 and preserves task.md, baseline.json, manifest.json' -Condition (
        ($rH15.Code -eq 1) -and
        (Test-Path -LiteralPath $h15.task_md) -and
        (Test-Path -LiteralPath $h15.baseline_json) -and
        (Test-Path -LiteralPath $h15.manifest_json)
    ) -Detail $rH15.Output

    # T16: New-HcTask.ps1 -SpecJson via powershell -NoProfile -File
    $specWs = Join-Path $tmpBase 'spec-new-ws'
    New-Item -ItemType Directory -Path $specWs -Force | Out-Null
    Write-Utf8Lf -Path (Join-Path $specWs 'a.txt') -Content "alpha`n"
    Write-Utf8Lf -Path (Join-Path $specWs 'b.txt') -Content "beta`n"
    Write-Utf8Lf -Path (Join-Path $specWs 'keep1.txt') -Content "k1`n"
    Write-Utf8Lf -Path (Join-Path $specWs 'keep2.txt') -Content "k2`n"
    $specDir = Join-Path $tmpBase 'specs'
    New-Item -ItemType Directory -Path $specDir -Force | Out-Null

    $snakeGoal = '实现 "引号" 和 ''单引号'' 的检查'
    $snakeConstraints = '保持只读，不修改 keep1/keep2。'
    $newSnakePath = Join-Path $specDir 'new-snake.json'
    Write-Utf8Lf -Path $newSnakePath -Content (([ordered]@{
        workspace_root  = $specWs
        slug            = 'spec-snake'
        goal            = $snakeGoal
        constraints     = $snakeConstraints
        allowed_paths   = @('a.txt', 'b.txt')
        protected_paths = @('keep1.txt', 'keep2.txt')
    }) | ConvertTo-Json -Depth 4)
    $rNewSnake = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $newSnakePath, '-Json')
    $snakeJson = if ($rNewSnake.Code -eq 0) { $rNewSnake.Output.Trim() | ConvertFrom-Json } else { $null }
    $snakeBase = if ($null -ne $snakeJson) { [IO.File]::ReadAllText($snakeJson.baseline_json, $utf8NoBom) | ConvertFrom-Json } else { $null }
    $snakeTaskMd = if ($null -ne $snakeJson) { [IO.File]::ReadAllText($snakeJson.task_md, $utf8NoBom) } else { '' }
    $allFourHashed = $false
    if ($null -ne $snakeBase) {
        $allRecs = @($snakeBase.paths)
        $names = @($allRecs | ForEach-Object { [string]$_.path })
        $allFourHashed = (
            ($names -contains 'a.txt') -and ($names -contains 'b.txt') -and
            ($names -contains 'keep1.txt') -and ($names -contains 'keep2.txt') -and
            (@($allRecs | Where-Object { [string]::IsNullOrWhiteSpace([string]$_.sha256) }).Count -eq 0)
        )
    }
    Assert-True -Name 'T16 New-HcTask -SpecJson (snake_case) hashes all 4 array paths and preserves quotes/Unicode' -Condition (
        ($rNewSnake.Code -eq 0) -and $allFourHashed -and
        ($snakeTaskMd.Contains($snakeGoal)) -and ($snakeTaskMd.Contains($snakeConstraints))
    ) -Detail $rNewSnake.Output

    $newPascalPath = Join-Path $specDir 'new-pascal.json'
    Write-Utf8Lf -Path $newPascalPath -Content (([ordered]@{
        WorkspaceRoot    = $specWs
        Slug             = 'spec-pascal'
        Goal             = 'Coordinating task via PascalCase spec'
        CoordinatingOnly = $true
        Json             = $true
    }) | ConvertTo-Json -Depth 4)
    $rNewPascal = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $newPascalPath)
    $pascalJson = if ($rNewPascal.Code -eq 0) { $rNewPascal.Output.Trim() | ConvertFrom-Json } else { $null }
    $pascalTaskMd = if ($null -ne $pascalJson) { [IO.File]::ReadAllText($pascalJson.task_md, $utf8NoBom) } else { '' }
    Assert-True -Name 'T16 New-HcTask -SpecJson (PascalCase) honors CoordinatingOnly and embedded Json=true' -Condition (
        ($rNewPascal.Code -eq 0) -and ($null -ne $pascalJson) -and ($pascalTaskMd -notmatch '(?m)^-\s+attempt:')
    ) -Detail $rNewPascal.Output

    $badUnknownPath = Join-Path $specDir 'new-bad-unknown.json'
    Write-Utf8Lf -Path $badUnknownPath -Content (([ordered]@{
        workspace_root = $specWs; slug = 'bad'; goal = 'bad'; protected_path = 'keep1.txt'
    }) | ConvertTo-Json)
    $badDupPath = Join-Path $specDir 'new-bad-dup.json'
    Write-Utf8Lf -Path $badDupPath -Content (([ordered]@{
        workspace_root = $specWs; WorkspaceRoot = $specWs; slug = 'bad'; goal = 'bad'
    }) | ConvertTo-Json)
    $badMissingGoalPath = Join-Path $specDir 'new-bad-nogoal.json'
    Write-Utf8Lf -Path $badMissingGoalPath -Content (([ordered]@{
        workspace_root = $specWs; slug = 'bad'
    }) | ConvertTo-Json)
    $missingSpecPath = Join-Path $specDir 'does-not-exist.json'
    $rBadUnk = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $badUnknownPath)
    $rBadDup = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $badDupPath)
    $rBadNoGoal = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $badMissingGoalPath)
    $rBadMiss = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $missingSpecPath)
    Assert-True -Name 'T16 New-HcTask -SpecJson rejects unknown key, duplicate alias, missing Goal, and missing file' -Condition (
        ($rBadUnk.Code -ne 0 -and $rBadUnk.Output -match 'Unknown') -and
        ($rBadDup.Code -ne 0 -and $rBadDup.Output -match 'Duplicate') -and
        ($rBadNoGoal.Code -ne 0 -and $rBadNoGoal.Output -match 'Goal') -and
        ($rBadMiss.Code -ne 0 -and $rBadMiss.Output -match 'not found')
    ) -Detail "unk=$($rBadUnk.Code) dup=$($rBadDup.Code) nogoal=$($rBadNoGoal.Code) miss=$($rBadMiss.Code)"

    # T17: Remove-HcTaskRecord.ps1 -SpecJson via powershell -NoProfile -File
    $h17 = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-h17'
    $h17Report = Join-Path $h17.task_dir 'report.md'
    $h17Notes = Join-Path $h17.task_dir 'notes.txt'
    $h17Unowned = Join-Path $h17.task_dir 'keep-unowned.txt'
    Write-Utf8Lf -Path $h17Report -Content "report`n"
    Write-Utf8Lf -Path $h17Notes -Content "notes`n"
    Write-Utf8Lf -Path $h17Unowned -Content "keep`n"
    $h17Log = Join-Path $tmpBase 'h17-cleanup.log'
    $rmSpecPath = Join-Path $specDir 'rm-snake.json'
    Write-Utf8Lf -Path $rmSpecPath -Content (([ordered]@{
        task_dir            = $h17.task_dir
        write_ownership     = 'released'
        acceptance          = 'accepted'
        artifacts_collected = $true
        extra_owned_paths   = @('report.md', 'notes.txt')
        record_output_path  = $h17Log
    }) | ConvertTo-Json -Depth 4)

    $rRmPreview = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', $rmSpecPath, '-WhatIfRun', '-Json')
    $previewJson = if ($rRmPreview.Code -eq 0) { $rRmPreview.Output.Trim() | ConvertFrom-Json } else { $null }
    $previewPaths = if ($null -ne $previewJson) { @($previewJson.outcomes | ForEach-Object { [string]$_.path }) } else { @() }
    Assert-True -Name 'T17 Remove-HcTaskRecord -SpecJson -WhatIfRun previews extra owned paths and deletes nothing' -Condition (
        ($rRmPreview.Code -eq 0) -and ($null -ne $previewJson) -and ([bool]$previewJson.what_if) -and
        ($previewPaths -contains 'report.md') -and ($previewPaths -contains 'notes.txt') -and
        (Test-Path -LiteralPath $h17Report) -and (Test-Path -LiteralPath $h17Notes) -and (Test-Path -LiteralPath $h17Unowned)
    ) -Detail $rRmPreview.Output

    $rRmRun = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', $rmSpecPath, '-Json')
    $rmLogText = if (Test-Path -LiteralPath $h17Log) { [IO.File]::ReadAllText($h17Log, $utf8NoBom) } else { '' }
    Assert-True -Name 'T17 Remove-HcTaskRecord -SpecJson deletes extra owned paths, keeps unowned file, and logs' -Condition (
        ($rRmRun.Code -eq 0) -and
        (-not (Test-Path -LiteralPath $h17Report)) -and (-not (Test-Path -LiteralPath $h17Notes)) -and
        (Test-Path -LiteralPath $h17Unowned) -and ($rmLogText -match 'deleted: report\.md')
    ) -Detail $rRmRun.Output

    $h17b = New-CleanTestTask -Workspace $cleanWs -Id '20261225080000-h17b'
    $rmBadEnumPath = Join-Path $specDir 'rm-bad-enum.json'
    Write-Utf8Lf -Path $rmBadEnumPath -Content (([ordered]@{
        task_dir = $h17b.task_dir; write_ownership = 'unknown'; acceptance = 'accepted'
    }) | ConvertTo-Json)
    $rmBadUnkPath = Join-Path $specDir 'rm-bad-unk.json'
    Write-Utf8Lf -Path $rmBadUnkPath -Content (([ordered]@{
        task_dir = $h17b.task_dir; write_ownership = 'released'; acceptance = 'accepted'; bogus_flag = $true
    }) | ConvertTo-Json)
    $rmBlockedPath = Join-Path $specDir 'rm-blocked.json'
    Write-Utf8Lf -Path $rmBlockedPath -Content (([ordered]@{
        task_dir = $h17b.task_dir; write_ownership = 'released'; acceptance = 'accepted'; artifacts_collected = $true; has_active_dependents = $true
    }) | ConvertTo-Json)
    $rRmEnum = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', $rmBadEnumPath, '-Json')
    $rRmUnk = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', $rmBadUnkPath, '-Json')
    $rRmMiss = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', $missingSpecPath, '-Json')
    $rRmBlk = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', $rmBlockedPath, '-Json')
    Assert-True -Name 'T17 Remove-HcTaskRecord -SpecJson exits 1 on invalid/missing specs, 2 on blocked precondition, deleting nothing' -Condition (
        ($rRmEnum.Code -eq 1) -and ($rRmUnk.Code -eq 1) -and ($rRmMiss.Code -eq 1) -and
        ($rRmBlk.Code -eq 2 -and $rRmBlk.Output -match 'active_dependents') -and
        (Test-Path -LiteralPath $h17b.task_md) -and (Test-Path -LiteralPath $h17b.manifest_json)
    ) -Detail "enum=$($rRmEnum.Code) unk=$($rRmUnk.Code) miss=$($rRmMiss.Code) blk=$($rRmBlk.Code):$($rRmBlk.Output)"

    # T18 (M2): Workspace reparse-ancestor refusal in New-HcTask
    $t18Ws = Join-Path $tmpBase 't18-reparse-ws'
    $t18Ext = Join-Path $tmpBase 't18-ext'
    New-Item -ItemType Directory -Path $t18Ws -Force | Out-Null
    New-Item -ItemType Directory -Path $t18Ext -Force | Out-Null
    Write-Utf8Lf -Path (Join-Path $t18Ext 'secret.txt') -Content "outside`n"
    $t18Junc = Join-Path $t18Ws 'linkdir'
    $t18JuncOk = $false
    try {
        $mkOut = & cmd.exe /c "mklink /J `"$t18Junc`" `"$t18Ext`"" 2>&1 | Out-String
        if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $t18Junc)) {
            $createdJunctions.Add($t18Junc)
            $t18JuncOk = $true
        }
    }
    catch { $t18JuncOk = $false }
    if ($t18JuncOk) {
        $rT18 = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
            '-WorkspaceRoot', $t18Ws, '-Slug', 't18-anc', '-Goal', 'refuse reparse ancestor',
            '-ProtectedPaths', 'linkdir/secret.txt', '-Json'
        )
        Assert-True -Name 'T18 New-HcTask refuses file under workspace junction ancestor' -Condition (
            ($rT18.Code -ne 0) -and ($rT18.Output -match 'reparse point')
        ) -Detail $rT18.Output
    }
    else {
        Write-Skip -Name 'T18 workspace junction ancestor' -Detail 'sandbox blocked mklink /J; run outside sandbox to verify'
    }

    # T19 (M4 + M9): Directory recursive hashing (skipping .git) and explicit default .hc .gitignore maintenance
    $t19Ws = Join-Path $tmpBase 't19-dir-ws'
    New-Item -ItemType Directory -Path (Join-Path $t19Ws 'sub\nested') -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $t19Ws 'sub\.git') -Force | Out-Null
    Write-Utf8Lf -Path (Join-Path $t19Ws 'sub\top.txt') -Content "top`n"
    Write-Utf8Lf -Path (Join-Path $t19Ws 'sub\nested\deep.txt') -Content "deep`n"
    Write-Utf8Lf -Path (Join-Path $t19Ws 'sub\.git\config') -Content "skipme`n"
    Invoke-GitLocal -Dir $t19Ws -Arguments @('init') | Out-Null
    Invoke-GitLocal -Dir $t19Ws -Arguments @('config', 'user.name', 'test') | Out-Null
    Invoke-GitLocal -Dir $t19Ws -Arguments @('config', 'user.email', 'test@example.com') | Out-Null
    Invoke-GitLocal -Dir $t19Ws -Arguments @('add', 'sub/top.txt', 'sub/nested/deep.txt') | Out-Null
    Invoke-GitLocal -Dir $t19Ws -Arguments @('commit', '-m', 'init') | Out-Null

    $explicitHc = Join-Path $t19Ws '.hc'
    $t19SpecPath = Join-Path $specDir 't19-dir.json'
    Write-Utf8Lf -Path $t19SpecPath -Content (([ordered]@{
        workspace_root  = $t19Ws
        record_root     = $explicitHc
        slug            = 't19-dir'
        goal            = 'hash nested dir files and keep .gitignore'
        protected_paths = @('sub')
    }) | ConvertTo-Json -Depth 4)
    $rT19 = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $t19SpecPath, '-Json')
    $t19Json = if ($rT19.Code -eq 0) { $rT19.Output.Trim() | ConvertFrom-Json } else { $null }
    $t19Base = if ($null -ne $t19Json) { [IO.File]::ReadAllText($t19Json.baseline_json, $utf8NoBom) | ConvertFrom-Json } else { $null }
    $t19Names = if ($null -ne $t19Base) { @($t19Base.paths | ForEach-Object { [string]$_.path }) } else { @() }
    $t19DeepExpected = Get-Sha256Hex -FilePath (Join-Path $t19Ws 'sub\nested\deep.txt')
    $t19DeepMatches = @(if ($null -ne $t19Base) { @($t19Base.paths | Where-Object { $_.path -eq 'sub/nested/deep.txt' }) })
    $t19DeepHash = if ($t19DeepMatches.Count -eq 1) { [string]$t19DeepMatches[0].sha256 } else { '' }
    $t19Gi = Join-Path $explicitHc '.gitignore'
    $t19GiOk = (Test-Path -LiteralPath $t19Gi -PathType Leaf) -and (([IO.File]::ReadAllText($t19Gi, $utf8NoBom)) -match '(?m)^\*$')
    Assert-True -Name 'T19 hashes directory descendants recursively (skips .git) and maintains .gitignore for explicit default .hc' -Condition (
        ($rT19.Code -eq 0) -and ($t19Names -contains 'sub/top.txt') -and ($t19Names -contains 'sub/nested/deep.txt') -and
        ($t19Names -notcontains 'sub/.git/config') -and ($t19DeepHash -ceq $t19DeepExpected) -and $t19GiOk
    ) -Detail $rT19.Output

    # T20 (M7 + M8): Child task -BackupDir ordering, parent tasks/ ownership & cleanup guard, rollback on failed New-HcTask
    $t20Ws = Join-Path $tmpBase 't20-child-ws'
    New-Item -ItemType Directory -Path $t20Ws -Force | Out-Null
    Write-Utf8Lf -Path (Join-Path $t20Ws 'app.txt') -Content "app`n"
    Invoke-GitLocal -Dir $t20Ws -Arguments @('init') | Out-Null
    Invoke-GitLocal -Dir $t20Ws -Arguments @('config', 'user.name', 'test') | Out-Null
    Invoke-GitLocal -Dir $t20Ws -Arguments @('config', 'user.email', 'test@example.com') | Out-Null
    Invoke-GitLocal -Dir $t20Ws -Arguments @('add', 'app.txt') | Out-Null
    Invoke-GitLocal -Dir $t20Ws -Arguments @('commit', '-m', 'init') | Out-Null
    Write-Utf8Lf -Path (Join-Path $t20Ws 'app.txt') -Content "app-dirty`n"

    $rT20Parent = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $t20Ws, '-Slug', 't20-parent', '-Goal', 'parent coord', '-CoordinatingOnly', '-Json'
    )
    $t20Parent = $rT20Parent.Output.Trim() | ConvertFrom-Json
    $badBackupInsideHc = Join-Path (Join-Path $t20Ws '.hc') 'bad-backup'
    $rT20BadChild = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $t20Ws, '-ParentTaskDir', $t20Parent.task_dir, '-Slot', 'badslot',
        '-Slug', 'bad', '-Goal', 'should fail', '-BackupDir', $badBackupInsideHc, '-Json'
    )
    $tasksDirCreatedOnFail = Test-Path -LiteralPath (Join-Path $t20Parent.task_dir 'tasks')
    $rT20Child = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $t20Ws, '-ParentTaskDir', $t20Parent.task_dir, '-Slot', 'leaf',
        '-Slug', 'leaf', '-Goal', 'valid child', '-Json'
    )
    $t20Child = if ($rT20Child.Code -eq 0) { $rT20Child.Output.Trim() | ConvertFrom-Json } else { $null }
    $parentManAfter = [IO.File]::ReadAllText($t20Parent.manifest_json, $utf8NoBom) | ConvertFrom-Json
    $parentHasTasksOwned = (@($parentManAfter.owned_disposable_paths) -contains 'tasks')
    $rT20ParentBlocked = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $t20Parent.task_dir, '-WriteOwnership', 'readonly', '-Acceptance', 'accepted', '-ArtifactsCollected', '-Json'
    )
    $parentManifestExistsAfterBlock = Test-Path -LiteralPath $t20Parent.manifest_json
    $rT20ChildRm = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $t20Child.task_dir, '-WriteOwnership', 'readonly', '-Acceptance', 'accepted', '-ArtifactsCollected', '-Json'
    )
    $rT20ParentRm = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $t20Parent.task_dir, '-WriteOwnership', 'readonly', '-Acceptance', 'accepted', '-ArtifactsCollected', '-Json'
    )
    Assert-True -Name 'T20 child validates -BackupDir before tasks/, registers ownership, blocks parent cleanup until child removed' -Condition (
        ($rT20BadChild.Code -ne 0) -and (-not $tasksDirCreatedOnFail) -and
        ($rT20Child.Code -eq 0) -and $parentHasTasksOwned -and
        ($rT20ParentBlocked.Code -eq 2) -and $parentManifestExistsAfterBlock -and
        ($rT20ChildRm.Code -eq 0) -and ($rT20ParentRm.Code -eq 0) -and (-not (Test-Path -LiteralPath $t20Parent.task_dir))
    ) -Detail "bad=$($rT20BadChild.Code) tasksOnFail=$tasksDirCreatedOnFail owned=$parentHasTasksOwned pBlk=$($rT20ParentBlocked.Code) manKept=$parentManifestExistsAfterBlock cRm=$($rT20ChildRm.Code) pRm=$($rT20ParentRm.Code)"

    $t20FailDirCountBefore = @(Get-ChildItem -LiteralPath (Join-Path $t20Ws '.hc') -Directory).Count
    $t20LockedFile = Join-Path $t20Ws 'locked-after-patch.txt'
    Write-Utf8Lf -Path $t20LockedFile -Content "locked`n"
    $lockStream = [IO.File]::Open($t20LockedFile, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    $rT20Rollback = $null
    try {
        $rT20Rollback = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
            '-WorkspaceRoot', $t20Ws, '-Slug', 't20-rollback', '-Goal', 'fail after patches',
            '-ProtectedPaths', 'locked-after-patch.txt', '-Json'
        )
    }
    finally {
        $lockStream.Dispose()
    }
    $t20FailDirCountAfter = @(Get-ChildItem -LiteralPath (Join-Path $t20Ws '.hc') -Directory).Count
    Assert-True -Name 'T20 post-patch failure rolls back patch files and leaves no residual task directory' -Condition (
        ($rT20Rollback.Code -ne 0) -and ($t20FailDirCountAfter -eq $t20FailDirCountBefore)
    ) -Detail "code=$($rT20Rollback.Code) before=$t20FailDirCountBefore after=$t20FailDirCountAfter out=$($rT20Rollback.Output)"

    # T21 (M3): Test-HcTaskState requires active attempt for write acceptance & matching report heading
    $t21 = New-CleanTestTask -Workspace $stateWs -Id '20261225113000-t21'
    $t21TaskText = ([IO.File]::ReadAllText($t21.task_md, $utf8NoBom)) -replace '(?m)^-\s+attempt:\s*A1\r?\n', ''
    Write-Utf8Lf -Path $t21.task_md -Content $t21TaskText
    $t21Rep = Join-Path $t21.task_dir 'report.md'
    Write-Utf8Lf -Path $t21Rep -Content @"
# 20261225113000-t21

## A1 R0 #1 $emDash 2026-12-25T11:30:00+08:00

- Status: done
- Read: baseline
- Result: ok
- Evidence: ok
- Next: accept
- Ownership: released
"@
    $rT21NoAttempt = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t21.task_dir, '-CheckAccept', '-WriteOwnership', 'released', '-DeliveryOutcome', 'confirmed'
    )
    $rT21MixedCase = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t21.task_dir, '-CheckAccept', '-WriteOwnership', 'Released', '-DeliveryOutcome', 'confirmed'
    )
    $t21b = New-CleanTestTask -Workspace $stateWs -Id '20261225113000-t21b'
    $t21bRep = Join-Path $t21b.task_dir 'report.md'
    Write-Utf8Lf -Path $t21bRep -Content @"
# wrong-task-id

## A1 R0 #1 $emDash 2026-12-25T11:30:00+08:00

- Status: done
- Read: baseline
- Result: ok
- Evidence: ok
- Next: accept
- Ownership: released
"@
    $rT21WrongHead = Invoke-PsScript -ScriptPath $testStateScript -Arguments @(
        '-TaskDir', $t21b.task_dir, '-CheckAccept', '-WriteOwnership', 'released', '-DeliveryOutcome', 'confirmed'
    )
    Assert-True -Name 'T21 rejects write acceptance without active attempt (incl. mixed-case Released) and mismatched heading' -Condition (
        ($rT21NoAttempt.Code -eq 1 -and $rT21NoAttempt.Output -match "missing active '- attempt:") -and
        ($rT21MixedCase.Code -eq 1 -and $rT21MixedCase.Output -match "missing active '- attempt:") -and
        ($rT21WrongHead.Code -eq 1 -and $rT21WrongHead.Output -match 'heading task ID')
    ) -Detail "noAtt=$($rT21NoAttempt.Code):$($rT21NoAttempt.Output) mixed=$($rT21MixedCase.Code):$($rT21MixedCase.Output) wrongHead=$($rT21WrongHead.Code):$($rT21WrongHead.Output)"

    # T22 (M10): Remove-HcTaskRecord -WhatIfRun is side-effect-free on -RecordOutputPath and simulates empty-dir pruning
    $h22 = New-CleanTestTask -Workspace $cleanWs -Id '20261225113000-h22'
    $h22Log = Join-Path $tmpBase 'h22-preview-must-not-exist.log'
    $rH22 = Invoke-PsScript -ScriptPath $removeScript -Arguments @(
        '-TaskDir', $h22.task_dir, '-WriteOwnership', 'released', '-Acceptance', 'accepted', '-ArtifactsCollected',
        '-RecordOutputPath', $h22Log, '-WhatIfRun', '-Json'
    )
    $h22Json = if ($rH22.Code -eq 0) { $rH22.Output.Trim() | ConvertFrom-Json } else { $null }
    $h22DotOutcome = @(if ($null -ne $h22Json) { @($h22Json.outcomes | Where-Object { $_.path -eq '.' }) })
    Assert-True -Name 'T22 -WhatIfRun does not create -RecordOutputPath and simulates pruning empty owned root dir' -Condition (
        ($rH22.Code -eq 0) -and (-not (Test-Path -LiteralPath $h22Log)) -and
        ($h22DotOutcome.Count -eq 1) -and ($h22DotOutcome[0].status -eq 'would-delete') -and
        (Test-Path -LiteralPath $h22.manifest_json)
    ) -Detail $rH22.Output

    # T23: Strict JSON duplicate-key/null-bool checks, Test-HcTaskState -SpecJson, backup dir collision/namespace safety, pre-existing tasks/
    $t23StateSpec = Join-Path $specDir 't23-state-ok.json'
    Write-Utf8Lf -Path $t23StateSpec -Content (([ordered]@{
        task_dir = $t14Ro.task_dir; check_accept = $true; write_ownership = 'Readonly'; delivery_outcome = 'Confirmed'; lead_recorded_reply = $true
    }) | ConvertTo-Json)
    $rT23StateOk = Invoke-PsScript -ScriptPath $testStateScript -Arguments @('-SpecJson', $t23StateSpec, '-Json')
    $t23DupRm = Join-Path $specDir 't23-rm-dup.json'
    $t23RmTarget = New-CleanTestTask -Workspace $cleanWs -Id '20261225121500-t23rm'
    Write-Utf8Lf -Path $t23DupRm -Content ('{"task_dir":"' + ($t23RmTarget.task_dir -replace '\\', '\\') + '","write_ownership":"released","acceptance":"accepted","artifacts_collected":true,"what_if_run":true,"what_if_run":false}')
    $rT23DupRm = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', $t23DupRm, '-Json')
    $t23NullRm = Join-Path $specDir 't23-rm-null.json'
    Write-Utf8Lf -Path $t23NullRm -Content (([ordered]@{
        task_dir = $t23RmTarget.task_dir; write_ownership = 'released'; acceptance = 'accepted'; artifacts_collected = $true; has_active_dependents = $null
    }) | ConvertTo-Json)
    $rT23NullRm = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', $t23NullRm, '-Json')
    $rT23BadPath = Invoke-PsScript -ScriptPath $removeScript -Arguments @('-SpecJson', 'bad::/path*?', '-Json')
    $t23BadPathJson = if ($rT23BadPath.Code -eq 1) { $rT23BadPath.Output.Trim() | ConvertFrom-Json } else { $null }
    Assert-True -Name 'T23 Test-HcTaskState -SpecJson normalizes case; Remove-HcTaskRecord rejects dup keys, null bool, bad path syntax' -Condition (
        ($rT23StateOk.Code -eq 0) -and
        ($rT23DupRm.Code -eq 1 -and $rT23DupRm.Output -match 'Duplicate JSON key') -and
        ($rT23NullRm.Code -eq 1 -and $rT23NullRm.Output -match 'boolean') -and
        ($rT23BadPath.Code -eq 1 -and $null -ne $t23BadPathJson -and $t23BadPathJson.exit_code -eq 1) -and
        (Test-Path -LiteralPath $t23RmTarget.manifest_json)
    ) -Detail "stateOk=$($rT23StateOk.Code) dupRm=$($rT23DupRm.Code) nullRm=$($rT23NullRm.Code) badPath=$($rT23BadPath.Code)"

    $t23BkWs = Join-Path $tmpBase 't23-bk-ws'
    New-Item -ItemType Directory -Path $t23BkWs -Force | Out-Null
    Write-Utf8Lf -Path (Join-Path $t23BkWs 'baseline-cached.patch') -Content "workspace-file-not-patch`n"
    Write-Utf8Lf -Path (Join-Path $t23BkWs 'backup-manifest.json') -Content "{`"ws`":true}`n"
    Write-Utf8Lf -Path (Join-Path $t23BkWs 'tracked.txt') -Content "v1`n"
    Invoke-GitLocal -Dir $t23BkWs -Arguments @('init') | Out-Null
    Invoke-GitLocal -Dir $t23BkWs -Arguments @('config', 'user.name', 'test') | Out-Null
    Invoke-GitLocal -Dir $t23BkWs -Arguments @('config', 'user.email', 'test@example.com') | Out-Null
    Invoke-GitLocal -Dir $t23BkWs -Arguments @('add', 'tracked.txt') | Out-Null
    Invoke-GitLocal -Dir $t23BkWs -Arguments @('commit', '-m', 'init') | Out-Null
    Write-Utf8Lf -Path (Join-Path $t23BkWs 'tracked.txt') -Content "v2`n"
    Invoke-GitLocal -Dir $t23BkWs -Arguments @('add', 'tracked.txt') | Out-Null

    $t23BkRoot = Join-Path $tmpBase 't23-bk-root'
    $t23PreExist = Join-Path $t23BkRoot '20261225121500-exist'
    New-Item -ItemType Directory -Path $t23PreExist -Force | Out-Null
    $t23Sentinel = Join-Path $t23PreExist 'prior-evidence.txt'
    Write-Utf8Lf -Path $t23Sentinel -Content "keep-me`n"
    $rT23Exist = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $t23BkWs, '-TaskId', '20261225121500-exist', '-Slug', 'exist', '-Goal', 'refuse existing backup',
        '-BackupDir', $t23BkRoot, '-PrivatePatches', '-Json'
    )
    $t23DupNew = Join-Path $specDir 't23-new-dup.json'
    Write-Utf8Lf -Path $t23DupNew -Content ('{"workspace_root":"' + ($t23BkWs -replace '\\', '\\') + '","slug":"dup","goal":"dup","coordinating_only":true,"coordinating_only":false}')
    $rT23DupNew = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $t23DupNew, '-Json')
    $t23NullNew = Join-Path $specDir 't23-new-null.json'
    Write-Utf8Lf -Path $t23NullNew -Content (([ordered]@{
        workspace_root = $t23BkWs; slug = 'nullbool'; goal = 'nullbool'; private_patches = $null
    }) | ConvertTo-Json)
    $rT23NullNew = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $t23NullNew, '-Json')
    $t23NsSpec = Join-Path $specDir 't23-ns.json'
    Write-Utf8Lf -Path $t23NsSpec -Content (([ordered]@{
        workspace_root = $t23BkWs; task_id = '20261225121500-ns2'; slug = 'ns2'; goal = 'namespace separation via spec'
        protected_paths = @('baseline-cached.patch', 'backup-manifest.json'); backup_dir = $t23BkRoot; private_patches = $true
    }) | ConvertTo-Json -Depth 4)
    $rT23Ns2 = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @('-SpecJson', $t23NsSpec, '-Json')
    $t23Ns2Dir = Join-Path $t23BkRoot '20261225121500-ns2'
    $t23PatchText = if (Test-Path -LiteralPath (Join-Path $t23Ns2Dir 'baseline-cached.patch')) { [IO.File]::ReadAllText((Join-Path $t23Ns2Dir 'baseline-cached.patch'), $utf8NoBom) } else { '' }
    $t23CopyOk = Test-Path -LiteralPath (Join-Path $t23Ns2Dir 'files\workspace\baseline-cached.patch') -PathType Leaf
    $t23ManCopyOk = Test-Path -LiteralPath (Join-Path $t23Ns2Dir 'files\workspace\backup-manifest.json') -PathType Leaf
    $t23RealMan = [IO.File]::ReadAllText((Join-Path $t23Ns2Dir 'backup-manifest.json'), $utf8NoBom) | ConvertFrom-Json
    Assert-True -Name 'T23 New-HcTask rejects dup/null bool specs, refuses existing backup dir, separates files/ from metadata' -Condition (
        ($rT23DupNew.Code -ne 0 -and $rT23DupNew.Output -match 'Duplicate JSON key') -and
        ($rT23NullNew.Code -ne 0 -and $rT23NullNew.Output -match 'boolean') -and
        ($rT23Exist.Code -ne 0) -and (Test-Path -LiteralPath $t23Sentinel) -and
        ($rT23Ns2.Code -eq 0) -and $t23CopyOk -and $t23ManCopyOk -and
        ($t23PatchText -match 'tracked\.txt') -and ($t23RealMan.schema_version -eq 1)
    ) -Detail "dupNew=$($rT23DupNew.Code) nullNew=$($rT23NullNew.Code) exist=$($rT23Exist.Code) ns2=$($rT23Ns2.Code) copy=$t23CopyOk manCopy=$t23ManCopyOk"

    $t23ParentDir = (New-CleanTestTask -Workspace $t23BkWs -Id '20261225121500-preparent')
    New-Item -ItemType Directory -Path (Join-Path $t23ParentDir.task_dir 'tasks') -Force | Out-Null
    $rT23PreChild = Invoke-PsScript -ScriptPath $newTaskScript -Arguments @(
        '-WorkspaceRoot', $t23BkWs, '-ParentTaskDir', $t23ParentDir.task_dir, '-Slot', 'child1', '-Slug', 'child1', '-Goal', 'keep pre-existing tasks unowned', '-Json'
    )
    $t23PreMan = [IO.File]::ReadAllText($t23ParentDir.manifest_json, $utf8NoBom) | ConvertFrom-Json
    Assert-True -Name 'T23 New-HcTask does not claim pre-existing unowned tasks/ directory in parent manifest' -Condition (
        ($rT23PreChild.Code -eq 0) -and (@($t23PreMan.owned_disposable_paths) -notcontains 'tasks')
    ) -Detail $rT23PreChild.Output
}
finally {
    # Unlink any test junctions before deleting temp base so targets are never touched.
    foreach ($j in $createdJunctions) {
        if (Test-Path -LiteralPath $j) {
            try { [IO.Directory]::Delete($j) } catch { }
        }
    }
    if (Test-Path -LiteralPath $tmpBase) {
        Remove-Item -LiteralPath $tmpBase -Recurse -Force
    }
}

Write-Host ("=== hc-score scripts summary: {0} PASS, {1} SKIP, {2} FAIL ===" -f $passCount, $skipCount, $failCount)
if ($failCount -gt 0) {
    exit 1
}
exit 0
