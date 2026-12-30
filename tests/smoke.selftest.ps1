# Negative self-tests for tests/smoke.ps1 (Windows PowerShell 5.1+).
# Copies repo files into an isolated %TEMP% directory and asserts each check fails on real violations.

[CmdletBinding()]
param(
    [switch]$StaticOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$utf8NoBom = [Text.UTF8Encoding]::new($false)
$passCount = 0
$failCount = 0
$zhSmokeLabel = ([string][char]0x5192 + [char]0x70DF + [char]0x811A + [char]0x672C)
$zhEnumSep = [string][char]0x3001

function Invoke-SmokeCopy {
    param(
        [Parameter(Mandatory = $true)][string]$SmokePath,
        [string[]]$ExtraArgs = @(),
        [switch]$DefaultMode,
        [string]$PathOverride
    )
    $prev = $ErrorActionPreference
    $prevPath = $env:PATH
    $ErrorActionPreference = 'Continue'
    $code = -1
    try {
        $psArgs = @('-NoProfile', '-File', $SmokePath)
        if ($StaticOnly -and -not $DefaultMode -and ($ExtraArgs -notcontains '-StaticOnly')) {
            $psArgs += '-StaticOnly'
        }
        $psArgs += $ExtraArgs
        if ($PathOverride) {
            $env:PATH = $PathOverride
        }
        $output = & powershell @psArgs 2>&1 | Out-String
        $code = $LASTEXITCODE
    }
    finally {
        $env:PATH = $prevPath
        $ErrorActionPreference = $prev
    }
    return [pscustomobject]@{
        Code   = $code
        Output = $output
    }
}

function Set-PaddedFileSize {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][int]$Size,
        [switch]$MinSize
    )
    $orig = [IO.File]::ReadAllBytes($Path)
    if ($orig.Length -ge $Size) {
        if ($MinSize) {
            return
        }
        throw ('Fixture mismatch: target size {0} must exceed current {1} bytes for {2}' -f $Size, $orig.Length, $Path)
    }
    $bytes = New-Object byte[] $Size
    [Array]::Copy($orig, 0, $bytes, 0, $orig.Length)
    for ($i = $orig.Length; $i -lt $Size; $i++) {
        $bytes[$i] = if ($i -eq $orig.Length) { [byte]10 } else { [byte]120 }
    }
    [IO.File]::WriteAllBytes($Path, $bytes)
}

