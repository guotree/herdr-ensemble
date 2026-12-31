[CmdletBinding()]
param(
    [switch]$StaticOnly,
    [switch]$LiveHcTest,
    [switch]$CheckIndex,
    [switch]$CheckInstalled,
    [string[]]$InstalledSkillsDir = @((Join-Path $env:USERPROFILE '.agents\skills')),
    [Alias('S')]
    [string[]]$Skills = @()
)

# Maintainer regression check for herdr-ensemble (Windows PowerShell 5.1+).
# NOT meant to be called by agents during normal orchestration tasks.
# Safe and read-only unless -LiveHcTest is explicitly passed.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:PassCount = 0
$script:WarnCount = 0
$script:FailCount = 0

function Write-CheckResult {
    param(
        [Parameter(Mandatory = $true)][ValidateSet('PASS', 'WARN', 'FAIL')][string]$Status,
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][string]$Detail
    )
    switch ($Status) {
        'PASS' { $script:PassCount++ }
        'WARN' { $script:WarnCount++ }
        'FAIL' { $script:FailCount++ }
    }
    Write-Host ("[{0}] {1}: {2}" -f $Status, $Label, $Detail)
}

function Invoke-Capture {
    param(
        [Parameter(Mandatory = $true)][string]$Command,
        [string[]]$Arguments = @()
    )
    try {
        # Windows PowerShell wraps native stderr in ErrorRecord objects even
        # when a CLI intentionally prints its help there.
        $ErrorActionPreference = 'Continue'
        $output = & $Command @Arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
        return [pscustomobject]@{
            Ok     = ($code -eq 0)
            Code   = $code
            Output = $output
        }
    }
    catch {
        return [pscustomobject]@{
            Ok     = $false
            Code   = -1
            Output = $_.Exception.Message
        }
    }
}

function Test-FlagsInHelp {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][string]$Command,
        [Parameter(Mandatory = $true)][string[]]$HelpArgs,
        [Parameter(Mandatory = $true)][string[]]$RequiredFlags,
        [switch]$OptionalCli
    )
    $res = Invoke-Capture -Command $Command -Arguments $HelpArgs
    $level = if ($OptionalCli) { 'WARN' } else { 'FAIL' }
    if (-not $res.Ok) {
        Write-CheckResult -Status $level -Label $Label -Detail ("command failed (exit {0})" -f $res.Code)
        return
    }
    $missing = @()
    foreach ($flag in $RequiredFlags) {
        $escaped = [regex]::Escape($flag)
        # Match a declared option or command, including "-m, --model".
        $declaration = '(?m)^[ \t]*(?:-{1,2}[\w-]+,[ \t]*)*' + $escaped + '(?=[\s,=]|$)'
        if ($res.Output -cnotmatch $declaration) {
            $missing += $flag
        }
    }
    if (@($missing).Count -eq 0) {
        Write-CheckResult -Status 'PASS' -Label $Label -Detail ("all flags present: {0}" -f ($RequiredFlags -join ', '))
    }
    else {
        Write-CheckResult -Status $level -Label $Label -Detail ("missing flags: {0}" -f ($missing -join ', '))
    }
}

function Test-HcSendHelp {
    param([Parameter(Mandatory = $true)]$HelpResult)

    $label = 'hc send --if done'
    if (-not $HelpResult.Ok) {
        Write-CheckResult -Status 'FAIL' -Label 'hc send flags' -Detail ("help failed (exit {0})" -f $HelpResult.Code)
        Write-CheckResult -Status 'WARN' -Label $label -Detail 'could not verify supported states'
        return
    }

    # Capture the option and wrapped lines up to the next flag. Only the
    # enumerated choices count, even if the description mentions "done".
    $option = '(?ms)^[ \t]*(?:-\w,[ \t]*)?--if(?=\s|=|$).*?(?=^[ \t]*-{1,2}[a-zA-Z]|\z)'
    if ($HelpResult.Output -cnotmatch $option) {
        Write-CheckResult -Status 'FAIL' -Label 'hc send flags' -Detail 'missing --if option'
        return
    }
    $ifHelp = $Matches[0]
    Write-CheckResult -Status 'PASS' -Label 'hc send flags' -Detail 'found --if option'
    if ($ifHelp -notmatch '\[\s*possible\s+values:\s*([^\]]+)\]') {
        Write-CheckResult -Status 'FAIL' -Label 'hc send --if idle' -Detail 'could not verify --if choices'
        return
    }

    $states = $Matches[1].Trim() -split '\s*,\s*'
    if ($states -cnotcontains 'idle') {
        Write-CheckResult -Status 'FAIL' -Label 'hc send --if idle' -Detail 'required idle choice missing'
        return
    }
    if ($states -ccontains 'done') {
        Write-CheckResult -Status 'WARN' -Label $label -Detail 'help lists done (herdr-core#154). Recheck the hc-baton workaround.'
    }
    elseif ($states.Count -eq 2 -and $states -ccontains 'working') {
        Write-CheckResult -Status 'PASS' -Label $label -Detail 'help lists idle and working only'
    }
    else {
        Write-CheckResult -Status 'WARN' -Label $label -Detail ("unexpected --if choices: {0}" -f ($states -join ', '))
    }
}

