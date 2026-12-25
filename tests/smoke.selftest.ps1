# Negative self-tests for tests/smoke.ps1 (Windows PowerShell 5.1+).
# Copies repo files into an isolated %TEMP% directory and asserts each check fails on real violations.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$utf8NoBom = [Text.UTF8Encoding]::new($false)
$passCount = 0
$failCount = 0

function Invoke-SmokeCopy {
    param(
        [Parameter(Mandatory = $true)][string]$SmokePath,
        [string[]]$ExtraArgs = @()
    )
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $args = @('-NoProfile', '-File', $SmokePath) + $ExtraArgs
        $output = & powershell @args 2>&1 | Out-String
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

function Assert-Case {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][int]$ExpectedCode,
        [Parameter(Mandatory = $true)][string]$ExpectedPattern,
        [Parameter(Mandatory = $true)]$Result
    )
    if ($Result.Code -eq $ExpectedCode -and $Result.Output -match $ExpectedPattern) {
        $script:passCount++
        Write-Host ("[PASS] {0}" -f $Name)
    }
    else {
        $script:failCount++
        Write-Host ("[FAIL] {0}: expected exit={1} and pattern /{2}/, got exit={3}" -f $Name, $ExpectedCode, $ExpectedPattern, $Result.Code)
        $relevant = @($Result.Output -split "`r?`n" | Where-Object { $_ -match '^\[FAIL\]|^=== Summary:' })
        if ($relevant.Count -gt 0) {
            Write-Host ("       {0}" -f ($relevant -join ' | '))
        }
        else {
            Write-Host ("       {0}" -f $Result.Output.Trim())
        }
    }
}

$tmpBase = Join-Path ([IO.Path]::GetTempPath()) ('hc-smoke-selftest-' + [guid]::NewGuid().ToString('N').Substring(0, 12))
$tmpRepo = Join-Path $tmpBase 'repo'
$tmpInstalled = Join-Path $tmpBase 'installed'
$tmpSmoke = Join-Path $tmpRepo 'tests\smoke.ps1'

