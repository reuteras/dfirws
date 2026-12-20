# EVTX golden-image baselines

Use one database per golden image. Capture comparable, complete sets of EVTX exports from a known-good installation and its candidate update. Keep the original EVTX files for investigation. Use DFIRWS with its default Python environment, evtx_dump, and Hayabusa available.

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
