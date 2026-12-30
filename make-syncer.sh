#!/bin/bash
# SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
# Modified by the Syncer project on 2026-12-30.
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd -P)
if [[ ${1:-} == --help ]]; then
    echo "Usage: ./make-syncer.sh [--release|--debug] [output-directory]"
    echo "Builds Debug by default. Use --release for an optimized build without installation."
    echo "Requires Apple silicon, full Xcode, Python 3 and Homebrew."
    echo "Downloads build dependencies and installs missing wget via Homebrew."
    echo "Creates a locally signed Syncer.app in the output directory (default: ./build)."
    exit 0
fi
fail() { echo "$*" >&2; exit 1; }
build_type=Debug
if [[ ${1:-} == --release ]]; then
    build_type=Release
    shift
elif [[ ${1:-} == --debug ]]; then
    shift
fi
[[ ${1:-} != -* && $# -le 1 ]] || fail "Run ./make-syncer.sh --help for usage."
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
        --build-type="$build_type" --dev --disable-auto-updater "$root"
)

# --dev selects the classic Syncer branding independently of compiler optimization.
cache="$stage/build/macos-clang-arm64/build/nextcloud-client/work/build/CMakeCache.txt"
grep -Eq "^CMAKE_BUILD_TYPE:[A-Z]+=$build_type$" "$cache" || fail "Expected a $build_type build."

# Without a shell extension mac-crafter can return before copying the product.
product="$stage/product"
if [[ ! -d "$product/NextcloudDev.app" ]]; then
    image="$stage/build/macos-clang-arm64/build/nextcloud-client/image-$build_type-master"
    [[ -d "$image/NextcloudDev.app" ]] || fail "Craft did not produce NextcloudDev.app."
    mkdir -p "$product"
    ditto "$image/NextcloudDev.app" "$product/NextcloudDev.app"
fi
python3 "$root/admin/osx/prepare-syncer.py" "$stage"
bash "$root/admin/osx/sign-classic.sh" "$stage"
bash "$root/test/macOS/checkclassicapp.sh" "$product/Syncer.app"
mv -n "$product/Syncer.app" "$out/"
[[ ! -e "$product/Syncer.app" ]] || fail "Output already exists."
echo "Built $build_type app at $out/Syncer.app."
