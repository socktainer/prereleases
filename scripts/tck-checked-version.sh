#!/usr/bin/env bash
# Prints the API version a TCK result file was checked at (the first line's checkedApiVersion).
# Usage: scripts/tck-checked-version.sh .build/tck/reference.jsonl
set -euo pipefail

head -n 1 "$1" | sed -n 's/.*"checkedApiVersion":"\([0-9.]*\)".*/\1/p'
