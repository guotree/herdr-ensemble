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