function Find-OnPath {
    param([Parameter(Mandatory = $true)][string]$Name)
    $res = Invoke-Capture -Command 'where.exe' -Arguments @($Name)
    if (-not $res.Ok) {
        return @()
    }
    $lines = @($res.Output -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
    return $lines
}

Write-Host '=== herdr-ensemble smoke check ==='

if ($StaticOnly -and $LiveHcTest) {
    Write-CheckResult -Status 'FAIL' -Label 'option conflict' -Detail '-StaticOnly cannot be combined with -LiveHcTest'
    Write-Host ("=== Summary: {0} PASS, {1} WARN, {2} FAIL ===" -f $script:PassCount, $script:WarnCount, $script:FailCount)
    exit 1
}

if ($StaticOnly) {
    Write-Host '[SKIP] hc binary/version/flags probes (-StaticOnly)'
    Write-Host '[SKIP] child CLI PATH, opencode.cmd shim and optional CLI flag probes (-StaticOnly)'
}
else {
# 1. Core hc version & flags
$hcPaths = @(Find-OnPath -Name 'hc')
if ($hcPaths.Count -eq 0) {
    Write-CheckResult -Status 'FAIL' -Label 'hc binary' -Detail 'not found via where.exe'
}
else {
    $hcVer = Invoke-Capture -Command 'hc' -Arguments @('--version')
    if ($hcVer.Ok -and $hcVer.Output.Trim()) {
        Write-CheckResult -Status 'PASS' -Label 'hc version' -Detail (($hcVer.Output.Trim() -split "`r?`n")[0])
    }
    else {
        Write-CheckResult -Status 'FAIL' -Label 'hc version' -Detail ("missing version or command failed (exit {0})" -f $hcVer.Code)
    }

    Test-FlagsInHelp -Label 'hc run flags'       -Command 'hc' -HelpArgs @('run', '--help')       -RequiredFlags @('--on', '--bg', '--json', '--cwd', '--name', '--rm', '--no-notify', '--outlive-parent')
    Test-FlagsInHelp -Label 'hc exec flags'      -Command 'hc' -HelpArgs @('exec', '--help')      -RequiredFlags @('--on', '--env', '--cwd', '--json', '--timeout')
    Test-FlagsInHelp -Label 'hc templates flags' -Command 'hc' -HelpArgs @('templates', '--help') -RequiredFlags @('--json')
    $sendHelp = Invoke-Capture -Command 'hc' -Arguments @('send', '--help')
    Test-HcSendHelp -HelpResult $sendHelp
    Test-FlagsInHelp -Label 'hc wait flags'      -Command 'hc' -HelpArgs @('wait', '--help')      -RequiredFlags @('--children', '--json', '--timeout', '--output')
}

# 2. Child CLI PATH lookup & opencode.cmd shim parsing
$clis = @('pi', 'opencode', 'codex', 'agy')
foreach ($cli in $clis) {
    $found = @(Find-OnPath -Name $cli)
    if ($found.Count -gt 0) {
        Write-CheckResult -Status 'PASS' -Label ("PATH:{0}" -f $cli) -Detail $found[0]
    }
    else {
        Write-CheckResult -Status 'WARN' -Label ("PATH:{0}" -f $cli) -Detail 'not found on PATH'
    }
}

$resolvedOpencodeExe = $null
$opencodeHits = @(Find-OnPath -Name 'opencode')
$opencodeCmd = $opencodeHits | Where-Object { $_ -match '\.cmd$' } | Select-Object -First 1
if ($opencodeCmd) {
    $cmdText = $null
    $readErr = $null
    try {
        $cmdText = Get-Content -LiteralPath $opencodeCmd -Raw -ErrorAction Stop
    }
    catch {
        $readErr = $_.Exception.Message
    }
    if ($null -ne $readErr) {
        Write-CheckResult -Status 'WARN' -Label 'opencode.cmd shim' -Detail ("cannot read {0}: {1}" -f $opencodeCmd, $readErr)
    }
    elseif ($cmdText -and ($cmdText -match '([^\r\n"]*opencode\.exe)')) {
        $rawExe = $Matches[1].Trim()
        $cmdDir = Split-Path -Parent $opencodeCmd
        $candidateExe = $rawExe -replace '%(?:~dp0|dp0%)\\?', ($cmdDir.TrimEnd('\') + '\')
        if (Test-Path -LiteralPath $candidateExe) {
            $resolvedOpencodeExe = $candidateExe
            Write-CheckResult -Status 'PASS' -Label 'opencode.cmd shim' -Detail ("resolved exe exists: {0}" -f $resolvedOpencodeExe)
        }
        else {
            Write-CheckResult -Status 'WARN' -Label 'opencode.cmd shim' -Detail ("parsed exe target not found on disk: {0}" -f $candidateExe)
        }
    }
    else {
        Write-CheckResult -Status 'WARN' -Label 'opencode.cmd shim' -Detail ("could not parse opencode.exe target from {0}" -f $opencodeCmd)
    }
}

# 3. Optional CLI flag checks
if (@(Find-OnPath -Name 'agy').Count -gt 0) {
    Test-FlagsInHelp -Label 'agy flags' -Command 'agy' -HelpArgs @('--help') -RequiredFlags @('--no-server', '--settings', '--effort', '-i') -OptionalCli
}
if (@(Find-OnPath -Name 'codex').Count -gt 0) {
    Test-FlagsInHelp -Label 'codex flags'       -Command 'codex' -HelpArgs @('--help')          -RequiredFlags @('--no-daemon', '--sandbox', '--ask-for-approval', '--config', '--profile') -OptionalCli
    Test-FlagsInHelp -Label 'codex debug flags' -Command 'codex' -HelpArgs @('debug', '--help') -RequiredFlags @('models') -OptionalCli
}
if (@(Find-OnPath -Name 'pi').Count -gt 0) {
    Test-FlagsInHelp -Label 'pi flags' -Command 'pi' -HelpArgs @('--help') -RequiredFlags @('--provider', '--model', '--thinking', '--tools', '--no-session', '--no-skills') -OptionalCli
}
if ($resolvedOpencodeExe) {
    Test-FlagsInHelp -Label 'opencode mini flags' -Command $resolvedOpencodeExe -HelpArgs @('mini', '--help') -RequiredFlags @('--standalone', '--model', '--prompt', '--agent') -OptionalCli
}
}

function Get-HeadingSlugs {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][hashtable]$Cache
    )
    if ($Cache.ContainsKey($FilePath)) {
        return ,$Cache[$FilePath]
    }
    $slugs = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $counts = @{}
    $lines = (Get-Content -LiteralPath $FilePath -Raw -Encoding UTF8) -split "`r?`n"
    foreach ($line in $lines) {
        if ($line -match '^#{1,6}\s+(.+?)\s*$') {
            $slug = $Matches[1].Trim().ToLowerInvariant()
            $slug = $slug -replace '`', ''
            $slug = $slug -replace '\[([^\]]+)\]\([^)]+\)', '$1'
            $slug = [regex]::Replace($slug, '[^\p{L}\p{N}\s\-_]', '')
            $slug = $slug -replace ' ', '-'
            if ($counts.ContainsKey($slug)) {
                $n = $counts[$slug]
                $counts[$slug] = $n + 1
                $null = $slugs.Add(("{0}-{1}" -f $slug, $n))
            }
            else {
                $counts[$slug] = 1
                $null = $slugs.Add($slug)
            }
        }
    }
    $Cache[$FilePath] = $slugs
    return ,$slugs
}

function Test-DocumentLinks {
    param([string]$Label, [string]$Root, [IO.FileInfo[]]$DocFiles)

    $brokenLinks = @()
    $checkedLinks = 0
    $checkedAnchors = 0
    $slugCache = @{}
    $rootPrefix = $Root + [IO.Path]::DirectorySeparatorChar
    foreach ($doc in $DocFiles) {
        $docText = Get-Content -LiteralPath $doc.FullName -Raw -Encoding UTF8
        $linkMatches = [regex]::Matches($docText, '\[[^\]]+\]\(([^)#]*)(?:#([^)]+))?\)')
        foreach ($m in $linkMatches) {
            $target = $m.Groups[1].Value.Trim()
            $anchor = if ($m.Groups[2].Success) { $m.Groups[2].Value.Trim().ToLowerInvariant() } else { $null }
            if ($target -eq '' -and -not $anchor) {
                continue
            }
            if ($target -match '^https?://') {
                continue
            }
            if ($target -eq '' -and $anchor) {
                $checkedAnchors++
                $targetSlugs = Get-HeadingSlugs -FilePath $doc.FullName -Cache $slugCache
                if (-not $targetSlugs.Contains($anchor)) {
                    $brokenLinks += ("{0} -> #{1}" -f $doc.Name, $anchor)
                }
                continue
            }
            $checkedLinks++
            $resolvedTarget = [IO.Path]::GetFullPath((Join-Path $doc.DirectoryName $target))
            if (-not $resolvedTarget.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase) -or
                -not (Test-Path -LiteralPath $resolvedTarget -PathType Leaf)) {
                $brokenLinks += ("{0} -> {1}" -f $doc.Name, $target)
            }
            elseif ($anchor) {
                $checkedAnchors++
                $targetSlugs = Get-HeadingSlugs -FilePath $resolvedTarget -Cache $slugCache
                if (-not $targetSlugs.Contains($anchor)) {
                    $brokenLinks += ("{0} -> {1}#{2}" -f $doc.Name, $target, $anchor)
                }
            }
        }
    }
    if (@($brokenLinks).Count -eq 0) {
        Write-CheckResult -Status 'PASS' -Label ("{0}:relative links" -f $Label) -Detail ("{0} link(s) and {1} anchor(s) verified" -f $checkedLinks, $checkedAnchors)
    }
    else {
        Write-CheckResult -Status 'FAIL' -Label ("{0}:relative links" -f $Label) -Detail ("broken: {0}" -f ($brokenLinks -join ', '))
    }
}

