# h2database

**Category:** Files and apps / Database

**Homepage:** <https://h2database.com>

**Vendor:** h2database

**License:** [MPL-2.0 or EPL-1.0](https://github.com/h2database/h2database/blob/master/LICENSE.txt)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.h2.db`

**Tags:** database, java

H2 Database is an open source Java SQL database.

## Tips
Opens H2 database files found in Java applications. Start the console and connect with jdbc:h2:<path without .mv.db>; use DBeaver for a full GUI.

## Usage
java -cp C:\Tools\h2database\* org.h2.tools.Console

## Sample Commands
- `java -cp C:\Tools\h2database\* org.h2.tools.Console`
- `java -cp C:\Tools\h2database\* org.h2.tools.Shell -url jdbc:h2:C:/case/database -user sa -sql "SHOW TABLES"`
