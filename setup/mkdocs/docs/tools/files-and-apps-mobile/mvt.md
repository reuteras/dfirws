# mvt

**Category:** Files and apps / Mobile

**Homepage:** <https://github.com/mvt-project/mvt>

**Vendor:** Amnesty International Security Lab

**License:** [MVT License 1.1](https://github.com/mvt-project/mvt/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**Tags:** mobile-forensics, android, ioc-scanner, forensics, cli

**Python:** 3.11

Mobile Verification Toolkit from Amnesty International finds traces of spyware in iPhone and Android backups, file system dumps, sysdiagnose archives and bug reports.

## Tips
The indicator files are downloaded when dfirws is updated and work offline. Use --disable-update-check and --disable-indicator-update-check before the command in the offline sandbox. Decrypt an encrypted iPhone backup with mvt-ios decrypt-backup first. Results are saved as JSON with -o, and matches are in the files that end with _detected.json.

## Usage
mvt-ios check-backup -o <output folder> <backup folder>. For Android: mvt-android check-androidqf, check-backup or check-bugreport.

## Sample Commands
- `mvt-ios --disable-update-check --disable-indicator-update-check check-backup -o mvt-output backup`
- `mvt-android --disable-update-check --disable-indicator-update-check check-bugreport -o mvt-output bugreport.zip`
