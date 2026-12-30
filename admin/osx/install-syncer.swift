// SPDX-FileCopyrightText: 2026 Syncer contributors
// SPDX-License-Identifier: GPL-2.0-or-later

import AppKit
import Darwin

let identifier = "local.syncer.desktop"
let destination = "/Applications/Syncer.app"
let files = FileManager.default

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func isSyncer(_ path: String) -> Bool {
    let url = URL(fileURLWithPath: path)
    // Foundation normalizes /private/tmp to /tmp. Resolve the parent separately
    // so the bundle itself and its executable must still be real files at this location.
    let directory = url.deletingLastPathComponent().resolvingSymlinksInPath()
    let expected = directory.appendingPathComponent(url.lastPathComponent)
    let executable = expected.appendingPathComponent("Contents/MacOS/Syncer")
    guard url.resolvingSymlinksInPath().path == expected.path,
          let bundle = Bundle(url: url), bundle.bundleIdentifier == identifier,
          bundle.executableURL?.resolvingSymlinksInPath().path == executable.path else { return false }
    return files.isExecutableFile(atPath: executable.path)
}

func running() -> [NSRunningApplication] {
    NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
}

func launch() -> Bool {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    process.arguments = [destination]
    do { try process.run() } catch { return false }
    process.waitUntilExit()
    guard process.terminationStatus == 0 else { return false }
    for _ in 0..<100 {
        if let app = running().first(where: { $0.bundleURL?.path == destination }) {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 3))
            return !app.isTerminated
        }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
    }
    return false
}

guard CommandLine.arguments.count == 2 else { fail("Run ./build.sh from the Syncer checkout.") }
let source = CommandLine.arguments[1]
guard URL(fileURLWithPath: source).resolvingSymlinksInPath().path != destination, isSyncer(source) else { fail("Invalid staged Syncer app.") }
let replacing = files.fileExists(atPath: destination)
guard !replacing || isSyncer(destination) else { fail("Refusing to replace an unrelated app or symlink at \(destination).") }
let previous = running()
guard previous.allSatisfy({ $0.bundleURL?.path == destination }) else {
    fail("Quit the other copy of Syncer before installing.")
}
for app in previous {
    guard app.terminate() else { fail("Syncer declined to quit. Installation cancelled.") }
}
for _ in 0..<300 {
    if previous.allSatisfy({ $0.isTerminated }) { break }
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
}
guard running().isEmpty else { fail("Syncer is still running. Installation cancelled.") }

// Swap on the same volume. A first install must never overwrite a newly created path.
let flags = UInt32(replacing ? RENAME_SWAP : RENAME_EXCL)
guard renamex_np(source, destination, flags) == 0 else {
    perror("Cannot install Syncer")
    if !previous.isEmpty { _ = launch() }
    exit(1)
}
guard launch() else {
    if replacing && running().isEmpty && renamex_np(source, destination, UInt32(RENAME_SWAP)) == 0 {
        if !previous.isEmpty { _ = launch() }
        fail("Launch failed. Restored the previous Syncer.")
    }
    fail("Could not confirm Syncer launched. Check \(destination) before retrying.")
}
if replacing {
    do {
        try files.trashItem(at: URL(fileURLWithPath: source), resultingItemURL: nil)
    } catch {
        print("Previous version retained at \(source): \(error)")
    }
}
print("Installed and launched \(destination).")
