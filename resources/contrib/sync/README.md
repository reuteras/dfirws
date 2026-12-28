# User Manual for sync scripts

This folder contains a set of PowerShell scripts designed to synchronize, install, and run the DFIRWS tools in a Windows Sandbox environment. This user manual provides a brief overview of each script and instructions for using them.

## sync_to_usb.ps1

This script synchronizes files from the workspace directory (*$HOME\Documents\workspace\dfirws*) to a USB drive. It compresses the *downloads*, *mount*, and *setup* directories into a ZIP file, copies the compressed file to the USB drive, and then syncs the directories, *docs* and required files to the USB drive.

Usage: Run **sync_to_usb.ps1** from the USB drive in PowerShell to sync files to the USB drive.

At start the script compares the sync scripts next to it and in a *sync* folder beside it with *resources\contrib\sync* in the workspace. Copies that differ are replaced, and if **sync_to_usb.ps1** itself was replaced it restarts with the same arguments. Changes made directly to the scripts on the USB drive are overwritten. Scripts that are missing on the drive are not added. An older copy without this check must be replaced by hand once.

Set `$SYNC_UV_CACHE = $false` in *dfirws-config.ps1* to skip the uv cache (*mount\venv\cache*). The installed Python tools do not need it, it is only used for offline `uv pip install` in the analysis sandbox. When disabled, an earlier copy of the cache on the USB drive is removed and the other scripts remove it downstream on their next sync.

## sync_from_usb.ps1

This script copies files from the USB drive to an internal file server.

Usage: Run **sync_from_usb.ps1** in PowerShell to sync files from the USB drive to the internal file server. Run it from the folder where you would like to share the files from.

## dfirws.ps1

This script will install or update DFIRWS tools on the user's computer and starts the Windows Sandbox. It updates the *downloads*, *mount*, *setup*, *docs*, and other required files from the internal file server. **sync_from_usb.ps1** does not update **dfirws.ps1** on the file server, so copy a new version there by hand when it has changed. If the *dfirws.wsb* file does not exist, it runs **createSandboxConfig.ps1** to create the Windows Sandbox configuration file. Finally, it starts the Windows Sandbox if it's not already running.

Usage: Run **dfirws.ps1** in PowerShell to update the DFIRWS tools and start the Windows Sandbox.

## Golden-image EVTX baselines

Publish approved baselines directly to `dfirws\enrichment\golden-images\<image-name>\evtx-baseline.sqlite3` on the internal file share. The USB export excludes this subtree from the directory copy and ZIP. The USB import excludes it from both the copy and mirror deletion, so the air-gapped team can maintain the share's copy. Workstations continue to mirror it from the internal share. The sandbox reads it through the enrichment mapping and makes a working copy in `Desktop\readwrite` for comparisons. See [EVTX golden-image baselines](../../../docs/evtx-baselines.md) for publication, use and an offline test checklist.

The guide is synced to `docs`, and the script that collects event logs from hosts to `resources\contrib\evtx`.
