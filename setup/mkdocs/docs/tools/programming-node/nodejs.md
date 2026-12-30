# NodeJS

**Category:** Programming / Node

**Homepage:** <https://nodejs.org/>

**Vendor:** Cisco-Talos

**License:** [GPL-2.0](https://github.com/nodejs/node/blob/main/LICENSE)

**Source:** Installer

**Profiles:** Full, Basic

**File Extensions:** `.js`

**Tags:** javascript, nodejs

**Install in the sandbox:** `dfirws-install.ps1 -Node`

Node.js is a JavaScript runtime built on Chrome's V8 JavaScript engine.

## Tips
Node.js is not on PATH by default; install it on demand with dfirws-install.ps1 -Node. The npm tools built in the Node sandbox (box-js, synchrony, jsdom, marp) live under C:\Tools\node and have their own wrappers.

## Usage
Node.js is used for building server-side applications, command-line tools, and for running JavaScript code outside of a web browser.

## Sample Commands
- `node -v`
- `npm init -y`
- `npm install express`
