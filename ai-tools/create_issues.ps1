$env:Path += ";C:\Program Files\GitHub CLI"

$phaseMap = @{
    "01-phase-1-core-gameplay"               = "Phase 1: Core Gameplay"
    "02-phase-2-two-zone-polish"             = "Phase 2: Two-Zone Polish"
    "03-phase-3-audio-upload-autcharting"    = "Phase 3: Audio Upload & Auto-Charting"
    "04-phase-4-beatmap-editor"              = "Phase 4: Beatmap Editor"
    "05-phase-5-menu-system-persistence"     = "Phase 5: Menu System & Persistence"
    "06-phase-6-cat-theme-polish"            = "Phase 6: Cat Theme & Polish"
}

$baseDir = "D:\Projects\MusicMahem\docs"
$successCount = 0
$failCount = 0

foreach ($phaseDir in (Get-ChildItem -Directory "$baseDir")) {
    $phaseKey = $phaseDir.Name
    $milestone = $phaseMap[$phaseKey]

    if (-not $milestone) {
        Write-Host "Skipping unknown phase: $phaseKey"
        continue
    }

    # Extract label from phase key
    $match = [regex]::Match($phaseKey, "phase-(\d)")
    $label = if ($match.Success) { "phase-$($match.Groups[1].Value)" } else { "phase-1" }

    foreach ($taskFile in (Get-ChildItem -File "$baseDir\$phaseKey" -Filter "task-*.md")) {
        $content = Get-Content $taskFile.FullName -Raw

        # Extract title from "# Task N - Title" (em dash)
        $taskName = ""
        $taskMatches = [regex]::Matches($content, "^# Task \d+ - (.+)", "Multiline")
        if ($taskMatches.Count -gt 0) {
            $taskName = $taskMatches[0].Groups[1].Value.Trim()
        }

        # Extract summary
        $summaryMatch = [regex]::Match($content, '(?s)## Summary\s*\n(.*?)(?=\n##)')
        $summary = if ($summaryMatch.Success) { $summaryMatch.Groups[1].Value.Trim() -replace '\r?\n', ' ' } else { "" }

        # Extract acceptance criteria
        $acLines = [regex]::Matches($content, '- \[[ x]\] (.+)')
        $ac = ""
        foreach ($acm in $acLines) {
            $ac += "  - [ ] " + $acm.Groups[1].Value.Trim() + "`r`n"
        }

        $title = "[$phaseKey] $taskName"

        $body = "## Summary`r`n"
        $body += "$summary`r`n`r`n"
        $body += "## Acceptance Criteria`r`n"
        $body += "$ac`r`n"
        $body += "## Source`r`n"
        $body += "Task doc: `docs/$phaseKey/$($taskFile.Name)`"

        try {
            $result = gh issue create --repo sidu7/MusicMahem --title $title --body $body --label $label --milestone $milestone 2>&1
            if ($result -match "created") {
                Write-Host "[OK] $title"
                $successCount++
            } else {
                Write-Host "[WARN] $title - $result"
                $failCount++
            }
        } catch {
            Write-Host "[FAIL] $title - $($_.Exception.Message)"
            $failCount++
        }
    }
}

Write-Host "`n--- Bulk creation complete: $successCount created, $failCount failed ---"
