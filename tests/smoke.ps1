[CmdletBinding()]
param(
    [switch]$LiveHcTest
)

# Maintainer regression check for herdr-ensemble (Windows PowerShell 5.1+).
# NOT meant to be called by agents during normal orchestration tasks.
# Safe and read-only unless -LiveHcTest is explicitly passed.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'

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
    if (-not $res.Ok -and [string]::IsNullOrWhiteSpace($res.Output)) {
        $level = if ($OptionalCli) { 'WARN' } else { 'FAIL' }
        Write-CheckResult -Status $level -Label $Label -Detail ("command failed (exit {0})" -f $res.Code)
        return
    }
    $missing = @()
    foreach ($flag in $RequiredFlags) {
        $escaped = [regex]::Escape($flag)
        if ($res.Output -notmatch $escaped) {
            $missing += $flag
        }
    }
    if (@($missing).Count -eq 0) {
        Write-CheckResult -Status 'PASS' -Label $Label -Detail ("all flags present: {0}" -f ($RequiredFlags -join ', '))
    }
    else {
        $level = if ($OptionalCli) { 'WARN' } else { 'FAIL' }
        Write-CheckResult -Status $level -Label $Label -Detail ("missing flags: {0}" -f ($missing -join ', '))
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

# 1. Core hc version & flags
$hcPaths = @(Find-OnPath -Name 'hc')
if ($hcPaths.Count -eq 0) {
    Write-CheckResult -Status 'FAIL' -Label 'hc binary' -Detail 'not found via where.exe'
}
else {
    $hcVer = Invoke-Capture -Command 'hc' -Arguments @('--version')
    if ($hcVer.Ok) {
        Write-CheckResult -Status 'PASS' -Label 'hc version' -Detail (($hcVer.Output.Trim() -split "`r?`n")[0])
    }
    else {
        Write-CheckResult -Status 'FAIL' -Label 'hc version' -Detail ($hcVer.Output.Trim())
    }

    Test-FlagsInHelp -Label 'hc run flags'       -Command 'hc' -HelpArgs @('run', '--help')       -RequiredFlags @('--on', '--bg', '--json', '--cwd', '--name', '--rm', '--no-notify')
    Test-FlagsInHelp -Label 'hc templates flags' -Command 'hc' -HelpArgs @('templates', '--help') -RequiredFlags @('--json')
    Test-FlagsInHelp -Label 'hc send flags'      -Command 'hc' -HelpArgs @('send', '--help')      -RequiredFlags @('--if')
    Test-FlagsInHelp -Label 'hc wait flags'      -Command 'hc' -HelpArgs @('wait', '--help')      -RequiredFlags @('--children')
}

# 2. Child CLI PATH lookup & opencode.cmd shim parsing
$clis = @('pi', 'opencode', 'codex', 'agy', 'hermes')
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
    $cmdText = Get-Content -LiteralPath $opencodeCmd -Raw -ErrorAction SilentlyContinue
    if ($cmdText -and ($cmdText -match '([^\r\n"]*opencode\.exe)')) {
        $rawExe = $Matches[1].Trim()
        $cmdDir = Split-Path -Parent $opencodeCmd
        $candidateExe = $rawExe -replace '%dp0%\\?', ($cmdDir.TrimEnd('\') + '\')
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
    Test-FlagsInHelp -Label 'codex flags'       -Command 'codex' -HelpArgs @('--help')          -RequiredFlags @('--no-daemon', '--sandbox', '--config', '--profile') -OptionalCli
    Test-FlagsInHelp -Label 'codex debug flags' -Command 'codex' -HelpArgs @('debug', '--help') -RequiredFlags @('models') -OptionalCli
}
if (@(Find-OnPath -Name 'pi').Count -gt 0) {
    Test-FlagsInHelp -Label 'pi flags' -Command 'pi' -HelpArgs @('--help') -RequiredFlags @('--provider', '--model', '--thinking', '--tools', '--no-session', '--no-skills') -OptionalCli
}
if (@(Find-OnPath -Name 'hermes').Count -gt 0) {
    Test-FlagsInHelp -Label 'hermes chat flags' -Command 'hermes' -HelpArgs @('chat', '--help') -RequiredFlags @('--cli', '--reasoning', '--query-file', '--max-turns', '--run-budget', '--source') -OptionalCli
}
if ($resolvedOpencodeExe) {
    Test-FlagsInHelp -Label 'opencode mini flags' -Command $resolvedOpencodeExe -HelpArgs @('mini', '--help') -RequiredFlags @('--standalone', '--model', '--prompt', '--agent') -OptionalCli
}

# 4. Static skill hygiene checks (all skills under repo skills/)
$repoRoot = Split-Path -Parent $PSScriptRoot
$skillsDir = Join-Path $repoRoot 'skills'
if (-not (Test-Path -LiteralPath $skillsDir)) {
    Write-CheckResult -Status 'FAIL' -Label 'skills dir exists' -Detail ("missing {0}" -f $skillsDir)
}
else {
    $skillDirs = @(Get-ChildItem -LiteralPath $skillsDir -Directory | Sort-Object Name)
    if ($skillDirs.Count -eq 0) {
        Write-CheckResult -Status 'FAIL' -Label 'skills present' -Detail ("no skill folders in {0}" -f $skillsDir)
    }
    foreach ($sd in $skillDirs) {
        $skillName = $sd.Name
        $skillMdPath = Join-Path $sd.FullName 'SKILL.md'
        if (-not (Test-Path -LiteralPath $skillMdPath)) {
            Write-CheckResult -Status 'FAIL' -Label ("{0}:SKILL.md exists" -f $skillName) -Detail ("missing {0}" -f $skillMdPath)
            continue
        }

        $skillItem = Get-Item -LiteralPath $skillMdPath
        if ($skillItem.Length -le 5200) {
            Write-CheckResult -Status 'PASS' -Label ("{0}:SKILL.md size" -f $skillName) -Detail ("{0} bytes (<= 5200)" -f $skillItem.Length)
        }
        else {
            Write-CheckResult -Status 'FAIL' -Label ("{0}:SKILL.md size" -f $skillName) -Detail ("{0} bytes (> 5200 limit)" -f $skillItem.Length)
        }

        $skillRaw = Get-Content -LiteralPath $skillMdPath -Raw
        if ($skillRaw -match '(?s)^---\r?\n.*?\bname:\s*\S+.*?\bdescription:\s*\S+.*?\r?\n---') {
            Write-CheckResult -Status 'PASS' -Label ("{0}:SKILL.md frontmatter" -f $skillName) -Detail 'name and description present'
        }
        else {
            Write-CheckResult -Status 'FAIL' -Label ("{0}:SKILL.md frontmatter" -f $skillName) -Detail 'missing YAML frontmatter name/description'
        }

        $docFiles = @($skillItem)
        foreach ($subName in @('references', 'templates')) {
            $subDir = Join-Path $sd.FullName $subName
            if (Test-Path -LiteralPath $subDir) {
                $subFiles = @(Get-ChildItem -LiteralPath $subDir -Filter '*.md' -File | Sort-Object Name)
                foreach ($sf in $subFiles) {
                    if ($sf.Length -le 7500) {
                        Write-CheckResult -Status 'PASS' -Label ("{0}:{1}/{2} size" -f $skillName, $subName, $sf.Name) -Detail ("{0} bytes (<= 7500)" -f $sf.Length)
                    }
                    else {
                        Write-CheckResult -Status 'FAIL' -Label ("{0}:{1}/{2} size" -f $skillName, $subName, $sf.Name) -Detail ("{0} bytes (> 7500 limit)" -f $sf.Length)
                    }
                }
                $docFiles += $subFiles
            }
        }

        $brokenLinks = @()
        $checkedLinks = 0
        foreach ($doc in $docFiles) {
            $docText = Get-Content -LiteralPath $doc.FullName -Raw
            $linkMatches = [regex]::Matches($docText, '\[[^\]]+\]\(([^)#]+)(?:#[^)]+)?\)')
            foreach ($m in $linkMatches) {
                $target = $m.Groups[1].Value.Trim()
                if ($target -notmatch '^https?://') {
                    $checkedLinks++
                    $resolvedTarget = Join-Path $doc.DirectoryName $target
                    if (-not (Test-Path -LiteralPath $resolvedTarget)) {
                        $brokenLinks += ("{0} -> {1}" -f $doc.Name, $target)
                    }
                }
            }
        }
        if (@($brokenLinks).Count -eq 0) {
            Write-CheckResult -Status 'PASS' -Label ("{0}:relative links" -f $skillName) -Detail ("{0} link(s) verified" -f $checkedLinks)
        }
        else {
            Write-CheckResult -Status 'FAIL' -Label ("{0}:relative links" -f $skillName) -Detail ("broken: {0}" -f ($brokenLinks -join ', '))
        }
    }
}

# 5. Optional live hc spawn/get/kill/rm test
if ($LiveHcTest) {
    Write-Host '--- Running -LiveHcTest ---'
    $shellHits = @(Find-OnPath -Name 'pwsh')
    $shellBin = if ($shellHits.Count -gt 0) { 'pwsh' } else { 'powershell' }
    $runRes = Invoke-Capture -Command 'hc' -Arguments @('run', '--bg', '--json', '--name', 'hc-smoke-test', $shellBin, '-NoProfile', '-Command', 'Write-Output ok')
    if (-not $runRes.Ok) {
        Write-CheckResult -Status 'FAIL' -Label 'live hc run' -Detail ($runRes.Output.Trim())
    }
    else {
        $address = $null
        try {
            $parsed = $runRes.Output | ConvertFrom-Json
            if ($parsed.PSObject.Properties['address'] -and $parsed.address) {
                $address = [string]$parsed.address
            }
            elseif ($parsed.PSObject.Properties['result'] -and $parsed.result -and $parsed.result.PSObject.Properties['terminal'] -and $parsed.result.terminal.address) {
                $address = [string]$parsed.result.terminal.address
            }
        }
        catch {
            $address = $null
        }

        if (-not $address) {
            Write-CheckResult -Status 'FAIL' -Label 'live hc run json' -Detail ("no address field in output: {0}" -f $runRes.Output.Trim())
        }
        else {
            Write-CheckResult -Status 'PASS' -Label 'live hc run' -Detail ("started {0}" -f $address)
            try {
                $getRes = Invoke-Capture -Command 'hc' -Arguments @('get', '--json', $address)
                if ($getRes.Ok) {
                    $getParsed = $null
                    try {
                        $getParsed = $getRes.Output | ConvertFrom-Json
                    }
                    catch {
                        $getParsed = $null
                    }
                    $schemaMissing = @()
                    if ($null -eq $getParsed) {
                        $schemaMissing += '<invalid-json>'
                    }
                    else {
                        foreach ($key in @('address', 'state', 'argv')) {
                            if (-not $getParsed.PSObject.Properties[$key]) {
                                $schemaMissing += $key
                            }
                        }
                    }
                    if (@($schemaMissing).Count -eq 0) {
                        Write-CheckResult -Status 'PASS' -Label 'live hc get' -Detail ("queried {0} (address/state/argv ok)" -f $address)
                    }
                    else {
                        Write-CheckResult -Status 'FAIL' -Label 'live hc get' -Detail ("missing fields in get json: {0}" -f ($schemaMissing -join ', '))
                    }
                }
                else {
                    Write-CheckResult -Status 'FAIL' -Label 'live hc get' -Detail ($getRes.Output.Trim())
                }
            }
            finally {
                $killRes = Invoke-Capture -Command 'hc' -Arguments @('kill', $address)
                if ($killRes.Ok) {
                    Write-CheckResult -Status 'PASS' -Label 'live hc kill' -Detail ("stopped {0}" -f $address)
                }
                else {
                    Write-CheckResult -Status 'FAIL' -Label 'live hc kill' -Detail ($killRes.Output.Trim())
                }
                $rmRes = Invoke-Capture -Command 'hc' -Arguments @('rm', $address)
                if ($rmRes.Ok) {
                    Write-CheckResult -Status 'PASS' -Label 'live hc rm' -Detail ("removed {0}" -f $address)
                }
                else {
                    Write-CheckResult -Status 'FAIL' -Label 'live hc rm' -Detail ($rmRes.Output.Trim())
                }
            }
        }
    }
}
else {
    Write-Host '[SKIP] Live hc test (pass -LiveHcTest to run spawn/get/kill/rm check)'
}

Write-Host ("=== Summary: {0} PASS, {1} WARN, {2} FAIL ===" -f $script:PassCount, $script:WarnCount, $script:FailCount)
if ($script:FailCount -gt 0) {
    exit 1
}
exit 0
