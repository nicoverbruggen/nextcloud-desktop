#!/bin/bash
# SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd -P)
if [[ ${1:-} == --help ]]; then
    echo "Usage: ./make-syncer.sh [output-directory]"
    echo "Requires Apple silicon, full Xcode, Python 3 and Homebrew."
    echo "Downloads build dependencies and installs missing wget via Homebrew."
    echo "Creates a locally signed Syncer.app in the output directory (default: ./build)."
    exit 0
fi
fail() { echo "$*" >&2; exit 1; }
[[ $# -le 1 ]] || fail "Run ./make-syncer.sh --help for usage."
out=${1:-"$root/build"}
[[ ! -e "$out/Syncer.app" && ! -L "$out/Syncer.app" ]] || fail "Move the existing $out/Syncer.app first."
[[ $(uname -m) == arm64 ]] || fail "Use a native Apple silicon terminal."
# mac-crafter interpolates source and build paths into shell commands.
[[ $root =~ ^[a-zA-Z0-9_./-]+$ ]] || fail "Use a simple checkout path without spaces, such as ~/Code/syncer."
xcodebuild -version >/dev/null || fail "Install full Xcode and select it with xcode-select."
for tool in brew python3 git; do
    command -v "$tool" >/dev/null || fail "Install $tool first."
done
command -v wget >/dev/null || brew install wget

mkdir -p "$out"
out=$(cd "$out" && pwd -P)
stage=$(mktemp -d /private/tmp/syncer.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
(
    cd "$root/admin/osx/mac-crafter"
    swift run --scratch-path "$stage/swift" mac-crafter build \
        --build-path="$stage/build" --product-path="$stage/product" \
        --build-type=Debug --dev --disable-auto-updater "$root"
)

# Without a shell extension mac-crafter can return before copying the product.
product="$stage/product"
if [[ ! -d "$product/NextcloudDev.app" ]]; then
    image="$stage/build/macos-clang-arm64/build/nextcloud-client/image-Debug-master"
    [[ -d "$image/NextcloudDev.app" ]] || fail "Craft did not produce NextcloudDev.app."
    mkdir -p "$product"
    ditto "$image/NextcloudDev.app" "$product/NextcloudDev.app"
fi
python3 "$root/admin/osx/prepare-syncer.py" "$stage"
bash "$root/admin/osx/sign-classic.sh" "$stage"
bash "$root/test/macOS/checkclassicapp.sh" "$product/Syncer.app"
mv -n "$product/Syncer.app" "$out/"
[[ ! -e "$product/Syncer.app" ]] || fail "Output already exists."
echo "Built $out/Syncer.app. Quit Syncer before moving the new app into Applications."
