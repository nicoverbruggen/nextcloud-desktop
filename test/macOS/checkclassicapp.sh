#!/bin/bash
# SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
# Modified by the Syncer project on 2026-12-30.
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
app="${1:?Pass the path to the locally signed classic-sync app}"
info="$app/Contents/Info.plist"
exe=$(plutil -extract CFBundleExecutable raw "$info")
test "$exe" = Syncer
test "$(plutil -extract CFBundleIdentifier raw "$info")" = local.syncer.desktop
resources="$app/Contents/Resources"
version=$(plutil -extract CFBundleShortVersionString raw "$info")
[[ $version =~ ^[0-9]{4}\.[0-9]{2}$ ]]
test "$(plutil -extract CFBundleVersion raw "$info")" = "$version"
test "$(plutil -extract NSHumanReadableCopyright raw "$info")" = "(C) 2014-2025 Nextcloud GmbH"
test "$(plutil -extract CFBundleIconFile raw "$info")" = Syncer.icns
test -s "$resources/Syncer.icns"
test ! -e "$resources/AppIcon.icns"
test ! -e "$resources/Assets.car"
root=$(cd "$(dirname "$0")/../.." && pwd -P)
for file in COPYING REUSE.toml SYNCER.md LICENSES/LicenseRef-NextcloudTrademarks.txt; do
    cmp "$root/$file" "$resources/Legal/$file"
done
grep -Fq 'unofficial, modified' "$resources/Legal/SYNCER.md"
signature=$(codesign -dv "$app" 2>&1)
grep -qx 'Signature=adhoc' <<< "$signature"
# When Craft is cleaned up the app must still find its own Qt and sync libraries.
paths=$(otool -l "$app/Contents/MacOS/$exe" | awk '/cmd LC_RPATH/ {getline; getline; print $2}')
if grep -q '^/' <<< "$paths"; then
    echo "Unexpected absolute runtime search path in Syncer" >&2
    exit 1
fi
test "$(plutil -extract CFBundleDisplayName raw "$info")" = Syncer
test -x "$app/Contents/MacOS/$exe"
codesign --verify --deep --strict "$app"
test -z "$(find "$app" \( -name '*.appex' -o -name '*Broker.app' -o -name Sparkle.framework \) -print -quit)"
for key in CFBundleDocumentTypes CFBundleURLTypes UTExportedTypeDeclarations NCFPKAppGroupIdentifier; do
    if plutil -extract "$key" xml1 -o - "$info" >/dev/null 2>&1; then
        echo "Unexpected integration in $key" >&2
        exit 1
    fi
done
entitlements=$(codesign -d --entitlements :- "$app" 2>/dev/null)
for key in app-sandbox network.client files.user-selected.read-write files.bookmarks.app-scope; do
    grep -Fq "<key>com.apple.security.$key</key>" <<< "$entitlements"
done
if grep -q 'application-groups' <<< "$entitlements"; then
    exit 1
fi
output=$("$app/Contents/MacOS/$exe" --version 2>&1)
echo "$output"
grep -Fxq "Syncer version $version" <<< "$output"
