#!/usr/bin/env python
"""Print a property list (binary or XML) as JSON. Dates are UTC, data is Base64."""

import base64
import datetime
import json
import plistlib
import sys


def convert(value):
    """Return a JSON-compatible value for the plist types that JSON lacks."""
    if isinstance(value, bytes):
        return base64.b64encode(value).decode("ascii")
    if isinstance(value, datetime.datetime):
        return value.isoformat() + "Z"
    if isinstance(value, plistlib.UID):
        return {"CF$UID": value.data}
    raise TypeError(f"Unexpected plist type {type(value).__name__}")


def main():
    """Read the file given on the command line."""
    if len(sys.argv) != 2:
        print("Usage: plist2json.py <file.plist>", file=sys.stderr)
        return 2
    try:
        with open(sys.argv[1], "rb") as plist_file:
            data = plistlib.load(plist_file)
        # ASCII output: names from the evidence cannot send terminal escape sequences.
        print(json.dumps(data, default=convert, indent=2))
    except (OSError, ValueError, RecursionError, plistlib.InvalidFileException) as error:
        print(f"Could not read the property list: {error!a}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
