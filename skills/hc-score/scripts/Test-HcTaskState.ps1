[CmdletBinding(DefaultParameterSetName = 'Direct')]
param(
    [Parameter(ParameterSetName = 'Direct', Mandatory = $true)][string]$TaskDir,
    [Parameter(ParameterSetName = 'Direct')][string]$ReportPath = '',
    [Parameter(ParameterSetName = 'Direct')][string]$Notification = '',
    [Parameter(ParameterSetName = 'Direct')][switch]$CheckAccept,
    [Parameter(ParameterSetName = 'Direct')][switch]$LeadRecordedReply,
    [Parameter(ParameterSetName = 'Direct')][ValidateSet('', 'active', 'fenced', 'released', 'readonly')][string]$WriteOwnership = '',
    [Parameter(ParameterSetName = 'Direct')][ValidateSet('', 'confirmed', 'not_delivered', 'unconfirmed')][string]$DeliveryOutcome = '',
    [Parameter(ParameterSetName = 'Spec', Mandatory = $true)][string]$SpecJson,
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:Utf8NoBom = [Text.UTF8Encoding]::new($false)
$script:EmDash = [string][char]0x2014
$script:ValidStatuses = @('working', 'checkpoint', 'needs_context', 'needs_replan', 'blocked', 'done', 'failed')
$script:Errors = [Collections.Generic.List[string]]::new()

function Add-Error {
    param([Parameter(Mandatory = $true)][string]$Message)
    $script:Errors.Add($Message)
}

function Resolve-CallerPath {
    param([Parameter(Mandatory = $true)][string]$PathText)
    return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PathText)
}

