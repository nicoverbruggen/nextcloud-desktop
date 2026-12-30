<!--
  SPDX-FileCopyrightText: 2026 Syncer contributors
  SPDX-License-Identifier: GPL-2.0-or-later
-->
# Syncer for macOS

Syncer is an unofficial, modified version of the [Nextcloud Desktop Client](https://github.com/nextcloud/desktop).
It is independent of Nextcloud GmbH. Nextcloud and its logo are trademarks
of Nextcloud GmbH. The name identifies the upstream project and compatible
servers. See the [trademark guidelines](https://nextcloud.com/trademarks/).

The client is copyright Nextcloud GmbH, ownCloud GmbH and contributors.
Original notices and dates are in the source files and REUSE.toml.
The Syncer client is free software under the GNU General Public License,
version 2 or any later version, without warranty. See COPYING for the
license and LICENSES for the license texts included with the source tree.
Third-party components and artwork retain their own terms.

## Changes from upstream v35.0.7

- 2026-12-27 — Disabled progress tooltips by default on macOS.
- 2026-12-28 — Added classic menu bar icons and a locally signed classic
  sync build without Finder integration, File Provider or automatic updates.
- 2026-12-29 — Added a local build script and packaging checks.
- 2026-12-30 — Added independent app artwork, setup and attribution changes,
  headless Qt icon rendering, license packaging and checks. Kept the existing local account identity.
- 2026-12-30 — Applied upstream folder upload and shared mount rename fixes
  and tests from nextcloud/desktop (be56574, 884a9a4, fe18133, 3f4d64d).
- 2026-12-30 — Simplified the macOS menu. Add accounts in Settings and open
  local or web files directly from the main menu. Pause Sync and Resume Sync affect all folders.
- 2026-12-30 — Updated Settings, folder badges and the blue app icon. Syncer
  2026.12 adds local Release and Debug installation.

[Syncer repository](https://github.com/nicoverbruggen/syncer/tree/syncer)
 · [Upstream source](https://github.com/nextcloud/desktop/tree/v35.0.7)

## Distribution

The build script is intended for local use. A repository link alone does
not identify unpublished changes or supply all sources for bundled libraries.
Before distributing a build, provide the exact corresponding source including
local changes, build and installation scripts, and required dependency sources
alongside it. Review the licenses and attribution requirements of the actual
bundled frameworks, plugins and libraries, including Qt, and preserve recipients’
rights to modify, replace and redistribute covered components.
