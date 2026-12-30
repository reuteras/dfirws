# OneDriveExplorer

**Category:** Forensics

**Homepage:** <https://github.com/Beercow/OneDriveExplorer>

**Vendor:** Beercow

**License:** [MIT](https://github.com/Beercow/OneDriveExplorer/blob/v2026.12.08/LICENSE)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.db`

**Tags:** forensics, artifact-extraction

Reconstructs the OneDrive folder tree from local sync artifacts.

## Tips
Import a collected SyncEngineDatabase.db in the GUI or use --SYNC_ENGINE in the CLI. Export to a writable case folder.

## Usage
OneDriveExplorer.exe --SYNC_ENGINE <SyncEngineDatabase.db> --csv --json --output-dir <case folder>

## Sample Commands
- `OneDriveExplorer.exe --SYNC_ENGINE SyncEngineDatabase.db --csv --output-dir output`
