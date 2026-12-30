#!/bin/bash
# SPDX-FileCopyrightText: 2026 Syncer contributors
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd -P)
if [[ ${1:-} == --help ]]; then
    echo "Usage: ./build.sh [--release|--debug]"
    echo "Build, verify and install a locally signed build (default: Release) at /Applications/Syncer.app, then launch it."
    exit 0
fi
mode=${1:---release}
[[ $# -le 1 && ( $mode == --release || $mode == --debug ) ]] || { echo "Run ./build.sh --help for usage." >&2; exit 1; }
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo "Use a native Apple silicon terminal." >&2; exit 1; }
[[ -w /Applications ]] || { echo "You need write access to /Applications." >&2; exit 1; }

stage=$(mktemp -d /private/tmp/syncer-install.XXXXXXXX)
# A failed installation may leave a recoverable bundle here. Never delete it.
trap 'rmdir "$stage" 2>/dev/null || echo "Retained installation files in $stage" >&2' EXIT
"$root/make-syncer.sh" "$mode" "$stage"
swift "$root/admin/osx/install-syncer.swift" "$stage/Syncer.app"
