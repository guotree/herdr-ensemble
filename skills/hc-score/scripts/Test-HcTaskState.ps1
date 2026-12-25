[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$TaskDir,
    [string]$ReportPath = '',
    [string]$Notification = '',
    [switch]$CheckAccept,
    [switch]$LeadRecordedReply,
    [ValidateSet('', 'active', 'fenced', 'released', 'readonly')][string]$WriteOwnership = '',
    [ValidateSet('', 'confirmed', 'not_delivered', 'unconfirmed')][string]$DeliveryOutcome = '',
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
