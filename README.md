<!-- Modified by the Syncer project on 2026-12-29, 2026-12-30. -->
<!--
  - SPDX-FileCopyrightText: 2017 Nextcloud GmbH and Nextcloud contributors
  - SPDX-FileCopyrightText: 2011 Nextcloud GmbH and Nextcloud contributors
  - SPDX-License-Identifier: GPL-2.0-or-later
-->
# Syncer for macOS

Syncer is an unofficial fork of the [Nextcloud Desktop Client](https://github.com/nextcloud/desktop)
for classic folder sync on Apple silicon Macs. It is independent of Nextcloud GmbH.

## What’s different

- A monochrome menu bar icon shows sync status without a progress tooltip.
- Pause or resume sync, reveal your folder in Finder, or open Files in your browser
  directly from the menu bar. Add accounts in Settings.
- The build omits Finder integration, File Provider and automatic updates.

## Build and install on your Mac

Install full Xcode, Homebrew and Python 3. Open Xcode once to finish setup.
Use a native Apple silicon terminal, a checkout path without spaces and a
user account that can write to `/Applications`.

```sh
git clone --branch syncer https://github.com/nicoverbruggen/syncer.git ~/Code/syncer
cd ~/Code/syncer
./build.sh
```

The default build is an optimized Release. The script installs `wget` through
Homebrew if needed, downloads Craft dependencies and renders icons with Qt.
Allow several GB of temporary space. Signing is ad hoc for local use. No Apple
account, signing certificate or notarization is required.

After verifying the new app, the installer asks the running Syncer to quit,
replaces `/Applications/Syncer.app` and launches it. If Syncer won't quit, the
installation stops. Once the new app starts, the previous copy goes to Trash.

## Update

```sh
cd ~/Code/syncer
git pull --ff-only
./build.sh
```

## Build options

| Command | Result |
| --- | --- |
| `./build.sh` or `./build.sh --release` | Build and install Release |
| `./build.sh --debug` | Build and install Debug |
| `./make-syncer.sh` or `./make-syncer.sh --debug` | Build Debug without installing |
| `./make-syncer.sh --release` | Build Release without installing |

Release and Debug share the same app name, local accounts and settings. Installing
one replaces the other. To keep the installed copy running, use `make-syncer.sh`.
It writes `build/Syncer.app` by default and refuses to overwrite an existing
bundle. You can also choose an output directory, e.g. `./make-syncer.sh --release ~/Desktop`.

## Project notes

See [Syncer changes and licensing](SYNCER.md) for attribution and fork history.
For the official client, documentation and support, visit
[Nextcloud Desktop on GitHub](https://github.com/nextcloud/desktop#readme).
