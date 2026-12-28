#!/bin/bash
# SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
app="${1:?Pass the path to the locally signed classic-sync app}"
info="$app/Contents/Info.plist"
exe=$(plutil -extract CFBundleExecutable raw "$info")
test "$exe" = Syncer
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
"$app/Contents/MacOS/$exe" --version