function Test-LineEndings {
    param([Parameter(Mandatory = $true)][string]$Root)

    $files = @()
    foreach ($name in @('.gitattributes', '.gitignore', 'AGENTS.md', 'CLAUDE.md', 'LESSONS.md', 'README.md', 'README.zh.md')) {
        $p = Join-Path $Root $name
        if (Test-Path -LiteralPath $p -PathType Leaf) {
            $files += Get-Item -LiteralPath $p
        }
    }
    $docsDir = Join-Path $Root 'docs'
    if (Test-Path -LiteralPath $docsDir -PathType Container) {
        $files += Get-ChildItem -LiteralPath $docsDir -Recurse -File -Force -Filter '*.md'
    }
    $skillsPath = Join-Path $Root 'skills'
    if (Test-Path -LiteralPath $skillsPath -PathType Container) {
        $files += Get-ChildItem -LiteralPath $skillsPath -Recurse -File -Force -Filter '*.md'
    }
    $testsDir = Join-Path $Root 'tests'
    if (Test-Path -LiteralPath $testsDir -PathType Container) {
        $files += Get-ChildItem -LiteralPath $testsDir -Recurse -File -Force -Filter '*.ps1'
    }

    $rootPrefix = $Root.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $crlfFiles = @()
    foreach ($f in $files) {
        $bytes = [IO.File]::ReadAllBytes($f.FullName)
        if ($bytes -contains 13) {
            $rel = $f.FullName.Substring($rootPrefix.Length) -replace '\\', '/'
            $crlfFiles += $rel
        }
    }
    if (@($crlfFiles).Count -eq 0) {
        Write-CheckResult -Status 'PASS' -Label 'line endings' -Detail ("{0} text file(s) use LF only" -f @($files).Count)
    }
    else {
        Write-CheckResult -Status 'FAIL' -Label 'line endings' -Detail ("CRLF detected in: {0}" -f ($crlfFiles -join ', '))
    }
}

function Get-NormalizedDocLinks {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [Parameter(Mandatory = $true)][string]$FilePath
    )

    $doc = Get-Item -LiteralPath $FilePath
    $docText = Get-Content -LiteralPath $doc.FullName -Raw -Encoding UTF8
    $rootPrefix = $Root.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $normalized = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $linkMatches = [regex]::Matches($docText, '\[[^\]]+\]\(([^)#]+)(?:#([^)]+))?\)')
    foreach ($m in $linkMatches) {
        $target = $m.Groups[1].Value.Trim()
        if ($target -match '^https?://') {
            continue
        }
        $anchor = if ($m.Groups[2].Success) { $m.Groups[2].Value.Trim().ToLowerInvariant() } else { '' }
        $resolved = [IO.Path]::GetFullPath((Join-Path $doc.DirectoryName $target))
        if (-not $resolved.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
            $rel = $target -replace '\\', '/'
        }
        else {
            $rel = $resolved.Substring($rootPrefix.Length) -replace '\\', '/'
        }

        if ($rel -ceq 'README.md' -or $rel -ceq 'README.zh.md') {
            $entry = '<README>'
        }
        elseif ($rel -ceq 'docs/architecture.md' -or $rel -ceq 'docs/architecture.zh.md') {
            $entry = '<ARCHITECTURE>'
        }
        elseif ($rel -ceq 'assets/herdr-ensemble-overview-hero-en.svg' -or $rel -ceq 'assets/herdr-ensemble-overview-hero.svg') {
            $entry = '<OVERVIEW_HERO>'
        }
        elseif ($anchor) {
            $entry = "{0}#{1}" -f $rel, $anchor
        }
        else {
            $entry = $rel
        }
        $null = $normalized.Add($entry)
    }
    return @($normalized | Sort-Object)
}

function Get-InstallMatrixRows {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string]$HeadingPattern
    )

    $lines = (Get-Content -LiteralPath $FilePath -Raw -Encoding UTF8) -split "`r?`n"
    $inSection = $false
    $rows = @()
    foreach ($line in $lines) {
        if (-not $inSection) {
            if ($line -match $HeadingPattern) {
                $inSection = $true
            }
            continue
        }
        if ($line -match '^##\s+') {
            break
        }
        if ($line -match '^\|' -and $line -notmatch '^\|\s*---') {
            $skills = @([regex]::Matches($line, '`(hc-[a-z-]+)`') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
            if (@($skills).Count -gt 0) {
                $rows += ($skills -join '+')
            }
        }
    }
    return @($rows)
}