try {
    New-Item -ItemType Directory -Path (Join-Path $tmpRepo 'tests') -Force | Out-Null
    foreach ($file in @('README.md', 'README.zh.md', '.gitattributes', '.gitignore')) {
        $src = Join-Path $repoRoot $file
        if (Test-Path -LiteralPath $src -PathType Leaf) {
            Copy-Item -LiteralPath $src -Destination (Join-Path $tmpRepo $file)
        }
    }
    foreach ($dir in @('assets', 'docs', 'skills')) {
        Copy-Item -LiteralPath (Join-Path $repoRoot $dir) -Destination (Join-Path $tmpRepo $dir) -Recurse
    }
    Copy-Item -Path (Join-Path $repoRoot 'tests\*.ps1') -Destination (Join-Path $tmpRepo 'tests')

    $roadmapPath = Join-Path $tmpRepo 'docs\roadmap.md'
    $readmeEnPath = Join-Path $tmpRepo 'README.md'
    $readmeZhPath = Join-Path $tmpRepo 'README.zh.md'

    $origRoadmap = [IO.File]::ReadAllBytes($roadmapPath)
    $origReadmeEn = [IO.File]::ReadAllBytes($readmeEnPath)
    $origReadmeZh = [IO.File]::ReadAllBytes($readmeZhPath)

    # 1. Baseline clean copy
    $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
    Assert-Case -Name 'baseline clean copy' -ExpectedCode 0 -ExpectedPattern '0 FAIL' -Result $res

    # 2. CRLF detection
    $roadmapText = [Text.Encoding]::UTF8.GetString($origRoadmap) + "`r`n"
    [IO.File]::WriteAllText($roadmapPath, $roadmapText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'CRLF detection' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] line endings:.*docs/roadmap\.md' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($roadmapPath, $origRoadmap)
    }

    # 3. Broken same-file anchor
    $readmeEnText = [Text.Encoding]::UTF8.GetString($origReadmeEn) + "`n[broken](#does-not-exist)`n"
    [IO.File]::WriteAllText($readmeEnPath, $readmeEnText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'broken same-file anchor' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] repository:relative links:.*README\.md -> #does-not-exist' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($readmeEnPath, $origReadmeEn)
    }

    # 4. Bilingual link mismatch
    $readmeZhText = [Text.Encoding]::UTF8.GetString($origReadmeZh)
    $mutatedZhLink = $readmeZhText.Replace('[冒烟脚本](tests/smoke.ps1)', '冒烟脚本')
    if ($mutatedZhLink -ceq $readmeZhText) {
        throw 'Test fixture mismatch: expected [冒烟脚本](tests/smoke.ps1) in README.zh.md'
    }
    [IO.File]::WriteAllText($readmeZhPath, $mutatedZhLink, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'bilingual link mismatch' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] bilingual parity:README:' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($readmeZhPath, $origReadmeZh)
    }

    # 5. Bilingual install matrix mismatch
    $mutatedZhMatrix = $readmeZhText.Replace('`hc-maestro`、`hc-baton`、`hc-score`、`hc-voices`', '`hc-maestro`、`hc-baton`、`hc-score`')
    if ($mutatedZhMatrix -ceq $readmeZhText) {
        throw 'Test fixture mismatch: expected maestro install row in README.zh.md'
    }
    [IO.File]::WriteAllText($readmeZhPath, $mutatedZhMatrix, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'bilingual install matrix mismatch' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] bilingual parity:install matrix:' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($readmeZhPath, $origReadmeZh)
    }

    # 5b. Missing compatibility frontmatter field
    $compatSkill = Join-Path $tmpRepo 'skills\hc-score\SKILL.md'
    if (-not (Test-Path -LiteralPath $compatSkill -PathType Leaf)) {
        throw 'Test fixture mismatch: expected skills/hc-score/SKILL.md'
    }
    $origCompatSkill = [IO.File]::ReadAllBytes($compatSkill)
    $compatText = [Text.Encoding]::UTF8.GetString($origCompatSkill)
    if ($compatText -notmatch '(?m)^compatibility:[^\r\n]*') {
        throw 'Test fixture mismatch: expected compatibility field in hc-score/SKILL.md'
    }

    $missingCompat = [regex]::Replace($compatText, '(?m)^compatibility:[^\r\n]*\r?\n', '')
    if ($missingCompat -ceq $compatText) {
        throw 'Test fixture mismatch: could not remove compatibility field'
    }
    [IO.File]::WriteAllText($compatSkill, $missingCompat, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'missing compatibility field' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md compatibility:.*missing' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($compatSkill, $origCompatSkill)
    }

    # 5c. Empty compatibility field
    $emptyCompat = [regex]::Replace($compatText, '(?m)^compatibility:[^\r\n]*', 'compatibility:')
    [IO.File]::WriteAllText($compatSkill, $emptyCompat, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'empty compatibility field' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md compatibility:.*empty' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($compatSkill, $origCompatSkill)
    }

    # 5d. Empty quoted string compatibility scalar
    $emptyQuotedCompat = [regex]::Replace($compatText, '(?m)^compatibility:[^\r\n]*', 'compatibility: ""')
    [IO.File]::WriteAllText($compatSkill, $emptyQuotedCompat, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'empty quoted compatibility scalar' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md compatibility:.*empty' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($compatSkill, $origCompatSkill)
    }

    # 5e. Null compatibility YAML scalar
    $nullCompat = [regex]::Replace($compatText, '(?m)^compatibility:[^\r\n]*', 'compatibility: null')
    [IO.File]::WriteAllText($compatSkill, $nullCompat, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'null compatibility scalar' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md compatibility:.*empty' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($compatSkill, $origCompatSkill)
    }

    # 5f. Unquoted colon-space in compatibility value
    $badYamlCompat = [regex]::Replace($compatText, '(?m)^compatibility:[^\r\n]*', 'compatibility: Requires herdr-core (hc). Optional: hc-score.')
    [IO.File]::WriteAllText($compatSkill, $badYamlCompat, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'unquoted colon-space compatibility value' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md compatibility:.*invalid YAML' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($compatSkill, $origCompatSkill)
    }

    # 5g. Over-long compatibility value (> 500 characters)
    $overCompat = [regex]::Replace($compatText, '(?m)^compatibility:[^\r\n]*', ('compatibility: ' + ('x' * 501)))
    [IO.File]::WriteAllText($compatSkill, $overCompat, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'over-long compatibility value' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md compatibility:.*501 characters' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($compatSkill, $origCompatSkill)
    }

    # 5h. Exactly 500 characters passes (counts value, not key prefix)
    $maxCompat = [regex]::Replace($compatText, '(?m)^compatibility:[^\r\n]*', ('compatibility: ' + ('x' * 500)))
    [IO.File]::WriteAllText($compatSkill, $maxCompat, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'compatibility value at 500 characters' -ExpectedCode 0 -ExpectedPattern '\[PASS\] hc-score:SKILL\.md compatibility:.*500 character' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($compatSkill, $origCompatSkill)
    }

    # 6. Installed skill drift (-CheckInstalled)
    Copy-Item -LiteralPath (Join-Path $tmpRepo 'skills') -Destination $tmpInstalled -Recurse
    $resMatch = Invoke-SmokeCopy -SmokePath $tmpSmoke -ExtraArgs @('-CheckInstalled', '-InstalledSkillsDir', $tmpInstalled)
    Assert-Case -Name 'installed skills match (-CheckInstalled)' -ExpectedCode 0 -ExpectedPattern '\[PASS\] installed skills:' -Result $resMatch

    $installedTarget = Join-Path $tmpInstalled 'hc-score\SKILL.md'
    $installedBytes = [IO.File]::ReadAllText($installedTarget, [Text.Encoding]::UTF8) + ' '
    [IO.File]::WriteAllText($installedTarget, $installedBytes, $utf8NoBom)
    $resDrift = Invoke-SmokeCopy -SmokePath $tmpSmoke -ExtraArgs @('-CheckInstalled', '-InstalledSkillsDir', $tmpInstalled)
    Assert-Case -Name 'installed skill drift (-CheckInstalled)' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] installed skills:.*hc-score/SKILL\.md' -Result $resDrift

    # 7. Hidden extra file in installed skill copy (-CheckInstalled)
    [IO.File]::WriteAllText($installedTarget, [IO.File]::ReadAllText((Join-Path $tmpRepo 'skills\hc-score\SKILL.md'), [Text.Encoding]::UTF8), $utf8NoBom)
    $hiddenExtra = Join-Path $tmpInstalled 'hc-score\.hidden.txt'
    [IO.File]::WriteAllText($hiddenExtra, 'drift', $utf8NoBom)
    [IO.File]::SetAttributes($hiddenExtra, [IO.FileAttributes]::Hidden)
    $resHidden = Invoke-SmokeCopy -SmokePath $tmpSmoke -ExtraArgs @('-CheckInstalled', '-InstalledSkillsDir', $tmpInstalled)
    Assert-Case -Name 'hidden extra file drift (-CheckInstalled)' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] installed skills:.*\.hidden\.txt' -Result $resHidden

    # 7b. Subset install verification (-CheckInstalled -Skills)
    $tmpPartial = Join-Path $tmpBase 'installed-partial'
    New-Item -ItemType Directory -Path $tmpPartial -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $tmpRepo 'skills\hc-baton') -Destination $tmpPartial -Recurse
    Copy-Item -LiteralPath (Join-Path $tmpRepo 'skills\hc-score') -Destination $tmpPartial -Recurse
    $resSubOk = Invoke-SmokeCopy -SmokePath $tmpSmoke -ExtraArgs @('-CheckInstalled', '-InstalledSkillsDir', $tmpPartial, '-Skills', 'hc-baton,hc-score')
    Assert-Case -Name 'subset install match (-CheckInstalled -Skills)' -ExpectedCode 0 -ExpectedPattern '\[PASS\] installed skills:.*2 skill\(s\)' -Result $resSubOk

    $partialBaton = Join-Path $tmpPartial 'hc-baton\SKILL.md'
    [IO.File]::WriteAllText($partialBaton, ([IO.File]::ReadAllText($partialBaton, [Text.Encoding]::UTF8) + ' '), $utf8NoBom)
    $resSubDrift = Invoke-SmokeCopy -SmokePath $tmpSmoke -ExtraArgs @('-CheckInstalled', '-InstalledSkillsDir', $tmpPartial, '-Skills', 'hc-baton,hc-score')
    Assert-Case -Name 'subset install drift (-CheckInstalled -Skills)' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] installed skills:.*hc-baton/SKILL\.md' -Result $resSubDrift

    $resSubUnknown = Invoke-SmokeCopy -SmokePath $tmpSmoke -ExtraArgs @('-CheckInstalled', '-InstalledSkillsDir', $tmpPartial, '-Skills', 'hc-unknown')
    Assert-Case -Name 'subset unknown skill (-CheckInstalled -Skills)' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] installed skills selector:.*hc-unknown' -Result $resSubUnknown

    # 8. Single-heading doc partial prefix anchor must FAIL (HashSet unrolling guard)
    $oneHeadDoc = Join-Path $tmpRepo 'docs\single-heading.md'
    [IO.File]::WriteAllText($oneHeadDoc, "# Foo`n`n[prefix](#fo)`n", $utf8NoBom)
    try {
        $resOne = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'single-heading partial anchor fails' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] repository:relative links:.*single-heading\.md -> #fo' -Result $resOne
    }
    finally {
        [IO.File]::Delete($oneHeadDoc)
    }

    # 9. Zero-heading doc anchor must FAIL cleanly without null-method crash
    $zeroHeadDoc = Join-Path $tmpRepo 'docs\zero-heading.md'
    [IO.File]::WriteAllText($zeroHeadDoc, "Plain text only.`n`n[broken](#missing)`n", $utf8NoBom)
    try {
        $resZero = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'zero-heading anchor fails cleanly' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] repository:relative links:.*zero-heading\.md -> #missing' -Result $resZero
    }
    finally {
        [IO.File]::Delete($zeroHeadDoc)
    }
}
finally {
    if (Test-Path -LiteralPath $tmpBase) {
        Remove-Item -LiteralPath $tmpBase -Recurse -Force
    }
}

Write-Host ("=== Self-test summary: {0} PASS, {1} FAIL ===" -f $passCount, $failCount)
if ($failCount -gt 0) {
    exit 1
}
exit 0
