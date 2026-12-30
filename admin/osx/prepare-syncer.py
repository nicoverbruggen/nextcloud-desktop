# SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
# Modified by the Syncer project on 2026-12-30.
# SPDX-License-Identifier: GPL-2.0-or-later
"""Prepare a fresh classic mac-crafter product for local signing."""
import plistlib
import re
import shutil
import subprocess
import sys
from pathlib import Path

stage = Path(sys.argv[1]).resolve()
app = stage / 'product/Syncer.app'
(stage / 'product/NextcloudDev.app').rename(app)
contents = app / 'Contents'
plist = contents / 'Info.plist'
info = plistlib.loads(plist.read_bytes())
(contents / 'MacOS' / info['CFBundleExecutable']).rename(contents / 'MacOS/Syncer')
for key in ('CFBundleName', 'CFBundleDisplayName', 'CFBundleExecutable'):
    info[key] = 'Syncer'
config = stage / 'build/macos-clang-arm64/build/nextcloud-client/work/build/config.h'
version = re.search(r'^#define SYNCER_VERSION "([0-9]{4}\.[0-9]{2})"$', config.read_text(), re.M)
if not version:
    raise RuntimeError("Missing Syncer release version in config.h")
info['CFBundleShortVersionString'] = info['CFBundleVersion'] = version[1]
info['CFBundleLongVersionString'] = 'Syncer ' + info['CFBundleShortVersionString']
info['CFBundleIdentifier'] = 'local.syncer.desktop'
info['NSLocalNetworkUsageDescription'] = 'Syncer needs local network access to connect to your server.'
root = Path(__file__).resolve().parents[2]
notices = contents / 'Resources' / 'Legal'
notices.mkdir()
for name in ('COPYING', 'REUSE.toml', 'SYNCER.md'):
    shutil.copy2(root / name, notices)
shutil.copytree(root / 'LICENSES', notices / 'LICENSES')
plist.write_bytes(plistlib.dumps(info))

# Qt can leave absolute Craft paths ahead of the bundled frameworks. Loading
# Qt from both places registers the same QML modules twice and aborts startup.
for binary in contents.rglob('*'):
    if binary.is_symlink() or not binary.is_file():
        continue
    with binary.open('rb') as stream:
        if stream.read(4) not in (b'\xcf\xfa\xed\xfe', b'\xca\xfe\xba\xbe'):
            continue
    commands = subprocess.check_output(['otool', '-l', binary], text=True)
    changes = []
    for path in re.findall(r'cmd LC_RPATH\s+cmdsize \d+\s+path (.*?) \(offset', commands):
        if path.startswith(str(stage / 'build') + '/'):
            changes.extend(['-delete_rpath', path])
    for dep in re.findall(r'cmd LC_LOAD_DYLIB\s+cmdsize \d+\s+name (.*?) \(offset', commands):
        if dep.startswith(str(stage / 'build') + '/'):
            name = dep.split('/macos-clang-arm64/lib/')[-1]
            if not (contents / 'Frameworks' / name).is_file():
                raise RuntimeError(f'Missing dependency: {dep}')
            changes.extend(['-change', dep, '@executable_path/../Frameworks/' + name])
    if changes:
        subprocess.run(['install_name_tool', *changes, binary], check=True)