function Test-BilingualParity {
    param([Parameter(Mandatory = $true)][string]$Root)

    $pairs = @(
        @{ Name = 'README';       En = (Join-Path $Root 'README.md');            Zh = (Join-Path $Root 'README.zh.md') },
        @{ Name = 'architecture'; En = (Join-Path $Root 'docs\architecture.md'); Zh = (Join-Path $Root 'docs\architecture.zh.md') }
    )
    foreach ($pair in $pairs) {
        $label = 'bilingual parity:{0}' -f $pair.Name
        if (-not (Test-Path -LiteralPath $pair.En -PathType Leaf) -or -not (Test-Path -LiteralPath $pair.Zh -PathType Leaf)) {
            Write-CheckResult -Status 'FAIL' -Label $label -Detail 'missing EN or ZH document'
            continue
        }
        $enLinks = @(Get-NormalizedDocLinks -Root $Root -FilePath $pair.En)
        $zhLinks = @(Get-NormalizedDocLinks -Root $Root -FilePath $pair.Zh)
        $onlyEn = @($enLinks | Where-Object { $zhLinks -cnotcontains $_ })
        $onlyZh = @($zhLinks | Where-Object { $enLinks -cnotcontains $_ })
        if ($onlyEn.Count -eq 0 -and $onlyZh.Count -eq 0) {
            Write-CheckResult -Status 'PASS' -Label $label -Detail ("{0} normalized link(s) match" -f $enLinks.Count)
        }
        else {
            $parts = @()
            if ($onlyEn.Count -gt 0) { $parts += ("only-en: {0}" -f ($onlyEn -join ', ')) }
            if ($onlyZh.Count -gt 0) { $parts += ("only-zh: {0}" -f ($onlyZh -join ', ')) }
            Write-CheckResult -Status 'FAIL' -Label $label -Detail ($parts -join '; ')
        }
    }

    $readmeEn = Join-Path $Root 'README.md'
    $readmeZh = Join-Path $Root 'README.zh.md'
    $matrixLabel = 'bilingual parity:install matrix'
    if (-not (Test-Path -LiteralPath $readmeEn -PathType Leaf) -or -not (Test-Path -LiteralPath $readmeZh -PathType Leaf)) {
        Write-CheckResult -Status 'FAIL' -Label $matrixLabel -Detail 'missing README.md or README.zh.md'
        return
    }
    $enRows = @(Get-InstallMatrixRows -FilePath $readmeEn -HeadingPattern '^##\s+Install\s*$')
    $zhRows = @(Get-InstallMatrixRows -FilePath $readmeZh -HeadingPattern '^##\s+\u5B89\u88C5\s*$')
    $rowsMatch = ($enRows.Count -gt 0 -and $enRows.Count -eq $zhRows.Count)
    if ($rowsMatch) {
        for ($i = 0; $i -lt $enRows.Count; $i++) {
            if ($enRows[$i] -cne $zhRows[$i]) {
                $rowsMatch = $false
                break
            }
        }
    }
    if ($rowsMatch) {
        Write-CheckResult -Status 'PASS' -Label $matrixLabel -Detail ("{0} install rows match" -f $enRows.Count)
    }
    else {
        Write-CheckResult -Status 'FAIL' -Label $matrixLabel -Detail ("en=[{0}] vs zh=[{1}]" -f ($enRows -join ' | '), ($zhRows -join ' | '))
    }
}

function Get-RelativeFileHashes {
    param([Parameter(Mandatory = $true)][string]$DirPath)

    $map = @{}
    $prefix = $DirPath.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $items = @(Get-ChildItem -LiteralPath $DirPath -Recurse -File -Force | Sort-Object FullName)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        foreach ($item in $items) {
            $rel = $item.FullName.Substring($prefix.Length) -replace '\\', '/'
            $bytes = [IO.File]::ReadAllBytes($item.FullName)
            $hashBytes = $sha.ComputeHash($bytes)
            $map[$rel] = [BitConverter]::ToString($hashBytes).Replace('-', '')
        }
    }
    finally {
        $sha.Dispose()
    }
    return $map
}

function Test-InstalledSkills {
    param(
        [Parameter(Mandatory = $true)][IO.DirectoryInfo[]]$SkillDirs,
        [Parameter(Mandatory = $true)][string[]]$InstallRoots
    )

    foreach ($installRoot in $InstallRoots) {
        $label = 'installed skills:{0}' -f $installRoot
        if (-not (Test-Path -LiteralPath $installRoot -PathType Container)) {
            Write-CheckResult -Status 'FAIL' -Label $label -Detail 'directory not found'
            continue
        }
        $mismatches = @()
        foreach ($sd in $SkillDirs) {
            $dst = Join-Path $installRoot $sd.Name
            if (-not (Test-Path -LiteralPath $dst -PathType Container)) {
                $mismatches += ("{0}: missing directory" -f $sd.Name)
                continue
            }
            $srcMap = Get-RelativeFileHashes -DirPath $sd.FullName
            $dstMap = Get-RelativeFileHashes -DirPath $dst
            foreach ($rel in @($srcMap.Keys | Sort-Object)) {
                if (-not $dstMap.ContainsKey($rel)) {
                    $mismatches += ("{0}/{1}: missing" -f $sd.Name, $rel)
                }
                elseif ($srcMap[$rel] -cne $dstMap[$rel]) {
                    $mismatches += ("{0}/{1}: sha256 mismatch" -f $sd.Name, $rel)
                }
            }
            foreach ($rel in @($dstMap.Keys | Sort-Object)) {
                if (-not $srcMap.ContainsKey($rel)) {
                    $mismatches += ("{0}/{1}: extra" -f $sd.Name, $rel)
                }
            }
        }
        if ($mismatches.Count -eq 0) {
            Write-CheckResult -Status 'PASS' -Label $label -Detail ("{0} skill(s) match repo SHA-256" -f $SkillDirs.Count)
        }
        else {
            Write-CheckResult -Status 'FAIL' -Label $label -Detail ($mismatches -join ', ')
        }
    }
}

