# Offline release tool fixtures

- `onedrive/SyncEngineDatabase.db` is a synthetic OneDrive schema version 8 database with one scope, a Documents folder, and hello.txt. It contains no account or user data.
- `qelp/synthetic-esxi.tgz` contains a synthetic `var/log/hostd.log` with two records, a logon at 10:00 UTC and logoff at 10:01 UTC on 2026-12-19.

The offline `-Verify` run checks both fixtures when their tools are included in the release inventory. `-SkipFunctionalTests` skips execution. Output and process logs are kept in `log/application-fixtures-*` on the host.
