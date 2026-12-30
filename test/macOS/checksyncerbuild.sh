#!/bin/bash
# SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
# Modified by the Syncer project on 2026-12-30.
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd -P)
script="$root/make-syncer.sh"
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
cd "$temp"
"$script" --help | grep "Syncer.app" >/dev/null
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

# Exercise the installer entry point without building or touching Applications.
cp "$root/build.sh" "$temp/build.sh"
"$temp/build.sh" --help | grep -- "--debug" >/dev/null
if "$temp/build.sh" --unexpected; then exit 1; fi
if "$temp/build.sh" --debug --release; then exit 1; fi
for mode in --debug --release; do
    if "$script" "$mode" "$out"; then exit 1; fi
    test -L "$out/Syncer.app"
done

# Deliberately fail the build and require the wrapper to propagate the failure.
cat >"$temp/make-syncer.sh" <<'STUB'
#!/bin/bash
echo "$1" >mode
exit 42
STUB
chmod +x "$temp/make-syncer.sh"
check_mode() {
    local expected=$1 result=0
    shift
    "$temp/build.sh" "$@" || result=$?
    test "$result" = 42
    test "$(cat mode)" = "$expected"
}
check_mode --release
check_mode --debug --debug
check_mode --release --release