function Assert-Case {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][int]$ExpectedCode,
        [Parameter(Mandatory = $true)][string]$ExpectedPattern,
        [Parameter(Mandatory = $true)]$Result,
        [string]$ForbiddenPattern
    )
    $forbiddenHit = $ForbiddenPattern -and ($Result.Output -match $ForbiddenPattern)
    if ($Result.Code -eq $ExpectedCode -and $Result.Output -match $ExpectedPattern -and -not $forbiddenHit) {
        $script:passCount++
        Write-Host ("[PASS] {0}" -f $Name)
    }
    else {
        $script:failCount++
        Write-Host ("[FAIL] {0}: expected exit={1} and pattern /{2}/, got exit={3}" -f $Name, $ExpectedCode, $ExpectedPattern, $Result.Code)
        if ($forbiddenHit) {
            Write-Host ("       unexpected forbidden pattern /{0}/ matched" -f $ForbiddenPattern)
        }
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
    Assert-Case -Name 'baseline clean copy' -ExpectedCode 0 -ExpectedPattern '\b0 FAIL\b' -Result $res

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
    $zhSmokeLink = '[' + $zhSmokeLabel + '](tests/smoke.ps1)'
    $mutatedZhLink = $readmeZhText.Replace($zhSmokeLink, $zhSmokeLabel)
    if ($mutatedZhLink -ceq $readmeZhText) {
        throw 'Test fixture mismatch: expected smoke script link in README.zh.md'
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
    $maestroRow = '`hc-maestro`' + $zhEnumSep + '`hc-baton`' + $zhEnumSep + '`hc-score`' + $zhEnumSep + '`hc-voices`'
    $truncatedRow = '`hc-maestro`' + $zhEnumSep + '`hc-baton`' + $zhEnumSep + '`hc-score`'
    $mutatedZhMatrix = $readmeZhText.Replace($maestroRow, $truncatedRow)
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

    # 5b. Unexpected frontmatter key rejected (compatibility)
    $fmSkill = Join-Path $tmpRepo 'skills\hc-score\SKILL.md'
    if (-not (Test-Path -LiteralPath $fmSkill -PathType Leaf)) {
        throw 'Test fixture mismatch: expected skills/hc-score/SKILL.md'
    }
    $origSkillBytes = [IO.File]::ReadAllBytes($fmSkill)
    $fmText = [Text.Encoding]::UTF8.GetString($origSkillBytes)
    $closingFence = [regex]::Match($fmText, '(?m)^---[ \t]*\r?$', [Text.RegularExpressions.RegexOptions]::None)
    if (-not $closingFence.Success) {
        throw 'Test fixture mismatch: expected opening frontmatter fence in hc-score/SKILL.md'
    }
    $secondFence = [regex]::Match($fmText.Substring($closingFence.Index + $closingFence.Length), '(?m)^---[ \t]*\r?$')
    if (-not $secondFence.Success) {
        throw 'Test fixture mismatch: expected closing frontmatter fence in hc-score/SKILL.md'
    }
    $insertAt = $closingFence.Index + $closingFence.Length + $secondFence.Index

    $unexpectedKeyText = $fmText.Insert($insertAt, "compatibility: Requires herdr-core (hc).`n")
    [IO.File]::WriteAllText($fmSkill, $unexpectedKeyText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'unexpected frontmatter key rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md frontmatter keys:.*unexpected key.*compatibility' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5c. Duplicate frontmatter key rejected
    $dupKeyText = $fmText.Insert($insertAt, "name: hc-score`n")
    [IO.File]::WriteAllText($fmSkill, $dupKeyText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'duplicate frontmatter key rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md frontmatter keys:.*duplicate key.*name' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5d. Unquoted colon-space YAML hazard in frontmatter rejected
    $badYamlText = [regex]::Replace($fmText, '(?m)^description:[^\r\n]*', 'description: Requires herdr-core (hc). Optional: hc-baton.')
    if ($badYamlText -ceq $fmText) {
        throw 'Test fixture mismatch: expected description field in hc-score/SKILL.md'
    }
    [IO.File]::WriteAllText($fmSkill, $badYamlText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'unquoted colon-space YAML hazard rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md frontmatter keys:.*invalid YAML' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5e. Allowed optional metadata block passes
    $metadataText = $fmText.Insert($insertAt, "metadata:`n  short-description: Keep resumable context`n")
    [IO.File]::WriteAllText($fmSkill, $metadataText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'allowed optional metadata block passes' -ExpectedCode 0 -ExpectedPattern '\[PASS\] hc-score:SKILL\.md frontmatter keys:.*metadata' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5f. Unclosed YAML flow collection rejected
    $unclosedFlowText = $fmText.Insert($insertAt, "metadata: [broken`n")
    [IO.File]::WriteAllText($fmSkill, $unclosedFlowText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'unclosed YAML flow collection rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md frontmatter keys:.*unclosed YAML' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5g. Uppercase frontmatter key rejected (case-sensitive whitelist)
    $upperKeyText = $fmText.Insert($insertAt, "Name: hc-score`n")
    [IO.File]::WriteAllText($fmSkill, $upperKeyText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'uppercase frontmatter key rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md frontmatter keys:.*unexpected key.*Name' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5h. Unexpected indented line under scalar key rejected
    $badIndentText = $fmText.Insert($insertAt, "license: MIT`n  extra: bad`n")
    [IO.File]::WriteAllText($fmSkill, $badIndentText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'unexpected indented line rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md frontmatter keys:.*unexpected indented YAML line' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5i. Nested unclosed flow collection rejected
    $nestedFlowText = $fmText.Insert($insertAt, "metadata: [a, [b]`n")
    [IO.File]::WriteAllText($fmSkill, $nestedFlowText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'nested unclosed flow collection rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md frontmatter keys:.*unclosed YAML' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5j. Invalid indented metadata line rejected
    $badMetaLineText = $fmText.Insert($insertAt, "metadata:`n  plain-text-without-colon`n")
    [IO.File]::WriteAllText($fmSkill, $badMetaLineText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'invalid indented metadata line rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md frontmatter keys:.*invalid indented metadata YAML line' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($fmSkill, $origSkillBytes)
    }

    # 5k. hc-audition policy boundary rejects personal roster filename
    $auditionSkill = Join-Path $tmpRepo 'skills\hc-audition\SKILL.md'
    if (-not (Test-Path -LiteralPath $auditionSkill -PathType Leaf)) {
        throw 'Test fixture mismatch: expected skills/hc-audition/SKILL.md'
    }
    $origAuditionBytes = [IO.File]::ReadAllBytes($auditionSkill)
    $auditionText = [Text.Encoding]::UTF8.GetString($origAuditionBytes) + "`nSee voices.local.md for policies.`n"
    [IO.File]::WriteAllText($auditionSkill, $auditionText, $utf8NoBom)
    try {
        $res = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'hc-audition policy boundary rejects roster filename' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-audition policy boundary:.*direct roster reference' -Result $res
    }
    finally {
        [IO.File]::WriteAllBytes($auditionSkill, $origAuditionBytes)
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

    $resSubAlias = Invoke-SmokeCopy -SmokePath $tmpSmoke -ExtraArgs @('-CheckInstalled', '-InstalledSkillsDir', $tmpPartial, '-S', 'hc-score')
    Assert-Case -Name 'subset install alias (-S) binds to -Skills' -ExpectedCode 0 -ExpectedPattern '\[PASS\] installed skills:.*1 skill\(s\)' -Result $resSubAlias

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

    # 10. -StaticOnly + -LiveHcTest conflict rejected immediately
    $resConflict = Invoke-SmokeCopy -SmokePath $tmpSmoke -DefaultMode -ExtraArgs @('-StaticOnly', '-LiveHcTest')
    Assert-Case -Name 'StaticOnly and LiveHcTest conflict rejected' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] option conflict:.*-StaticOnly.*-LiveHcTest' -ForbiddenPattern '\[PASS\]|\[SKIP\]' -Result $resConflict

    # 11. Stripped PATH: StaticOnly passes without hc; default mode fails on missing hc
    $strippedPath = @(
        (Join-Path $env:SystemRoot 'System32'),
        (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0')
    ) -join ';'
    $resStrippedStatic = Invoke-SmokeCopy -SmokePath $tmpSmoke -ExtraArgs @('-StaticOnly') -PathOverride $strippedPath
    Assert-Case -Name 'stripped PATH StaticOnly passes' -ExpectedCode 0 -ExpectedPattern '\b0 FAIL\b' -Result $resStrippedStatic
    $resStrippedDefault = Invoke-SmokeCopy -SmokePath $tmpSmoke -DefaultMode -PathOverride $strippedPath
    Assert-Case -Name 'stripped PATH default mode fails on missing hc' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc binary' -Result $resStrippedDefault

    # 12. Single SKILL.md exceeding hard size limit
    $sizeScoreSkill = Join-Path $tmpRepo 'skills\hc-score\SKILL.md'
    $origSizeScore = [IO.File]::ReadAllBytes($sizeScoreSkill)
    Set-PaddedFileSize -Path $sizeScoreSkill -Size 6100
    try {
        $resSize = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name 'single SKILL.md hard size limit fails' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] hc-score:SKILL\.md size:.*> 6000 limit' -Result $resSize
    }
    finally {
        [IO.File]::WriteAllBytes($sizeScoreSkill, $origSizeScore)
    }

    # 13. 4-skill entry stack exceeding hard size limit while each SKILL.md stays under 6000 B
    # Pad all four chorus stack members to >= 5500 B so the stack is >= 22000 B (> 20500)
    # regardless of future entry-file shrinkage while every member remains <= 6000 B.
    $stackChorusSkill = Join-Path $tmpRepo 'skills\hc-chorus\SKILL.md'
    $stackBatonSkill = Join-Path $tmpRepo 'skills\hc-baton\SKILL.md'
    $stackVoicesSkill = Join-Path $tmpRepo 'skills\hc-voices\SKILL.md'
    $origStackChorus = [IO.File]::ReadAllBytes($stackChorusSkill)
    $origStackScore = [IO.File]::ReadAllBytes($sizeScoreSkill)
    $origStackBaton = [IO.File]::ReadAllBytes($stackBatonSkill)
    $origStackVoices = [IO.File]::ReadAllBytes($stackVoicesSkill)
    try {
        Set-PaddedFileSize -Path $stackChorusSkill -Size 5500 -MinSize
        Set-PaddedFileSize -Path $sizeScoreSkill -Size 5500 -MinSize
        Set-PaddedFileSize -Path $stackBatonSkill -Size 5500 -MinSize
        Set-PaddedFileSize -Path $stackVoicesSkill -Size 5500 -MinSize
        $resStack = Invoke-SmokeCopy -SmokePath $tmpSmoke
        Assert-Case -Name '4-skill entry stack hard size limit fails' -ExpectedCode 1 -ExpectedPattern '\[FAIL\] chorus entry stack size:.*> 20500 limit' -ForbiddenPattern '\[FAIL\] [a-z-]+:SKILL\.md size:' -Result $resStack
    }
    finally {
        [IO.File]::WriteAllBytes($stackChorusSkill, $origStackChorus)
        [IO.File]::WriteAllBytes($sizeScoreSkill, $origStackScore)
        [IO.File]::WriteAllBytes($stackBatonSkill, $origStackBaton)
        [IO.File]::WriteAllBytes($stackVoicesSkill, $origStackVoices)
    }
}
finally {
    if (Test-Path -LiteralPath $tmpBase) {
        Get-ChildItem -LiteralPath $tmpBase -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.Attributes -band ([IO.FileAttributes]::Hidden -bor [IO.FileAttributes]::ReadOnly)) {
                $_.Attributes = $_.Attributes -band (-bnot ([IO.FileAttributes]::Hidden -bor [IO.FileAttributes]::ReadOnly))
            }
        }
        for ($attempt = 1; $attempt -le 3; $attempt++) {
            try {
                Remove-Item -LiteralPath $tmpBase -Recurse -Force -ErrorAction Stop
                break
            }
            catch {
                if ($attempt -eq 3 -or -not (Test-Path -LiteralPath $tmpBase)) {
                    break
                }
                Start-Sleep -Milliseconds 150
            }
        }
    }
}

Write-Host ("=== Self-test summary: {0} PASS, {1} FAIL ===" -f $passCount, $failCount)
if ($failCount -gt 0) {
    exit 1
}
exit 0