function Test-IsReparsePoint {
    param([Parameter(Mandatory = $true)][string]$FullPath)
    $attrs = [IO.File]::GetAttributes($FullPath)
    return (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Find-ReparseAncestor {
    param([Parameter(Mandatory = $true)][string]$FullPath)
    $cur = $FullPath
    while ($cur) {
        if (Test-Path -LiteralPath $cur) {
            if (Test-IsReparsePoint -FullPath $cur) { return $cur }
        }
        $next = Split-Path -Parent $cur
        if (-not $next -or $next -eq $cur) { break }
        $cur = $next
    }
    return $null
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

function Emit-EarlyError {
    param([Parameter(Mandatory = $true)][string]$Message, [string]$TaskDirShown = '')
    $script:Errors.Add($Message)
    if ($Json) {
        Write-Output (([ordered]@{
            ok       = $false
            task_dir = $TaskDirShown
            task_id  = $null
            report   = $null
            errors   = @($script:Errors)
        }) | ConvertTo-Json -Depth 4 -Compress)
    }
    else {
        Write-Host ("[FAIL] {0}" -f $Message)
    }
    exit 1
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
            @('ReportPath', 'ReportPath'), @('report_path', 'ReportPath'),
            @('Notification', 'Notification'), @('notification', 'Notification'),
            @('CheckAccept', 'CheckAccept'), @('check_accept', 'CheckAccept'),
            @('LeadRecordedReply', 'LeadRecordedReply'), @('lead_recorded_reply', 'LeadRecordedReply'),
            @('WriteOwnership', 'WriteOwnership'), @('write_ownership', 'WriteOwnership'),
            @('DeliveryOutcome', 'DeliveryOutcome'), @('delivery_outcome', 'DeliveryOutcome'),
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
        $specReportPath = & $getSpecString 'ReportPath' $false
        $specNotification = & $getSpecString 'Notification' $false
        $specWriteOwn = (& $getSpecString 'WriteOwnership' $false).ToLowerInvariant()
        $specDelivOut = (& $getSpecString 'DeliveryOutcome' $false).ToLowerInvariant()
        if ($specWriteOwn -cnotin @('', 'active', 'fenced', 'released', 'readonly')) {
            throw ("Invalid SpecJson WriteOwnership '{0}'" -f $specWriteOwn)
        }
        if ($specDelivOut -cnotin @('', 'confirmed', 'not_delivered', 'unconfirmed')) {
            throw ("Invalid SpecJson DeliveryOutcome '{0}'" -f $specDelivOut)
        }
        $specCheckAccept = & $getSpecBool 'CheckAccept'
        $specLeadReply = & $getSpecBool 'LeadRecordedReply'
        $specJsonFlag = & $getSpecBool 'Json'

        $TaskDir = $specTaskDir
        $ReportPath = $specReportPath
        $Notification = $specNotification
        $CheckAccept = [switch]$specCheckAccept
        $LeadRecordedReply = [switch]$specLeadReply
        $WriteOwnership = $specWriteOwn
        $DeliveryOutcome = $specDelivOut
        $Json = [switch]($Json.IsPresent -or $specJsonFlag)
    }
    catch {
        Emit-EarlyError -Message ("Invalid -SpecJson: {0}" -f $_.Exception.Message) -TaskDirShown $specDisplay
    }
}

$WriteOwnership = $WriteOwnership.ToLowerInvariant()
$DeliveryOutcome = $DeliveryOutcome.ToLowerInvariant()

$taskDirFull = (Resolve-CallerPath -PathText $TaskDir).TrimEnd('\', '/')
$taskMdPath = Join-Path $taskDirFull 'task.md'
$taskIdFromHeading = $null
$taskRevision = $null
$taskAttempt = $null

if (-not (Test-Path -LiteralPath $taskMdPath -PathType Leaf)) {
    Add-Error ("Missing task.md in {0}" -f $taskDirFull)
}
else {
    $taskRaw = [IO.File]::ReadAllText($taskMdPath, $script:Utf8NoBom) -replace "`r`n", "`n"
    $taskLines = @($taskRaw -split "`n")
    $headingPattern = '^#\s+(\S+)\s+(?:' + [regex]::Escape($script:EmDash) + '|--|-)\s+(.+)$'
    if ($taskLines.Count -gt 0 -and $taskLines[0] -match $headingPattern) {
        $taskIdFromHeading = $Matches[1]
    }
    else {
        Add-Error 'task.md first line must match "# <task-id> - <goal>"'
    }

    if ($taskRaw -match '(?m)^-\s+revision:\s*(R\d+)\s*$') {
        $taskRevision = $Matches[1]
    }
    else {
        Add-Error 'task.md missing valid "- revision: R<n>" line'
    }
    if ($taskRaw -match '(?m)^-\s+attempt:\s*(\S+)\s*$') {
        $attemptVal = $Matches[1]
        if ($attemptVal -cnotmatch '^A\d+$') {
            Add-Error ("task.md has invalid attempt value '{0}' (expected A<n>)" -f $attemptVal)
        }
        else {
            $taskAttempt = $attemptVal
        }
    }
}

$effectiveReportPath = if ([string]::IsNullOrWhiteSpace($ReportPath)) {
    Join-Path $taskDirFull 'report.md'
}
else {
    Resolve-CallerPath -PathText $ReportPath
}
$reportExists = Test-Path -LiteralPath $effectiveReportPath -PathType Leaf
$parsedEntries = [Collections.Generic.List[object]]::new()
$reportEntryMap = @{}

if ($reportExists) {
    $reportRaw = [IO.File]::ReadAllText($effectiveReportPath, $script:Utf8NoBom) -replace "`r`n", "`n"
    $reportLines = @($reportRaw -split "`n")
    $firstNonEmpty = @($reportLines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -First 1)
    if ($firstNonEmpty.Count -gt 0 -and $firstNonEmpty[0] -match '^#\s+(\S+)\s*$') {
        $reportTaskId = $Matches[1]
        if ($null -ne $taskIdFromHeading -and $reportTaskId -cne $taskIdFromHeading) {
            Add-Error ("report.md heading task ID '{0}' does not match task.md ID '{1}'" -f $reportTaskId, $taskIdFromHeading)
        }
    }
    elseif ($null -ne $taskIdFromHeading) {
        Add-Error ("report.md first non-empty line must match '# {0}'" -f $taskIdFromHeading)
    }
    $entryIndices = @()
    for ($i = 0; $i -lt $reportLines.Count; $i++) {
        if ($reportLines[$i] -match '^##\s+A\d+\b') {
            $entryIndices += $i
        }
    }

    $entryPattern = '^##\s+(A\d+)\s+(R\d+)\s+#(\d+)\s+(?:' + [regex]::Escape($script:EmDash) + '|--|-)\s+(.+)$'
    $lastNumByAttempt = @{}
    for ($idx = 0; $idx -lt $entryIndices.Count; $idx++) {
        $start = $entryIndices[$idx]
        $end = if ($idx + 1 -lt $entryIndices.Count) { $entryIndices[$idx + 1] - 1 } else { $reportLines.Count - 1 }
        $heading = $reportLines[$start]
        if ($heading -notmatch $entryPattern) {
            Add-Error ("report line {0}: invalid entry heading '{1}'" -f ($start + 1), $heading)
            continue
        }
        $attempt = $Matches[1]
        $revision = $Matches[2]
        $entryNum = [int]$Matches[3]

        if (-not $lastNumByAttempt.ContainsKey($attempt)) {
            if ($entryNum -ne 1) {
                Add-Error ("report {0}: first entry must be #1, found #{1}" -f $attempt, $entryNum)
            }
        }
        else {
            $expected = $lastNumByAttempt[$attempt] + 1
            if ($entryNum -eq $lastNumByAttempt[$attempt]) {
                Add-Error ("report {0}: duplicate entry #{1}" -f $attempt, $entryNum)
            }
            elseif ($entryNum -ne $expected) {
                Add-Error ("report {0}: expected entry #{1}, found #{2}" -f $attempt, $expected, $entryNum)
            }
        }
        $lastNumByAttempt[$attempt] = $entryNum

        $body = ($reportLines[$start..$end]) -join "`n"
        $statusVal = $null
        if ($body -match '(?m)^-\s+Status:\s*(\S+)') {
            $statusVal = $Matches[1].Trim()
            if ($script:ValidStatuses -cnotcontains $statusVal) {
                Add-Error ("report {0} #{1}: invalid Status '{2}'" -f $attempt, $entryNum, $statusVal)
            }
        }
        else {
            Add-Error ("report {0} #{1}: missing '- Status:' field" -f $attempt, $entryNum)
        }

        $ownershipVal = ''
        if ($body -match '(?m)^-\s+Ownership:\s*(.+?)\s*$') {
            $ownershipVal = $Matches[1].Trim()
        }

        $entryKey = "{0}|{1}|#{2}" -f $attempt, $revision, $entryNum
        $entryObj = [pscustomobject]@{
            key       = $entryKey
            attempt   = $attempt
            revision  = $revision
            entryNum  = $entryNum
            status    = $statusVal
            ownership = $ownershipVal
        }
        $parsedEntries.Add($entryObj)
        if ($null -ne $statusVal) {
            $reportEntryMap[$entryKey] = $entryObj
        }

        foreach ($field in @('Read', 'Result', 'Evidence', 'Next', 'Ownership')) {
            if ($body -notmatch ("(?m)^-\s+{0}:" -f $field)) {
                Add-Error ("report {0} #{1}: missing '- {2}:' field" -f $attempt, $entryNum, $field)
            }
        }
    }
}

$notifiedEntry = $null
if (-not [string]::IsNullOrWhiteSpace($Notification)) {
    $statusAlternation = ($script:ValidStatuses -join '|')
    $notifPattern = '^(\S+)\s+(A\d+)\s+(R\d+)\s+#(\d+)\s+(' + $statusAlternation + ')\s+(.+)$'
    if ($Notification.Trim() -notmatch $notifPattern) {
        Add-Error ("Invalid notification format: '{0}'" -f $Notification.Trim())
    }
    else {
        $nTaskId = $Matches[1]
        $nAttempt = $Matches[2]
        $nRev = $Matches[3]
        $nNum = [int]$Matches[4]
        $nStatus = $Matches[5]
        $nPathRaw = $Matches[6].Trim()
        if ($null -ne $taskIdFromHeading -and $nTaskId -cne $taskIdFromHeading) {
            Add-Error ("Notification task ID '{0}' does not match task.md ID '{1}'" -f $nTaskId, $taskIdFromHeading)
        }
        elseif (-not $reportExists) {
            Add-Error ("Notification target report file does not exist: '{0}'" -f $effectiveReportPath)
        }
        else {
            $nPathResolved = ''
            try {
                $nPathResolved = Resolve-CallerPath -PathText $nPathRaw
            }
            catch {
                $nPathResolved = $nPathRaw
            }
            if (-not $nPathResolved.Equals($effectiveReportPath, [StringComparison]::OrdinalIgnoreCase)) {
                Add-Error ("Notification report path '{0}' does not match expected report path '{1}'" -f $nPathRaw, $effectiveReportPath)
            }
            else {
                $nKey = "{0}|{1}|#{2}" -f $nAttempt, $nRev, $nNum
                if (-not $reportEntryMap.ContainsKey($nKey)) {
                    Add-Error ("Notification entry '{0} {1} #{2}' not found in report" -f $nAttempt, $nRev, $nNum)
                }
                else {
                    $foundEntry = $reportEntryMap[$nKey]
                    if ($foundEntry.status -cne $nStatus) {
                        Add-Error ("Notification status '{0}' does not match report status '{1}' for {2} {3} #{4}" -f $nStatus, $foundEntry.status, $nAttempt, $nRev, $nNum)
                    }
                    else {
                        $notifiedEntry = $foundEntry
                    }
                }
            }
        }
    }
}

if ($CheckAccept) {
    if ($WriteOwnership -eq 'fenced') {
        Add-Error "Cannot accept write attempt while write_ownership is 'fenced' (must be 'released'; fenced != released)"
    }
    elseif ($WriteOwnership -notin @('released', 'readonly')) {
        $shown = if ($WriteOwnership) { $WriteOwnership } else { '<empty>' }
        Add-Error ("Cannot accept attempt while write_ownership is '{0}' (must be 'released' or 'readonly')" -f $shown)
    }

    if ($DeliveryOutcome -ne 'confirmed') {
        $shownDeliv = if ($DeliveryOutcome) { $DeliveryOutcome } else { '<empty>' }
        Add-Error ("Cannot accept attempt while delivery outcome is '{0}' (must be 'confirmed')" -f $shownDeliv)
    }

    if ($WriteOwnership -ceq 'released' -and $null -eq $taskAttempt) {
        Add-Error "Cannot accept write attempt: task.md missing active '- attempt: A<n>' line"
    }

    if ($LeadRecordedReply) {
        if ($WriteOwnership -cne 'readonly') {
            Add-Error "-LeadRecordedReply is only allowed when -WriteOwnership is 'readonly'"
        }
    }
    elseif (-not $reportExists) {
        Add-Error ("Cannot accept attempt: report file does not exist '{0}'" -f $effectiveReportPath)
    }
    elseif ($parsedEntries.Count -eq 0) {
        Add-Error ("Cannot accept attempt: report file contains no valid entries '{0}'" -f $effectiveReportPath)
    }
    else {
        $targetEntry = if ($null -ne $notifiedEntry) {
            $notifiedEntry
        }
        elseif ([string]::IsNullOrWhiteSpace($Notification)) {
            $parsedEntries[$parsedEntries.Count - 1]
        }
        else {
            $null
        }
        if ($null -ne $targetEntry) {
            if ($targetEntry.status -cne 'done') {
                Add-Error ("Cannot accept attempt: target entry {0} {1} #{2} has status '{3}' (must be 'done')" -f $targetEntry.attempt, $targetEntry.revision, $targetEntry.entryNum, $targetEntry.status)
            }
            if ($null -ne $taskAttempt -and $targetEntry.attempt -cne $taskAttempt) {
                Add-Error ("Cannot accept attempt: target entry attempt '{0}' does not match active task.md attempt '{1}'" -f $targetEntry.attempt, $taskAttempt)
            }
            if ($null -ne $taskRevision -and $targetEntry.revision -cne $taskRevision) {
                Add-Error ("Cannot accept attempt: target entry revision '{0}' does not match active task.md revision '{1}'" -f $targetEntry.revision, $taskRevision)
            }
            if ($WriteOwnership -ceq 'released' -and $targetEntry.ownership -match '\b(still writing|active)\b') {
                Add-Error ("Cannot accept released attempt: target entry {0} {1} #{2} Ownership says '{3}'" -f $targetEntry.attempt, $targetEntry.revision, $targetEntry.entryNum, $targetEntry.ownership)
            }
        }
    }
}

$ok = ($script:Errors.Count -eq 0)
if ($Json) {
    Write-Output (([ordered]@{
        ok       = $ok
        task_dir = $taskDirFull
        task_id  = $taskIdFromHeading
        report   = $effectiveReportPath
        errors   = @($script:Errors)
    }) | ConvertTo-Json -Compress)
}
else {
    if ($ok) {
        Write-Host ("[PASS] task state valid: {0}" -f $taskDirFull)
    }
    else {
        foreach ($err in $script:Errors) {
            Write-Host ("[FAIL] {0}" -f $err)
        }
    }
}

if (-not $ok) {
    exit 1
}
exit 0
