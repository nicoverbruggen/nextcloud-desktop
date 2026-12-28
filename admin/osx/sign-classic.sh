#!/bin/bash
# SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
# SPDX-License-Identifier: GPL-2.0-or-later
# Run only on a fresh mac-crafter --dev --disable-auto-updater build
# without File Provider. Pass the parent of the build and product directories.
set -euo pipefail
cd "${1:?Expected staging directory with build/ and product/}"
app="$PWD/product/NextcloudDev.app"
test -x "$app/Contents/MacOS/NextcloudDev"
test ! -L "$app"
test -z "$(find "$app" \( -name '*.appex' -o -name '*Broker.app' -o -name Sparkle.framework \) -print -quit)"
plist="$app/Contents/Info.plist"
for key in CFBundleDocumentTypes CFBundleURLTypes UTExportedTypeDeclarations NCFPKAppGroupIdentifier; do
 if plutil -extract "$key" xml1 -o - "$plist" >/dev/null 2>&1; then
   plutil -remove "$key" "$plist"
 fi
done
entitlements=$(mktemp)
trap 'rm -f "$entitlements"' EXIT
cp build/macos-clang-arm64/build/nextcloud-client/work/build/admin/osx/macosx.entitlements "$entitlements"
/usr/libexec/PlistBuddy -c 'Delete :com.apple.security.application-groups' "$entitlements"
/usr/libexec/PlistBuddy -c 'Delete :com.apple.security.get-task-allow' "$entitlements" || true
plutil -lint "$entitlements"
find "$app/Contents" -type f \( -name '*.dylib' -o -name '*.so' \) -print0 | while IFS= read -r -d '' bin; do
 codesign --force --sign - --timestamp=none "$bin"
done
find "$app/Contents" -depth -type d -name '*.framework' -print0 | while IFS= read -r -d '' fw; do
 codesign --force --sign - --timestamp=none "$fw"
done
for bin in "$app"/Contents/MacOS/*; do
 if test -f "$bin" && ! test -L "$bin" && file "$bin" | grep -q 'Mach-O'; then
 codesign --force --sign - --timestamp=none "$bin"
 fi
done
codesign --force --sign - --timestamp=none --entitlements "$entitlements" "$app"
codesign --verify --deep --strict --verbose=2 "$app"
