#!/bin/bash
# SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd -P)
script="$root/make-syncer.sh"
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
cd "$temp"
"$script" --help | grep -q 'Syncer.app'
if "$script" one two; then exit 1; fi

# Never overwrite an existing installation or follow an output symlink.
out="$temp/output folder"
mkdir -p "$out/Syncer.app"
touch "$out/Syncer.app/keep"
if "$script" "$out"; then exit 1; fi
test -f "$out/Syncer.app/keep"
mv "$out/Syncer.app" "$out/original"
ln -s missing "$out/Syncer.app"
if "$script" "$out"; then exit 1; fi
test -L "$out/Syncer.app"
