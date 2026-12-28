# EVTX golden-image baselines

Use one database per golden image. Capture comparable, complete sets of EVTX exports from a known-good installation and its candidate update. Keep the original EVTX files for investigation. Use DFIRWS with its default Python environment, evtx_dump, and Hayabusa available. To test the whole workflow, follow the [offline test checklist](#offline-test-checklist).

## Capture the event logs

In an **elevated** PowerShell terminal on the golden-image machine, export the same channels for every capture. The Security channel needs elevation. Set the start time to just before the workload, in UTC, and use a new folder for each capture.

```powershell
$destination = 'C:\golden-A'
$startUtc = '2027-01-02T08:00:00.000Z' # Replace with the start of this capture.
New-Item -ItemType Directory -Path $destination -ErrorAction Stop | Out-Null
$query = "*[System[TimeCreated[@SystemTime >= '$startUtc']]]"
foreach ($channel in 'System', 'Application', 'Security') {
    & wevtutil.exe epl $channel (Join-Path $destination "$channel.evtx") "/q:$query"
    if ($LASTEXITCODE -ne 0) { throw "Could not export $channel" }
}
```

Copy the folder to `readonly` in the DFIRWS folder on the workstation (`$HOME\dfirws\readonly` with the sync scripts). The sandbox shows it in `Desktop\readonly`.

## Compare and promote

In the sandbox PowerShell terminal:

```powershell
Invoke-EvtxBaseline.ps1 Create 'C:\Users\WDAGUtilityAccount\Desktop\readonly\golden-A'
Invoke-EvtxBaseline.ps1 Compare 'C:\Users\WDAGUtilityAccount\Desktop\readonly\golden-B'
Open-CaseResults.ps1
Invoke-EvtxBaseline.ps1 Promote '<candidate ID>' -Against '<baseline ID>'
Invoke-EvtxBaseline.ps1 History
```

Compare prints both IDs. Review the report before promoting. The report lists event counts and coverage by channel, provider, and event ID, plus Hayabusa rule counts and every candidate finding. A finding seen in the golden image remains visible. Raw counts depend on the collection window. A channel with no observed events has unknown coverage, and the report cannot tell whether it was cleared, disabled, or simply absent. Include each evidence file once and avoid exports with overlapping event coverage.

DFIRWS reuses evtx_dump summaries for byte-identical EVTX files and reuses a complete Hayabusa scan for identical capture contents and analysis settings. Hayabusa scans the complete capture when inputs or settings change, so rules that correlate events across files see the entire capture. `-Rules <directory>` selects another local rules directory. Rule comparisons are marked when settings differ. The report records the tool, rule, and configuration hashes. It preserves prior local promotions and rejects promotion if the active baseline changed since comparison.

## Publish inside the air-gapped network

1. On the machine maintaining the golden image, promote the reviewed capture and export just that baseline:

   ```powershell
   Invoke-EvtxBaseline.ps1 Publish "$HOME\Desktop\readwrite\evtx-baseline.sqlite3.publish"
   ```

   Use a new destination for each publication. The command creates a fresh SQLite database containing the active capture and its findings. Unpromoted candidates and prior snapshots stay in the working database. Published findings can still contain computer names and event details.

2. On the **internal file share**, place the published file at `dfirws\enrichment\golden-images\<image-name>\evtx-baseline.sqlite3` under the distribution root. Choose letters, digits, hyphens, and underscores for the image name. To distribute approved source EVTX exports for later rescanning, keep them in a versioned `captures\<revision>` folder beside the database. Publish only curated golden data to this mirrored directory. The [USB import](../resources/contrib/sync/README.md) excludes this subtree from copying and deletion. Workstation sync pulls the internally maintained copy, and the sandbox sees it through its read-only enrichment mapping.

3. After the workstation sync, compare in the sandbox:

   ```powershell
   Invoke-EvtxBaseline.ps1 Compare "$HOME\Desktop\readonly\investigation-evtx" -GoldenName 'win11-standard'
   ```

   DFIRWS creates a local working copy for each published revision and writes the comparison under `Desktop\readwrite`. Refresh the case index to open its reports. Local captures, comparisons, and notes stay in `readwrite`.

## Offline test checklist

Everything here runs inside the air-gapped network. Use a disposable clone of the golden image, and a test name (`win11-test`) that no real baseline uses. Keep EVTX files, databases and findings inside the network.

Write down the DFIRWS version or sync date, the Windows build, the Hayabusa version, the exported channels, both capture IDs and the text of any error.

### 1. Make two captures

- [ ] Start the clone, let it settle, run a short typical workload and export it to `golden-A` as described in [Capture the event logs](#capture-the-event-logs).
- [ ] Install a real image update. Repeat the same workload over about the same length of time, and add one known event from an elevated terminal:

  ```powershell
  eventcreate.exe /L APPLICATION /T INFORMATION /ID 900 /SO DfirwsBaselineTest /D "Baseline test"
  ```

- [ ] Export the same channels to `golden-B`, with the start time of this second capture.
- [ ] Copy both folders to `readonly` on the workstation and start the sandbox.

### 2. Compare and promote

Use a separate test database, so that a real working database is not changed:

```powershell
$in = "$HOME\Desktop\readonly"
$out = "$HOME\Desktop\readwrite"
$db = "$out\baseline-test.sqlite3"
Invoke-EvtxBaseline.ps1 Create "$in\golden-A" -Database $db
Invoke-EvtxBaseline.ps1 Compare "$in\golden-B" -Database $db
Open-CaseResults.ps1
```

- [ ] `event-diff.csv` has a row for `Application`, `DfirwsBaselineTest`, `900` with baseline count 0, candidate count 1 and change `New`.
- [ ] The candidate time in that row is in UTC and matches the event in the file:

  ```powershell
  Get-WinEvent -Path "$in\golden-B\Application.evtx" | Where-Object ProviderName -eq 'DfirwsBaselineTest' |
      ForEach-Object { $_.TimeCreated.ToUniversalTime().ToString('o') }
  ```

- [ ] `coverage.json` lists all exported channels that had events, including Security.
- [ ] `findings.csv` has the Hayabusa findings for B. Findings that were also in A are still there, with their `BaselineCount`. Without any findings in A, write down that this was not tested.
- [ ] The case index is readable and its links open.
- [ ] Run the same `Compare` again. The candidate ID is the same.
- [ ] Compare a copy of B without one channel. `coverage.json` lists `Application` under `BaselineChannelsNotObserved`. Do not promote this candidate.

  ```powershell
  Copy-Item "$in\golden-B" "$out\golden-B-incomplete" -Recurse
  Remove-Item "$out\golden-B-incomplete\Application.evtx"
  Invoke-EvtxBaseline.ps1 Compare "$out\golden-B-incomplete" -Database $db
  ```

- [ ] Promote B with the IDs from the first comparison. `History` lists B first, then A.

  ```powershell
  Invoke-EvtxBaseline.ps1 Promote '<B candidate ID>' -Against '<A baseline ID>' -Database $db
  Invoke-EvtxBaseline.ps1 History -Database $db
  ```

- [ ] Run the same `Promote` once more. It is rejected with `The active baseline changed`.

### 3. Publish and sync

- [ ] Publish B, and copy the file on the workstation from `readwrite` to `dfirws\enrichment\golden-images\win11-test\evtx-baseline.sqlite3` on the internal file share. Write down its SHA256 with `Get-FileHash`.

  ```powershell
  Invoke-EvtxBaseline.ps1 Publish "$out\win11-test.sqlite3" -Database $db
  ```

- [ ] **Before the USB import**, check that the copy of `sync_from_usb.ps1` you will run contains `golden-images`. Older versions delete all baselines on the share. Back up `golden-images` on the share if it holds real baselines.

  ```powershell
  Select-String -Path <path to sync_from_usb.ps1> -Pattern 'golden-images'
  ```

- [ ] Run the USB import. The SHA256 of the baseline on the share is unchanged.
- [ ] Close the sandbox and run `dfirws.ps1` on a workstation. In the new sandbox, `History` lists only B, and `Compare` against another capture from the image finishes and appears in the case index:

  ```powershell
  Invoke-EvtxBaseline.ps1 History -GoldenName 'win11-test'
  Invoke-EvtxBaseline.ps1 Compare "$HOME\Desktop\readonly\<capture>" -GoldenName 'win11-test'
  ```

- [ ] The SHA256 of the baseline on the share is still unchanged.

### 4. Clean up

- [ ] Remove `win11-test` from `golden-images` on the share, and delete the test captures, `baseline-test.sqlite3`, `win11-test.sqlite3`, `golden-win11-test-*.sqlite3`, `golden-B-incomplete` and the `evtx-comparison-*` folders from this test.