function Test-SizeBudget {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][long]$Bytes,
        [Parameter(Mandatory = $true)][int]$WarnBytes,
        [Parameter(Mandatory = $true)][int]$MaxBytes
    )
    if ($Bytes -le $WarnBytes) {
        Write-CheckResult -Status 'PASS' -Label $Label -Detail ("{0} bytes (<= {1} warn / {2} limit)" -f $Bytes, $WarnBytes, $MaxBytes)
    }
    elseif ($Bytes -le $MaxBytes) {
        Write-CheckResult -Status 'WARN' -Label $Label -Detail ("{0} bytes (> {1} warn, <= {2} limit)" -f $Bytes, $WarnBytes, $MaxBytes)
    }
    else {
        Write-CheckResult -Status 'FAIL' -Label $Label -Detail ("{0} bytes (> {1} limit)" -f $Bytes, $MaxBytes)
    }
}

function Test-BalancedYamlFlow {
    param([Parameter(Mandatory = $true)][string]$Value)

    $stack = [Collections.Generic.Stack[char]]::new()
    $inSingle = $false
    $inDouble = $false
    for ($i = 0; $i -lt $Value.Length; $i++) {
        $ch = $Value[$i]
        if ($inDouble) {
            if ($ch -eq '\' -and ($i + 1) -lt $Value.Length) {
                $i++
            }
            elseif ($ch -eq '"') {
                $inDouble = $false
            }
            continue
        }
        if ($inSingle) {
            if ($ch -eq "'") {
                if (($i + 1) -lt $Value.Length -and $Value[$i + 1] -eq "'") {
                    $i++
                }
                else {
                    $inSingle = $false
                }
            }
            continue
        }
        if ($ch -eq '#' -and ($i -eq 0 -or [char]::IsWhiteSpace($Value[$i - 1]))) {
            break
        }
        if ($ch -eq '"') {
            $inDouble = $true
        }
        elseif ($ch -eq "'") {
            $inSingle = $true
        }
        elseif ($ch -eq '[' -or $ch -eq '{') {
            $stack.Push($ch)
        }
        elseif ($ch -eq ']' -or $ch -eq '}') {
            if ($stack.Count -eq 0) {
                return $false
            }
            $open = $stack.Pop()
            if (($ch -eq ']' -and $open -ne '[') -or ($ch -eq '}' -and $open -ne '{')) {
                return $false
            }
        }
    }
    return (-not $inSingle -and -not $inDouble -and $stack.Count -eq 0)
}

function Test-YamlScalarOrFlow {
    param(
        [string]$Value,
        [Parameter(Mandatory = $true)][string]$FieldLabel,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][Collections.Generic.List[string]]$Errors
    )

    $v = if ($null -eq $Value) { '' } else { $Value.Trim() }
    if ($v.Length -eq 0) {
        return
    }
    if ($v.StartsWith('"')) {
        if ($v -notmatch '^"(?:\\.|[^"\\])*"(?:[ \t]+#.*)?$') {
            $Errors.Add(("invalid YAML quoted scalar for '{0}'" -f $FieldLabel))
        }
        return
    }
    if ($v.StartsWith("'")) {
        if ($v -notmatch "^'(?:''|[^'])*'(?:[ \t]+#.*)?$") {
            $Errors.Add(("invalid YAML quoted scalar for '{0}'" -f $FieldLabel))
        }
        return
    }
    if ($v -match '^[>|](?:[1-9][+-]?|[+-][1-9]?)?[ \t]*(?:#.*)?$') {
        return
    }
    if ($v.StartsWith('[') -or $v.StartsWith('{')) {
        if (-not (Test-BalancedYamlFlow -Value $v)) {
            $Errors.Add(("unclosed YAML flow collection for '{0}'" -f $FieldLabel))
        }
        return
    }
    $plain = ($v -replace '(^|[ \t]+)#.*$', '').Trim()
    if ($plain -match ':[ \t]|:$') {
        $Errors.Add(("unquoted value for '{0}' contains ': ' or trailing ':' (invalid YAML mapping)" -f $FieldLabel))
    }
}

# 4. Static skill hygiene checks (all skills under repo skills/)
$repoRoot = Split-Path -Parent $PSScriptRoot
if ($CheckIndex) {
    # Include ignored Markdown so a local-only dependency cannot hide a broken release.
    $paths = @('skills/*.md', 'docs/*.md', 'assets/*', 'AGENTS.md', 'CLAUDE.md', 'LESSONS.md', 'README.md', 'README.zh.md', 'tests/*.ps1')
    $pending = Invoke-Capture -Command 'git' -Arguments (@('-C', $repoRoot, 'ls-files', '--modified', '--others', '--') + $paths)
    if (-not $pending.Ok) {
        Write-CheckResult -Status FAIL -Label 'Git index' -Detail ("git ls-files failed (exit {0})" -f $pending.Code)
    }
    elseif ($pending.Output.Trim()) {
        Write-CheckResult -Status FAIL -Label 'Git index' -Detail ("missing or different in index: {0}" -f $pending.Output.Trim())
    }
    else {
        Write-CheckResult -Status PASS -Label 'Git index' -Detail 'skill and documentation Markdown and test scripts match the index'
    }
}

Test-LineEndings -Root $repoRoot
Test-BilingualParity -Root $repoRoot

$repoDocs = @(Get-Item -LiteralPath (Join-Path $repoRoot 'README.md'), (Join-Path $repoRoot 'README.zh.md'))
$repoDocs += Get-ChildItem -LiteralPath (Join-Path $repoRoot 'docs') -File -Filter '*.md'
Test-DocumentLinks -Label 'repository' -Root $repoRoot -DocFiles $repoDocs

