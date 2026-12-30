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

## Build on your Mac

Install Xcode, Homebrew and Python 3. Open Xcode once to finish setup.
Use a native Apple silicon terminal and a checkout path without spaces.

```sh
git clone --branch syncer https://github.com/nicoverbruggen/syncer.git ~/Code/syncer
cd ~/Code/syncer
./make-syncer.sh
```

The script installs `wget` through Homebrew if needed, downloads Craft dependencies
and renders icons with Qt. Allow several GB of temporary space. The script checks
the app and removes the temporary build files.

The result is an ad hoc signed build for local use. It requires no Apple account
or signing certificate. To choose another output directory, run
`./make-syncer.sh ~/Desktop`.

## Install and update

Quit Syncer and move `build/Syncer.app` into `/Applications`. The script never
overwrites an existing app in the output directory.

To update, run these commands after moving the previous build out of the way.

```sh
cd ~/Code/syncer
git pull --ff-only
./make-syncer.sh
```

Quit Syncer again before replacing the installed copy.

## Project notes

See [Syncer changes and licensing](SYNCER.md) for attribution and fork history.
For the official client, documentation and support, visit
[Nextcloud Desktop on GitHub](https://github.com/nextcloud/desktop#readme).
