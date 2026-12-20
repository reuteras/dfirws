# DFIRWS Windows Sandbox smoke test

Run this after updating DFIRWS on a Windows host. Use the profile you plan to test with Explorer actions enabled and Zimmerman tools included for the EvtxECmd and Timeline Explorer checks.

## Set up

1. From the updated checkout on the host, run the usual update. To refresh the full tool cache and run automated verification together, use `./downloadFiles.ps1 -AllTools -VerifyOnSuccess`. Review `log/verify-summary.json` and `log/context-menu-results.csv`.
2. From the host checkout, run `Copy-Item ./scripts/New-WindowsSmokeFixture.ps1 ./readwrite/`. Launch the updated DFIRWS sandbox.
3. In the **sandbox** PowerShell terminal, run:

   ```powershell
   $fixture = & "$HOME/Desktop/readwrite/New-WindowsSmokeFixture.ps1"
   Invoke-Item -LiteralPath $fixture
   Get-Content -LiteralPath (Join-Path $fixture 'expected.json')
   ```

The fixture contains three text files with fixed SHA256 values, one event exported from the disposable sandbox's System log, and an invalid EVTX file. The event ID, record ID, and UTC timestamp for this run are in `expected.json`.

## Check the workflows

| Action | Pass condition |
| --- | --- |
| Right-click `Analyst's evidence [1]` and select **dfirws - Folder → Inventory → Triage folder**. | The run contains `inventory.csv`, `sha256.csv`, `duplicates.csv`, and `run.json`. Inventory and SHA256 have three data rows. The two duplicate rows have the same digest, and each filename, size, and hash agrees with `expected.json`. |
| On the valid EVTX, run **evtx_dump (JSONL to readwrite)**. | `events.jsonl` contains one event with the reference ID, record ID, and UTC time. `run.json` says `Completed`. |
| On the same EVTX, run **EvtxECmd (Open in Timeline Explorer)**. | Timeline Explorer opens the generated `events.csv` with one row and the expected event ID and time. The CSV and `export.log` are linked from the case index. |
| On the invalid EVTX, run the JSONL or CSV export. | The run says `Failed` and the log describes the failure. |
| Run `findtool -Path (Join-Path $fixture "Analyst's System event.evtx")`. | The matching EVTX actions are listed. |
| Run `Add-CaseRunNote.ps1 -Run '<absolute path of a completed run>' -Note 'Smoke test reviewed'` and then `Open-CaseResults.ps1`. | The triage, JSONL, CSV, and failed runs appear. Report and log links open, and the dated note appears. |
| Close and reopen DFIRWS, then rerun `Open-CaseResults.ps1`. | The same reports and note remain available through the mapped `readwrite` directory. |

Record the DFIRWS commit, Windows build, profile, and any failing row in [issue #562](https://github.com/reuteras/dfirws/issues/562). Include the affected run's `run.json` and relevant log lines.