$skillsDir = Join-Path $repoRoot 'skills'
if (-not (Test-Path -LiteralPath $skillsDir)) {
    Write-CheckResult -Status 'FAIL' -Label 'skills dir exists' -Detail ("missing {0}" -f $skillsDir)
}
else {
    $skillDirs = @(Get-ChildItem -LiteralPath $skillsDir -Directory -Force | Sort-Object Name)
    foreach ($required in 'hc-baton', 'hc-score', 'hc-voices', 'hc-chorus', 'hc-maestro', 'hc-audition') {
        if (-not (Test-Path -LiteralPath (Join-Path $skillsDir $required) -PathType Container)) {
            Write-CheckResult -Status 'FAIL' -Label 'skills present' -Detail ("missing {0}" -f $required)
        }
    }
    # Every coordinator uses the same task and report files when ownership changes.
    foreach ($templateName in 'task.md', 'report.md') {
        $owners = @($skillDirs | Where-Object {
            Test-Path -LiteralPath (Join-Path $_.FullName "templates/$templateName") -PathType Leaf
        } | ForEach-Object { $_.Name })
        if ($owners.Count -eq 1 -and $owners[0] -ceq 'hc-score') {
            Write-CheckResult -Status PASS -Label $templateName -Detail 'shared template owned by hc-score'
        }
        else {
            Write-CheckResult -Status FAIL -Label $templateName -Detail ("expected hc-score only, found [{0}]" -f ($owners -join ', '))
        }
    }
    # Tiered size budgets by load frequency: entry SKILL.md, hot templates, and on-demand references.
    $skillEntrySizes = @{}
    foreach ($sd in $skillDirs) {
        $skillName = $sd.Name
        $skillMdPath = Join-Path $sd.FullName 'SKILL.md'
        if (-not (Test-Path -LiteralPath $skillMdPath)) {
            Write-CheckResult -Status 'FAIL' -Label ("{0}:SKILL.md exists" -f $skillName) -Detail ("missing {0}" -f $skillMdPath)
            continue
        }

        $skillItem = Get-Item -LiteralPath $skillMdPath
        $skillEntrySizes[$skillName] = $skillItem.Length
        Test-SizeBudget -Label ("{0}:SKILL.md size" -f $skillName) -Bytes $skillItem.Length -WarnBytes 5200 -MaxBytes 6000

        $skillRaw = Get-Content -LiteralPath $skillMdPath -Raw -Encoding UTF8
        $header = ($skillRaw -split '(?m)^---[ \t]*\r?$', 3)
        $expectedName = '(?m)^name:[ \t]*' + [regex]::Escape($skillName) + '[ \t]*\r?$'
        if ($header.Count -eq 3 -and $header[0] -eq '' -and $header[1] -cmatch $expectedName -and $header[1] -match '(?m)^description:[ \t]*\S') {
            Write-CheckResult -Status 'PASS' -Label ("{0}:SKILL.md frontmatter" -f $skillName) -Detail 'name matches directory and description present'
        }
        else {
            Write-CheckResult -Status 'FAIL' -Label ("{0}:SKILL.md frontmatter" -f $skillName) -Detail 'missing name/description or mismatched directory'
        }

        # Enforce portable top-level frontmatter key whitelist and guard against unquoted YAML mapping syntax.
        $fmKeysLabel = '{0}:SKILL.md frontmatter keys' -f $skillName
        $allowedFmKeys = @('name', 'description', 'license', 'allowed-tools', 'metadata')
        $seenKeys = [Collections.Generic.List[string]]::new()
        $unexpectedKeys = [Collections.Generic.List[string]]::new()
        $duplicateKeys = [Collections.Generic.List[string]]::new()
        $yamlErrors = [Collections.Generic.List[string]]::new()
        $blockScalarPattern = '^[>|](?:[1-9][+-]?|[+-][1-9]?)?[ \t]*(?:#.*)?$'
        if ($header.Count -ne 3 -or $header[0] -ne '') {
            Write-CheckResult -Status 'FAIL' -Label $fmKeysLabel -Detail 'missing frontmatter block'
        }
        else {
            $currentBlockKey = $null
            $inBlockScalar = $false
            $blockScalarIndent = -1
            foreach ($fmLine in ($header[1] -split "`r?`n")) {
                if ($fmLine.Trim().Length -eq 0) {
                    continue
                }
                $indentMatch = [regex]::Match($fmLine, '^([ \t]+)(.*)$')
                if ($inBlockScalar) {
                    if ($indentMatch.Success) {
                        $indentLen = $indentMatch.Groups[1].Value.Length
                        if ($blockScalarIndent -lt 0) {
                            $blockScalarIndent = $indentLen
                            continue
                        }
                        if ($indentLen -ge $blockScalarIndent) {
                            continue
                        }
                    }
                    $inBlockScalar = $false
                    $blockScalarIndent = -1
                }
                if ($fmLine -match '^[ \t]*#') {
                    continue
                }
                if ($indentMatch.Success) {
                    $subLine = $indentMatch.Groups[2].Value.Trim()
                    if ($currentBlockKey -eq 'metadata') {
                        $sm = [regex]::Match($subLine, '^([A-Za-z0-9_-]+):[ \t]*(.*)$')
                        if ($sm.Success) {
                            $sk = $sm.Groups[1].Value
                            $sv = $sm.Groups[2].Value.Trim()
                            Test-YamlScalarOrFlow -Value $sv -FieldLabel ("metadata.{0}" -f $sk) -Errors $yamlErrors
                            if ($sv -match $blockScalarPattern) {
                                $inBlockScalar = $true
                                $blockScalarIndent = -1
                            }
                        }
                        else {
                            $lm = [regex]::Match($subLine, '^-[ \t]+(.*)$')
                            if ($lm.Success) {
                                Test-YamlScalarOrFlow -Value $lm.Groups[1].Value -FieldLabel 'metadata[]' -Errors $yamlErrors
                            }
                            else {
                                $yamlErrors.Add(("invalid indented metadata YAML line: {0}" -f $subLine))
                            }
                        }
                    }
                    else {
                        $yamlErrors.Add(("unexpected indented YAML line: {0}" -f $subLine))
                    }
                    continue
                }
                $inBlockScalar = $false
                $blockScalarIndent = -1
                $m = [regex]::Match($fmLine, '^([A-Za-z0-9_-]+):[ \t]*(.*)$')
                if (-not $m.Success) {
                    $yamlErrors.Add(("invalid YAML line: {0}" -f $fmLine))
                    $currentBlockKey = $null
                    continue
                }
                $k = $m.Groups[1].Value
                $v = $m.Groups[2].Value.Trim()
                if ($seenKeys.Contains($k)) {
                    $duplicateKeys.Add($k)
                }
                else {
                    $seenKeys.Add($k)
                }
                if ($k -cnotin $allowedFmKeys) {
                    $unexpectedKeys.Add($k)
                }
                $isBlockScalar = $v -match $blockScalarPattern
                $vNoComment = ($v -replace '(^|[ \t]+)#.*$', '').Trim()
                $currentBlockKey = if ($vNoComment.Length -eq 0 -or $isBlockScalar) { $k } else { $null }
                if ($isBlockScalar) {
                    $inBlockScalar = $true
                    $blockScalarIndent = -1
                }
                Test-YamlScalarOrFlow -Value $v -FieldLabel $k -Errors $yamlErrors
            }
            $issues = [Collections.Generic.List[string]]::new()
            if ($unexpectedKeys.Count -gt 0) {
                $issues.Add(("unexpected key(s): {0}" -f ($unexpectedKeys -join ', ')))
            }
            if ($duplicateKeys.Count -gt 0) {
                $issues.Add(("duplicate key(s): {0}" -f ($duplicateKeys -join ', ')))
            }
            foreach ($ye in $yamlErrors) {
                $issues.Add($ye)
            }
            if ($issues.Count -gt 0) {
                Write-CheckResult -Status 'FAIL' -Label $fmKeysLabel -Detail ($issues -join '; ')
            }
            else {
                Write-CheckResult -Status 'PASS' -Label $fmKeysLabel -Detail ("keys [{0}] within portable whitelist" -f ($seenKeys -join ', '))
            }
        }

        $docFiles = @($skillItem)
        foreach ($subName in @('references', 'templates')) {
            $subDir = Join-Path $sd.FullName $subName
            if (Test-Path -LiteralPath $subDir) {
                $subFiles = @(Get-ChildItem -LiteralPath $subDir -Filter '*.md' -File | Sort-Object Name)
                foreach ($sf in $subFiles) {
                    if ($subName -eq 'templates') {
                        switch ($sf.Name) {
                            'task.md'   { $warnBytes = 3000; $maxBytes = 3500 }
                            'report.md' { $warnBytes = 1200; $maxBytes = 1500 }
                            default     { $warnBytes = 3500; $maxBytes = 4500 }
                        }
                    }
                    else {
                        $warnBytes = 9000
                        $maxBytes = 11000
                    }
                    Test-SizeBudget -Label ("{0}:{1}/{2} size" -f $skillName, $subName, $sf.Name) -Bytes $sf.Length -WarnBytes $warnBytes -MaxBytes $maxBytes
                }
                $docFiles += $subFiles
            }
        }

        # Each skill must ship its own linked resources when installed alone.
        Test-DocumentLinks -Label $skillName -Root $sd.FullName -DocFiles $docFiles

        if ($skillName -in 'hc-baton', 'hc-score', 'hc-chorus', 'hc-maestro', 'hc-audition') {
            $coupled = @($docFiles | Where-Object {
                Select-String -LiteralPath $_.FullName -SimpleMatch 'voices.local.md' -Quiet -Encoding UTF8
            })
            if ($coupled.Count) {
                Write-CheckResult -Status FAIL -Label "$skillName policy boundary" -Detail ("direct roster reference in {0}" -f ($coupled.Name -join ', '))
            }
            else {
                Write-CheckResult -Status PASS -Label "$skillName policy boundary" -Detail 'independent of the personal roster path'
            }
        }
        if ($skillName -eq 'hc-voices') {
            # The shipped example must contain exactly the four optional sections.
            $example = Join-Path $sd.FullName 'templates/voices.local.example.md'
            $headings = @()
            if (Test-Path -LiteralPath $example -PathType Leaf) {
                $headings = @(Get-Content -LiteralPath $example -Encoding UTF8 | Where-Object { $_ -match '^## ' })
            }
            $expected = @('## Policies', '## Inventory', '## Presets', '## Knowledge')
            $missing = @($expected | Where-Object { $headings -cnotcontains $_ })
            if ($headings.Count -ne $expected.Count -or $missing.Count -gt 0) {
                Write-CheckResult -Status FAIL -Label 'roster template' -Detail ("expected exactly [{0}]; found [{1}]" -f ($expected -join ', '), ($headings -join ', '))
            }
            else {
                Write-CheckResult -Status PASS -Label 'roster template' -Detail 'exactly four sections present'
            }
        }
    }

    # Check combined entry budget for common 4-skill orchestration stacks.
    $entryStacks = [ordered]@{
        'maestro entry stack'  = @('hc-maestro', 'hc-score', 'hc-baton', 'hc-voices')
        'chorus entry stack'   = @('hc-chorus', 'hc-score', 'hc-baton', 'hc-voices')
        'audition entry stack' = @('hc-audition', 'hc-score', 'hc-baton', 'hc-voices')
    }
    foreach ($stackName in $entryStacks.Keys) {
        $members = $entryStacks[$stackName]
        $missingMembers = @($members | Where-Object { -not $skillEntrySizes.ContainsKey($_) })
        if ($missingMembers.Count -eq 0) {
            [long]$totalBytes = 0
            foreach ($m in $members) {
                $totalBytes += $skillEntrySizes[$m]
            }
            Test-SizeBudget -Label ("{0} size" -f $stackName) -Bytes $totalBytes -WarnBytes 19000 -MaxBytes 20500
        }
    }

    if ($CheckInstalled) {
        $selectedSkillDirs = $skillDirs
        $requestedSkills = @($Skills | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique)
        if ($requestedSkills.Count -gt 0) {
            $repoSkillNames = @($skillDirs | ForEach-Object { $_.Name })
            $unknownSkills = @($requestedSkills | Where-Object { $repoSkillNames -cnotcontains $_ })
            if ($unknownSkills.Count -gt 0) {
                Write-CheckResult -Status 'FAIL' -Label 'installed skills selector' -Detail ("unknown skill(s): {0}" -f ($unknownSkills -join ', '))
                $selectedSkillDirs = @()
            }
            else {
                $selectedSkillDirs = @($skillDirs | Where-Object { $requestedSkills -ccontains $_.Name })
            }
        }
        if ($selectedSkillDirs.Count -gt 0) {
            Test-InstalledSkills -SkillDirs $selectedSkillDirs -InstallRoots $InstalledSkillsDir
        }
    }
}

