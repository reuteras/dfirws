# EVTX golden-image baselines

Use one database per golden image. Capture comparable, complete sets of EVTX exports from a known-good installation and its candidate update. Keep the original EVTX files for investigation. Use DFIRWS with its default Python environment, evtx_dump, and Hayabusa available. To test the whole workflow, follow the [offline test checklist](#offline-test-checklist).

If somebody else maintains the baselines, you only need [Use a shared baseline](#use-a-shared-baseline).

## Plan the baselines

- **Make one baseline for each image and role,** such as `win11-25h2-office`, `win11-25h2-admin` and `server2025-web`. The programs and accounts differ between them.
- **Put all common hardware models in the same baseline,** with a clean capture from each. Otherwise drivers for the other models are reported as new. The downside is that a driver that is normal on one model is then also hidden on the others.
- **One person or team owns the baselines,** and is the only one who changes the published files.
- **Keep the captures.** They are needed to make the baseline again after an update of Hayabusa.

Update a baseline after a new image version, a new hardware model, a changed Sysmon version or configuration, or when the summary says that the Hayabusa rules are not the same. Compare a known-clean host now and then. If its summary is not nearly empty, add the capture after a review.

## Add Sysmon to the golden image

Sysmon records process starts, network connections and other events that the standard logs leave out, and many Hayabusa rules need it. `Sysmon64.exe` and a configuration are in the DFIRWS folder on the workstation: `mount\Tools\sysinternals\Sysmon64.exe` and `downloads\sysmonconfig-export.xml` (SwiftOnSecurity). Copy both to the golden-image machine and run in an **elevated** terminal:

```powershell
.\Sysmon64.exe -accepteula -i .\sysmonconfig-export.xml
wevtutil.exe sl Microsoft-Windows-Sysmon/Operational /ms:268435456  # 256 MB, so that old events are kept longer
.\Sysmon64.exe -c                                                   # Shows the active configuration
```

- Use the same Sysmon version and configuration for all captures of an image, and on the hosts you compare with it. Other settings give differences that are not caused by the host.
- Write down the version, and the SHA256 of the configuration. After a change of either, make a new capture, and compare and promote it.
- Without Sysmon on a host, `coverage.json` lists its channel under `BaselineChannelsNotObserved`. That is a gap, not a clean result.
- In a baseline without Sysmon, all Sysmon events are new. Install it before the first capture.

## Capture the event logs

Use `Export-HostEvtx.ps1` in `resources\contrib\evtx`. The sync scripts copy it to the air-gapped network. Run it on a Windows computer in the network, not in the sandbox, which has no network. It collects System, Application, Security and Sysmon, or the channels in `-Channel`. A log that cannot be collected is an error, so that a gap is not missed.

Collect the same channels for every capture. Set the start time to just before the workload, in UTC, and use a new folder for each capture. Hosts that belong to the same capture can share a folder, also when you collect them one at a time.

| Where the logs are | Command |
| --- | --- |
| This computer (elevated terminal) | `.\Export-HostEvtx.ps1 C:\golden-A -StartUtc '2027-01-02T08:00:00Z'` |
| Remote hosts, with PowerShell remoting (WinRM) | Add `-ComputerName host01, host02` |
| Remote hosts, as a file copy from `\\host\C$` (SMB) | Add `-ComputerName host01, host02 -Method FileCopy` |
| A mounted disk, or files that somebody else has copied | Add `-ComputerName host01 -Method FileCopy -LogDirectory <folder>` |

The account must be administrator on the remote hosts. Use `-Credential (Get-Credential)` for another account. If scripts are blocked, start it with `powershell.exe -ExecutionPolicy Bypass -File .\Export-HostEvtx.ps1 ...`.

Use the export when you can. **A file copy of a running host can miss the newest events**, because Windows writes them to disk later. Wait a few minutes after the workload, or shut the host down and copy from its disk. Without `-StartUtc`, a file copy also has all older events in the log, which makes counts hard to compare.

The result folder has the logs in `evtx\<host>`, together with `collection.json`, which has the method, time, SHA256 and errors. With `FileCopy` and `-StartUtc`, the unchanged files are kept in `original\<host>`. An export also saves the Windows version and hardware model, which a file copy cannot read. Give only the `evtx` folder to `Invoke-EvtxBaseline.ps1`, or events are counted twice. All hosts under it are counted as one capture. To compare one host, use `evtx\<host>`.

If the folder already has logs from a host, the script asks before it collects anything:

- **Update** replaces the logs that are collected now and keeps the others. Use it to collect again, or to add a log with `-Channel`.
- **New version** moves the earlier logs to `previous\<host>\<time>`, outside `evtx`, and saves the new ones.
- **Skip** leaves the host as it is.

Use `-IfExists Update`, `NewVersion` or `Skip` to answer in advance, for example in a scheduled task. Earlier logs are kept when new ones cannot be collected.

Copy the folder to `readonly` in the DFIRWS folder on the workstation (`$HOME\dfirws\readonly` with the sync scripts). The sandbox shows it in `Desktop\readonly`.

## Compare and promote

In the sandbox PowerShell terminal:

```powershell
$in = "$HOME\Desktop\readonly"
Invoke-EvtxBaseline.ps1 Create "$in\golden-A\evtx"
Invoke-EvtxBaseline.ps1 Compare "$in\golden-B\evtx"
Open-CaseResults.ps1
Invoke-EvtxBaseline.ps1 Promote '<candidate ID>' -Against '<baseline ID>'
Invoke-EvtxBaseline.ps1 History
```

Compare prints both IDs and what is new. Review the report before promoting.

### Read the result

Open `summary.html` first. It is the first link in the case index, and shows only what the baseline does not have:

- **Gaps and limits:** logs that are missing from the new capture, and what could not be compared. It also says when the Windows version or hardware model of a host is not in the baseline. Read this first, because an empty page does not prove that a host is clean.
- **New findings:** Hayabusa rules of level medium or higher that never matched in the baseline, the most severe first.
- **New event types:** with a description when Hayabusa has one.
- **New programs, services, tasks and accounts:** values that are new although the event ID is common. It is collapsed, because normal software also shows up here.

Personal accounts, a letter and seven digits such as `u1234567`, are compared only by type, which is the letter. A baseline cannot know the users of all hosts. The gaps section lists the personal accounts on the host, so check that they are expected.

Each row has the file and record number of its first event. Open the file in FullEventLogView, or use the command at the end of the page. For sorting and filtering, open the CSV files in Timeline Explorer from the right-click menu:

| File | Contents |
| --- | --- |
| `findings.csv` | Every finding. `BaselineCount` is 0 for new ones, and empty when Hayabusa or its rules have changed. |
| `event-diff.csv` | Counts for all event types |
| `new-values.csv` | The new programs, services, tasks and accounts. `ComparedAs` shows the text that was compared. |
| `rule-diff.csv` | Counts for all Hayabusa rules |
| `coverage.json` | Logs, source files and tool versions |

The values come from these events. Other settings on the host decide if they are logged:

| Value | Events |
| --- | --- |
| Program | Sysmon 1, Security 4688 |
| Service, with its path | System 7045, Security 4697 |
| Scheduled task, with its command | Security 4698 and 4702. `Microsoft-Windows-TaskScheduler/Operational` 106 and 140 only have the name, and must be added with `-Channel`. |
| Account | Security 4624 (logon) and 4720 (created) |

User names in paths, versions, GUIDs, SIDs and long hexadecimal names are ignored in the comparison, or normal software would be new on every host. A program with the same path as in the baseline is therefore not shown, even if the file is another one.

### Use several captures as the baseline

One short capture misses normal events that happen rarely. A baseline from several captures, for example after a restart, during updates and on different days, gives fewer false results:

```powershell
Invoke-EvtxBaseline.ps1 Create "$in\golden-A\evtx", "$in\golden-B\evtx", "$in\golden-C\evtx"
```

Add one more later, after you have compared and reviewed it. `Add` keeps the earlier captures, and `Promote` replaces them:

```powershell
Invoke-EvtxBaseline.ps1 Add '<candidate ID>' -Against '<baseline ID>'
```

**Add only captures that you know are clean.** Everything in the baseline is hidden from the summary. Counts for the baseline are the highest in one capture.

After an update of Hayabusa or its rules, the summary says that the rules are not the same. Compare each of the baseline's own captures again and `Add` it, which replaces its earlier analysis, or create a new database from them. Do the same with a baseline from an earlier DFIRWS version, which has no programs, services, tasks or accounts.

### How it works

The CSV files list event counts and coverage by channel, provider, and event ID, plus Hayabusa rule counts and every candidate finding. A finding seen in the golden image remains visible there. Raw counts depend on the collection window. A channel with no observed events has unknown coverage, and the report cannot tell whether it was cleared, disabled, or simply absent. Include each evidence file once and avoid exports with overlapping event coverage.

DFIRWS reuses evtx_dump summaries for byte-identical EVTX files and reuses a complete Hayabusa scan for identical capture contents and analysis settings. Hayabusa scans the complete capture when inputs or settings change, so rules that correlate events across files see the entire capture. `-Rules <directory>` selects another local rules directory. Rule comparisons are marked when settings differ. The report records the tool, rule, and configuration hashes. It preserves prior local promotions and rejects promotion if the active baseline changed since comparison.

## Publish inside the air-gapped network

1. On the machine maintaining the golden image, promote the reviewed capture and export just that baseline, with all captures in it:

   ```powershell
   Invoke-EvtxBaseline.ps1 Publish "$HOME\Desktop\readwrite\evtx-baseline.sqlite3.publish" -Description 'Office image 25H2, owner: <team>'
   ```

   Use a new destination for each publication. The command creates a fresh SQLite database containing the captures of the active baseline and their findings. Unpromoted candidates and prior snapshots stay in the working database. The published file leaves out command lines, details of events and findings, computer names, IP addresses, record numbers and file names. Commands of services and scheduled tasks are stored as a hash. The working database keeps everything.

   Personal accounts (a letter and seven digits) are numbered in the order they are found, and the accounts of one person get the same number: `u1234567` and `a1234567` become `u0000001` and `a0000001`. The numbers can change the next time you publish, and the list is not saved.

   The file is still internal. It has domain names, other account names, and names and paths of programs, services and tasks, and it shows what the summary hides. Your description is saved as you write it. Let only the owner write to `golden-images`, and write down the SHA256 of the file.

2. On the **internal file share**, place the published file at `dfirws\enrichment\golden-images\<image-name>\evtx-baseline.sqlite3` under the distribution root. Choose letters, digits, hyphens, and underscores for the image name. To distribute approved source EVTX exports for later rescanning, keep them in a versioned `captures\<revision>` folder beside the database. Publish only curated golden data to this mirrored directory. The [USB import](../resources/contrib/sync/README.md) excludes this subtree from copying and deletion. Workstation sync pulls the internally maintained copy, and the sandbox sees it through its read-only enrichment mapping.

3. After the workstation sync, compare in the sandbox:

   ```powershell
   Invoke-EvtxBaseline.ps1 Compare "$HOME\Desktop\readonly\investigation\evtx\host01" -GoldenName 'win11-standard'
   ```

   DFIRWS creates a local working copy for each published revision and writes the comparison under `Desktop\readwrite`. Refresh the case index to open its reports. Local captures, comparisons, and notes stay in `readwrite`.

## Use a shared baseline

1. Run `dfirws.ps1` on the workstation to get the latest baselines, and start the sandbox.
2. Find the baseline for the image and role of the host. The list shows description, Windows versions, hardware models and date:

   ```powershell
   Invoke-EvtxBaseline.ps1 List
   ```

3. Compare the logs, and open `summary.html` from the case index:

   ```powershell
   Invoke-EvtxBaseline.ps1 Compare "$HOME\Desktop\readonly\host01\evtx" -GoldenName win11-25h2-office
   Open-CaseResults.ps1
   ```

4. Read the gaps first. If the Windows version or hardware model is not in the baseline, new drivers, services and programs are expected. Ask the owner to add a clean capture from such a computer.
5. Report what is normal but shows up every time to the owner. Do not add it yourself: your copy is local, and a capture from a host under investigation must never be in a baseline.

Find the Windows version and hardware model of a host in `collection.json`, or in Registry Explorer: `Microsoft\Windows NT\CurrentVersion` in the SOFTWARE hive and `ControlSet001\Control\SystemInformation` in the SYSTEM hive. Baselines and captures from earlier versions do not have them. Collect again with an export to record them.

## Offline test checklist

Everything here runs inside the air-gapped network. Use a disposable clone of the golden image, and a test name (`win11-test`) that no real baseline uses. Keep EVTX files, databases and findings inside the network.

Write down the DFIRWS version or sync date, the Windows build, the Hayabusa version, the exported channels, both capture IDs and the text of any error.

### 1. Make two captures

- [ ] Start the clone and install Sysmon as described in [Add Sysmon to the golden image](#add-sysmon-to-the-golden-image).
- [ ] Let it settle, run a short typical workload and export it to `golden-A` as described in [Capture the event logs](#capture-the-event-logs).
- [ ] Install a real image update. Repeat the same workload over about the same length of time, and add one known event from an elevated terminal:

  ```powershell
  eventcreate.exe /L APPLICATION /T INFORMATION /ID 900 /SO DfirwsBaselineTest /D "Baseline test"
  ```

- [ ] Export the same channels to `golden-B`, with the start time of this second capture.
- [ ] Collect the second capture again from another computer, once with `-ComputerName` and once with `-ComputerName` and `-Method FileCopy`, with the same start time. Both finish without errors, or `collection.json` says why. Compare the number of events in the files. Fewer in the file copy are events that were not on disk yet.

  ```powershell
  Get-ChildItem <capture>\evtx -Recurse -Filter *.evtx |
      Select-Object Name, @{ Name = 'Events'; Expression = { @(Get-WinEvent -Path $_.FullName -ErrorAction SilentlyContinue).Count } }
  ```

- [ ] Copy the folders to `readonly` on the workstation and start the sandbox.

### 2. Compare and promote

Use a separate test database, so that a real working database is not changed:

```powershell
$in = "$HOME\Desktop\readonly"
$out = "$HOME\Desktop\readwrite"
$db = "$out\baseline-test.sqlite3"
Invoke-EvtxBaseline.ps1 Create "$in\golden-A\evtx" -Database $db
Invoke-EvtxBaseline.ps1 Compare "$in\golden-B\evtx" -Database $db
Open-CaseResults.ps1
```

- [ ] `summary.html` is the first link in the case index. It lists `DfirwsBaselineTest` under the new event types.
- [ ] `event-diff.csv` has a row for `Application`, `DfirwsBaselineTest`, `900` with baseline count 0, candidate count 1 and change `New`.
- [ ] The candidate time in that row is in UTC and matches the event in the file:

  ```powershell
  Get-WinEvent -Path "$in\golden-B\evtx\<host>\Application.evtx" | Where-Object ProviderName -eq 'DfirwsBaselineTest' |
      ForEach-Object { $_.TimeCreated.ToUniversalTime().ToString('o') }
  ```

- [ ] `coverage.json` lists all exported channels that had events, including Security and Sysmon.
- [ ] `findings.csv` has the Hayabusa findings for B. Findings that were also in A are still there, with their `BaselineCount`. Without any findings in A, write down that this was not tested.
- [ ] The case index is readable and its links open.
- [ ] Run the same `Compare` again. The candidate ID is the same.
- [ ] Compare a copy of B without one channel. `coverage.json` lists `Application` under `BaselineChannelsNotObserved`. Do not promote this candidate.

  ```powershell
  Copy-Item "$in\golden-B\evtx" "$out\golden-B-incomplete" -Recurse
  Remove-Item "$out\golden-B-incomplete\<host>\Application.evtx"
  Invoke-EvtxBaseline.ps1 Compare "$out\golden-B-incomplete" -Database $db
  ```

- [ ] Promote B with the IDs from the first comparison. `History` lists B first, then A.

  ```powershell
  Invoke-EvtxBaseline.ps1 Promote '<B candidate ID>' -Against '<A baseline ID>' -Database $db
  Invoke-EvtxBaseline.ps1 History -Database $db
  ```

- [ ] Create a baseline from both captures in another database. `History` says `2 capture(s)`, and a comparison with B shows nothing new.

  ```powershell
  Invoke-EvtxBaseline.ps1 Create "$in\golden-A\evtx", "$in\golden-B\evtx" -Database "$out\baseline-test2.sqlite3"
  Invoke-EvtxBaseline.ps1 History -Database "$out\baseline-test2.sqlite3"
  Invoke-EvtxBaseline.ps1 Compare "$in\golden-B\evtx" -Database "$out\baseline-test2.sqlite3"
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
  Invoke-EvtxBaseline.ps1 Compare "$HOME\Desktop\readonly\<capture>\evtx" -GoldenName 'win11-test'
  ```

- [ ] The SHA256 of the baseline on the share is still unchanged.

### 4. Clean up

- [ ] Remove `win11-test` from `golden-images` on the share, and delete the test captures, `baseline-test.sqlite3`, `baseline-test2.sqlite3`, `win11-test.sqlite3`, `golden-win11-test-*.sqlite3`, `golden-B-incomplete` and the `evtx-comparison-*` folders from this test.
