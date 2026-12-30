<!--
  SPDX-FileCopyrightText: 2026 Syncer contributors
  SPDX-License-Identifier: GPL-2.0-or-later
-->
# Maintaining Syncer

Syncer keeps selected Nextcloud folders available locally on Apple silicon Macs.
Preserve data integrity, existing accounts and reliable two-way sync before
optimizing for quiet operation, a small maintenance burden or appearance.

## When asked to check for updates

Start with a read-only review. Report the installed or checked-out Syncer version,
upstream base, latest stable patch, relevant changes already present, and any
gaps. Distinguish the running binary from the checkout. Include links, affected
configurations, the recommended action and the next review date. Recommend
**no update** when there is no material benefit. A check alone does not authorize
source changes, installation, commits, pushes or scheduled jobs.

| When | Action |
| --- | --- |
| Monthly | Review [desktop releases](https://github.com/nextcloud/desktop/releases), [security advisories](https://github.com/nextcloud/security-advisories/security/advisories), relevant stable-branch changes, dependency fixes and regressions reported after release. No routine rebuild. |
| March, June, September, December | Aim for one tested refresh per quarter. Combine applicable fixes on a supported stable line. Skip an empty quarter. Review major upgrades once early regressions have settled, or sooner if support or compatibility requires it. |
| Immediately on learning of a credible risk | Check exposure to silent deletion, corruption, lost edits, writes outside a sync root, broken conflict handling or applicable security issues. Notify the user promptly. Recommend a tested patch or focused backport without waiting for quarter-end. If continued sync could damage files, advise pausing the affected connection while investigating. |
| Within days to weeks | Expedite reproducible sync stalls, failed uploads, login failures, journal migration bugs or macOS/server incompatibilities that affect these Macs. Reclassify as urgent if files are at risk. |

Review before major macOS or server upgrades. An urgent update can replace the
next routine release. These are review guidelines, not an automatic updater.
Security bulletins alone miss important correctness fixes. Inspect discovery,
filesystem access, transfer, rename, delete, selective sync, conflict resolution,
journal, WebDAV, TLS and authentication changes. Check bundled Qt, OpenSSL and
Craft dependencies. Defer platform-only and cosmetic changes unless they affect
shared code, packaging or a feature used here.

## Updating the fork

1. Check `git status -sb`, remotes and branch. The working branch is
   [syncer](https://github.com/nicoverbruggen/syncer/tree/syncer) on `origin`.
   [nextcloud/desktop](https://github.com/nextcloud/desktop) is `upstream`.
   Never assume the default branch contains Syncer. Preserve unrelated work.
2. Use [SYNCER.md](SYNCER.md) for the recorded base and backports. Confirm them
   against history. Compare the **base tag to the candidate tag** for upstream
   changes and **base tag to HEAD** for fork changes. Check whether the clone is
   shallow. Fetch needed tags and history when updating. A missing merge base
   in a shallow clone is not a reason to merge unrelated histories.
3. Prefer a reviewed stable tag on a local integration branch for a scheduled
   refresh. For a narrow urgent fix, inspect prerequisites and take the change
   and its regression test together. Record upstream commit IDs with
   `git cherry-pick -x -S` or cite them in the signed commit. Check patch
   equivalence, reverts and later corrections before replaying a backport.
   Never blindly merge upstream master, discard fork changes, rewrite the
   published branch or force-push.
4. Resolve conflicts in favor of correct upstream sync behavior while retaining
   the local product decisions below. Prefer existing upstream settings and
   small `SYNCER` conditionals. Avoid deleting whole subsystems to hide controls.
   Review the resulting fork diff against the target base, including changes
   outside obvious macOS files.
5. Update [SYNCER.md](SYNCER.md) with the actual base, date, adopted fixes and
   remaining backports. A cherry-pick alone does not advance the base tag.
   Use `SYNCER_VERSION` in [CMakeLists.txt](CMakeLists.txt) for the release
   month (`YYYY.MM`). Keep upstream protocol and migration versions independent.
   Use the Git revision to distinguish builds in the same month.
6. Validate before installation. Use the user's normal Git identity and signed
   conventional commits with the attribution required by [AGENTS.md](AGENTS.md).
   Verify signatures locally. Push only when explicitly requested, to
   `origin/syncer` only. Confirm the remote SHA and GitHub verification.
   Keep the public fork source-only. No GitHub releases, binary uploads,
   signing secrets or CI distribution.

## What to preserve

| Area | Expected behavior and where to check |
| --- | --- |
| Account continuity | Keep `local.syncer.desktop`, the `Syncer` application and Keychain service name, browser login, sandbox permissions, folder bookmarks, settings and journal compatibility. Check `config.h.in`, `src/libsync/theme.cpp`, `src/gui/creds/webflowcredentials.cpp` and `admin/osx/prepare-syncer.py`. Never reset an account or journal to make a test pass. |
| Classic sync | Keep true local files, multiple roots and selective folders. No File Provider, Finder extension, broker, Sparkle or automatic updates. Keep the upstream engine. Check the Syncer CMake conditions and packaged app. |
| Menu bar | Preserve monochrome status icons in `theme/menubar`, quiet progress without unsolicited tooltips, consistent dividers, account submenu, Pause/Resume Sync, Reveal in Finder, Open in Browser, Settings and Quit. Keep Add Account in Settings. Check `src/gui/macOS/trayaccountpopup` and `src/gui/tray/traytooltip.h`. |
| Settings | Preserve the compact sidebar, folder-first layout, distinct remote paths, bundled colored folder badges, quota-aware storage display and connection controls. Keep the server shortcuts panel hidden. Check `settingsdialog.cpp`, `accountsettings.cpp` and `folderstatusdelegate.cpp` in `src/gui`. |
| Branding and licensing | Preserve the blue Syncer arrows, headless Qt SVG rendering, upstream copyright, license texts, bundled legal notices and clear unofficial status. Keep fork instructions in [README.md](README.md) and link upstream documentation. |
| Builds | Local ad hoc signing only. Keep both Release and Debug, no Apple account or notarization requirement. Preserve the installer’s safe quit, verified replacement, startup check and recovery behavior. |

## Validation and installation

- Use temporary folders, fake accounts and the upstream sync test harness.
  Never exercise destructive scenarios on production data. Reproduce relevant
  failures first. Test moves during transfers, duplicate mounts, selective
  exclusions, inaccessible paths, conflicts, failed uploads and journal upgrades
  as appropriate. Check local and remote contents after another sync pass.
- Select relevant Qt tests from [test/CMakeLists.txt](test/CMakeLists.txt),
  including SyncEngine, SyncMove, SyncDelete, SyncConflict and SyncJournalDB for
  engine work. For UI or packaging changes check Theme, IconUtils, SettingsDialog,
  AccountSettings, SystraySyncControlMacOS and the tooltip test. Record failures,
  skipped cases and coverage gaps. A skipped test provides no evidence of safety.
- Run `bash test/macOS/checksyncerbuild.sh` and build without installing with
  `./make-syncer.sh --release <empty-output-directory>`. Use `--debug` for
  diagnostics. The packaging check in [checkclassicapp.sh](test/macOS/checkclassicapp.sh)
  verifies identity, legal files, signing, entitlements, excluded integrations
  and version. Check each changed build mode. Review any upstream copyright
  changes instead of blindly pinning an outdated notice.
- Install only when requested. `./build.sh` defaults to Release. Both it and
  `./build.sh --debug` replace the same app and launch against real settings.
  Retain a recoverable prior app. Confirm version, revision, signature and
  running path. A bundle rollback does not undo a database migration or restore
  synced files. Plan recovery separately before upgrades involving persistent data.

## Evidence for the quarterly target

From 2024-12-30 through 2026-12-30, the [GitHub release feed](https://api.github.com/repos/nextcloud/desktop/releases?per_page=100)
listed 49 published desktop releases with draft and prerelease flags off.
Five were `.0` releases. Of the 44 patches, 34 touched shared sync code across
19 months and all eight quarters. Parallel branches count separately.

| Year | Q1 | Q2 | Q3 | Q4 |
| --- | --- | --- | --- | --- |
| 2025, patches touching shared sync / all patches | 2/3 | 4/4 | 1/2 | 5/6 |
| 2026, patches touching shared sync / all patches | 3/6 | 6/8 | 5/5 | 8/10 |

For each patch, inspect the release notes' full comparison against its previous
tag. Count once if a changed C++ source or header under `src/libsync` starts
with `syncengine`, `discovery`, `localdiscoverytracker`, `propagat`,
`owncloudpropagator` or `bulkpropagator`, or under `src/common` starts with
`syncjournal`. Exclude filenames containing `encrypted`. This measures code
activity. Backports, refactors and platform-specific branches can count, and
fixes elsewhere can be missed. It does not measure distinct bugs or necessary
Mac installs.

Examples worth checking early include the [move/rename crash](https://github.com/nextcloud/desktop/pull/8193),
[silent loss of edits during a parent rename](https://github.com/nextcloud/desktop/pull/9998),
[writes through local symlinks](https://github.com/nextcloud/desktop/pull/11075)
and [failed file metadata reads causing remote deletions](https://github.com/nextcloud/desktop/pull/11359).
The last report came from Windows. Check the shared path and actual platform
exposure before declaring a Mac incident. Conversely, [35.0.7](https://github.com/nextcloud/desktop/releases/tag/v35.0.7)
covered shell extensions and legal punctuation. It would not by itself warrant
an extra Classic Sync installation.