# 5. Exercise the child's actual output and exit status, then release our terminal.
function Invoke-HcJson {
    param([string[]]$Arguments)
    $result = Invoke-Capture -Command 'hc' -Arguments $Arguments
    if (-not $result.Ok) {
        throw ("hc {0} failed (exit {1}): {2}" -f $Arguments[0], $result.Code, $result.Output.Trim())
    }
    return ($result.Output | ConvertFrom-Json -ErrorAction Stop)
}

function Test-LiveHc {
    param(
        [string]$ShellBin,
        [string]$Case,
        [int]$CleanupTimeoutSec = 5
    )

    $name = 'hc-smoke-' + [guid]::NewGuid().ToString('N').Substring(0, 12)
    $marker = "output-$name"
    $command = switch ($Case) {
        'success' { "Write-Output $marker" }
        'failure' { 'exit 17' }
        'kill'    { 'Start-Sleep -Seconds 30' }
    }
    $label = "live hc $Case"
    $address = $null
    $finished = $false
    try {
        $run = Invoke-HcJson @('run', '--bg', '--json', '--no-notify', '--name', $name,
                               $ShellBin, '-NoProfile', '-Command', $command)
        if (-not $run.PSObject.Properties['address'] -and $run.PSObject.Properties['result']) {
            $run = $run.result.terminal
        }
        if ($run.address -cnotmatch '^t[a-z0-9]+$') {
            throw "Invalid address for $name"
        }
        $address = $run.address
        $terminal = Invoke-HcJson @('get', '--json', $address)
        if ($terminal.address -cne $address -or $terminal.name -cne $name -or
            $terminal.argv.Count -ne 4 -or $terminal.argv[0] -ne $ShellBin -or
            $terminal.argv[1] -ne '-NoProfile' -or $terminal.argv[2] -ne '-Command' -or
            $terminal.argv[3] -cne $command) {
            throw "Unexpected terminal identity or arguments for $name ($address)"
        }

        if ($Case -eq 'kill') {
            if ($terminal.state -ne 'live') {
                throw "Expected a live process before kill, got $($terminal.state)"
            }
            $null = Invoke-HcJson @('kill', '--json', $address)
        }
        else {
            $wait = Invoke-HcJson @('wait', '--json', '--timeout', '15', $address)
            if ($wait.terminal -cne $address -or $wait.reason -ne 'exit' -or
                $wait.ended -isnot [bool] -or -not $wait.ended) {
                throw "Expected exit for $address, got $($wait.reason)"
            }
        }

        $final = Invoke-HcJson @('get', '--json', $address)
        if ($final.address -cne $address -or $final.name -cne $name -or $final.state -ne 'finished') {
            throw "Expected $name ($address) to be finished"
        }
        $finished = $true
        if ($Case -eq 'kill') {
            Write-CheckResult -Status PASS -Label $label -Detail "$address went from live to finished"
            return
        }
        $expected = if ($Case -eq 'success') { 0 } else { 17 }
        foreach ($code in $wait.exit_code, $final.exit_code) {
            if (($code -isnot [int] -and $code -isnot [long]) -or $code -ne $expected) {
                throw "Expected integer exit $expected, got wait=$($wait.exit_code), get=$($final.exit_code)"
            }
        }
        if ($Case -eq 'success') {
            $read = Invoke-Capture -Command 'hc' -Arguments @('read', '--lines', '20', $address)
            if (-not $read.Ok -or $read.Output -cnotmatch "(?m)^\s*$marker\s*$") {
                throw "Missing output marker for $address"
            }
        }
        Write-CheckResult -Status PASS -Label $label -Detail "$address confirmed exit $expected"
    }
    catch {
        Write-CheckResult -Status FAIL -Label $label -Detail ("{0}: {1}" -f $name, $_.Exception.Message)
    }
    finally {
        try {
            # Recover a successful spawn even if its launch response was lost.
            if (-not $address) {
                $owned = Invoke-HcJson @('get', '--json', $name)
                if ($owned.name -cne $name -or $owned.address -cnotmatch '^t[a-z0-9]+$') {
                    throw "Could not verify ownership of $name"
                }
                $address = $owned.address
            }
            if (-not $finished) {
                $terminalStates = @('finished', 'exited', 'failed')
                $current = Invoke-HcJson @('get', '--json', $address)
                if ($current.name -cne $name -or $current.address -cne $address) {
                    throw "Could not verify ownership of $address"
                }
                if ($current.state -eq 'live') {
                    $killError = $null
                    try {
                        $null = Invoke-HcJson @('kill', '--json', $address)
                    }
                    catch {
                        # Process may have exited naturally right before kill; re-poll state before failing.
                        $killError = $_.Exception.Message
                    }
                    $lastState = $current.state
                    $lastPollError = $null
                    $deadline = [DateTime]::UtcNow.AddSeconds($CleanupTimeoutSec)
                    do {
                        try {
                            $polled = Invoke-HcJson @('get', '--json', $address)
                            if ($polled.address -cne $address -or $polled.name -cne $name) {
                                throw "Lost ownership verification of $address after kill"
                            }
                            $lastState = $polled.state
                            $lastPollError = $null
                            if ($polled.state -in $terminalStates) {
                                $finished = $true
                                break
                            }
                        }
                        catch {
                            if ($_.Exception.Message -like 'Lost ownership verification*') {
                                throw
                            }
                            $lastPollError = $_.Exception.Message
                        }
                        Start-Sleep -Milliseconds 200
                    } while ([DateTime]::UtcNow -lt $deadline)
                    if (-not $finished) {
                        $detail = "Terminal $address remained '$lastState' after kill; left unremoved"
                        if ($killError) { $detail += " (kill: $killError)" }
                        if ($lastPollError) { $detail += " (poll: $lastPollError)" }
                        throw $detail
                    }
                }
                elseif ($current.state -in $terminalStates) {
                    $finished = $true
                }
                else {
                    throw "Unexpected state '$($current.state)' for $address during cleanup; left unremoved"
                }
            }
            $removed = Invoke-HcJson @('rm', '--json', $address)
            if ($removed.removed -cne $address) {
                throw "Removal of $address unconfirmed"
            }
            Write-CheckResult -Status PASS -Label "$label cleanup" -Detail "removed $address"
        }
        catch {
            Write-CheckResult -Status FAIL -Label "$label cleanup" -Detail ("{0}: {1}" -f $name, $_.Exception.Message)
        }
    }
}

if ($StaticOnly) {
    Write-Host '[SKIP] Live hc test (-StaticOnly)'
}
elseif ($LiveHcTest) {
    $shellBin = if (@(Find-OnPath -Name 'pwsh').Count -gt 0) { 'pwsh' } else { 'powershell' }
    foreach ($caseName in 'success', 'failure', 'kill') {
        Test-LiveHc -ShellBin $shellBin -Case $caseName
    }
}
else {
    Write-Host '[SKIP] Live hc test (pass -LiveHcTest to check output, exit codes, kill and cleanup)'
}

Write-Host ("=== Summary: {0} PASS, {1} WARN, {2} FAIL ===" -f $script:PassCount, $script:WarnCount, $script:FailCount)
if ($script:FailCount -gt 0) {
    exit 1
}
exit 0
