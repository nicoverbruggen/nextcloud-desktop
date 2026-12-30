#!/bin/bash
# SPDX-FileCopyrightText: 2026 Syncer contributors
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail

renderer=${1:?Pass the path to the configured syncer-render-icon executable}
root=$(cd "$(dirname "$0")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Use a fresh directory so cached PNGs cannot mask conversion failures.
for svg in "$root/theme/colored/Syncer-icon.svg" "$root/theme/"{colored,black,white}/state-*.svg; do
    "$renderer" -w 32 -h 32 "$svg" -o "$tmp/output icon.png"
    python3 - "$tmp/output icon.png" <<'PY'
from pathlib import Path
import struct
import sys
png = Path(sys.argv[1]).read_bytes()
assert png.startswith(b'\x89PNG\r\n\x1a\n')
assert struct.unpack('>II', png[16:24]) == (32, 32)
PY
    mv "$tmp/output icon.png" "$tmp/checked.png"
done
if "$renderer" -w 32 -h 32 "$tmp/missing.svg" -o "$tmp/bad.png"; then
    exit 1
fi
test ! -e "$tmp/bad.png"
