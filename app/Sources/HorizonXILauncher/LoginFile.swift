// Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
// https://batesai.org · help@batesai.org
import Foundation
import Darwin

/// Issue #35: keep the account password off the loader's command line (where `ps` exposes it to
/// every process on the Mac for the whole session) and out of the boot profile on disk.
///
/// Loaders of the xiloader lineage (LandSandBoat's xiloader, horizon-loader, the AscensionXI and
/// Phoenix builds; measured 2026-11-24 on every client on this Mac) take `--json-file <path>`
/// (alias `--json`) and read `"username"` and `"password"` from it. Play writes one such file per
/// launch into a private `0700` directory inside the Wine prefix's `drive_c` (`hxi-login/`), so
/// Wine opens it through `C:\hxi-login\login-<UUID>.json` — avoiding the `Z:\var\folders` TMPDIR
/// path that Wine loaders rejected on branch `fix-login-file-35`, avoiding spaces in wrapper or
/// home paths, and staying out of external/synced game folders. The file is `0600` (created with
/// `O_EXCL | O_NOFOLLOW`) and is deleted 10 s after the loader is first seen, when the session
/// ends, or after 10 minutes, whichever comes first. Loaders without `--json-file` keep `--pass`.
enum LoginFile {
    static let option = "--json-file"
    /// Both spellings xiloader accepts; only `option` is ever written.
    static let options = ["--json-file", "--json"]
    static let folderName = "hxi-login"
    static let namePrefix = "login-"

    /// Private directory inside the launch's Wine prefix (`drive_c/hxi-login`).
    static func folder(in install: Install) -> URL {
        install.driveC.appendingPathComponent(folderName, isDirectory: true)
    }

    // MARK: - Does this loader take it?

    private static var supportCache: [String: (size: Int, modified: Date, yes: Bool)] = [:]
    private static let cacheLock = NSLock()

    /// True when the loader binary carries the `--json-file` option. Read once per file version
    /// (size + modification date), since a client update can replace the loader.
    static func supported(loader: URL) -> Bool {
        let path = loader.path
        guard let a = try? FileManager.default.attributesOfItem(atPath: path),
              let size = (a[.size] as? NSNumber)?.intValue, size > 0,
              let modified = a[.modificationDate] as? Date else { return false }
        cacheLock.lock()
        if let c = supportCache[path], c.size == size, c.modified == modified {
            cacheLock.unlock()
            return c.yes
        }
        cacheLock.unlock()
        let yes = (try? Data(contentsOf: loader, options: .mappedIfSafe))?.range(of: Data(option.utf8)) != nil
        cacheLock.lock()
        supportCache[path] = (size, modified, yes)
        cacheLock.unlock()
        return yes
    }

    // MARK: - Writing and finding

    /// The loader's `C:` view of a login filename inside `folderName`. Returns nil when the name
    /// would not survive as a single clean command-line token.
    static func windowsPath(filename: String) -> String? {
        guard !filename.isEmpty,
              filename.hasPrefix(namePrefix),
              filename.hasSuffix(".json"),
              filename.allSatisfy({ $0.isASCII && $0 != " " && $0 != "\"" && $0 != "\t" && $0 != "/" && $0 != "\\" })
        else { return nil }
        return "C:\\\(folderName)\\\(filename)"
    }

    /// True when `path` is an existing directory (using `stat`, so a real `drive_c` link works).
    private static func isDirectory(followingSymlinks url: URL) -> Bool {
        var st = stat()
        return stat(url.path, &st) == 0 && (st.st_mode & S_IFMT) == S_IFDIR
    }

    /// True when `path` is a real directory (not a symlink), owned by us, with no group/other bits.
    private static func isPrivateDirectory(_ url: URL) -> Bool {
        var st = stat()
        return lstat(url.path, &st) == 0
            && (st.st_mode & S_IFMT) == S_IFDIR
            && st.st_uid == getuid()
            && (st.st_mode & 0o077) == 0
    }

    /// Write a one-time login file inside `folder` (defaults to `install.driveC/hxi-login`) and
    /// return the `C:\hxi-login\login-<UUID>.json` path to pass `--json-file`, or nil (leaving
    /// nothing behind) if it cannot be written safely. Refuses to invent a missing `drive_c`.
    static func write(user: String, password: String, in folder: URL) -> String? {
        let fm = FileManager.default
        let parent = folder.deletingLastPathComponent()
        guard isDirectory(followingSymlinks: parent) else { return nil }

        // Only create the leaf directory itself (never intermediate missing prefix folders).
        var existing = stat()
        if lstat(folder.path, &existing) != 0 {
            guard mkdir(folder.path, 0o700) == 0 else { return nil }
        }
        guard isPrivateDirectory(folder) else { return nil }

        let filename = namePrefix + UUID().uuidString + ".json"
        let url = folder.appendingPathComponent(filename)
        guard let win = windowsPath(filename: filename),
              let data = try? JSONSerialization.data(withJSONObject: ["username": user, "password": password])
        else { return nil }

        // O_EXCL | O_NOFOLLOW: a fresh file, never one someone placed (or linked) there first.
        let fd = open(url.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { return nil }
        let ok = data.withUnsafeBytes { raw -> Bool in
            var done = 0
            while done < raw.count {
                let n = Darwin.write(fd, raw.baseAddress!.advanced(by: done), raw.count - done)
                if n <= 0 { return false }
                done += n
            }
            return true
        }
        close(fd)
        guard ok else {
            try? fm.removeItem(at: url)
            return nil
        }
        return win
    }

    /// The file a `--json-file` / `--json` value names, strictly when it is one of ours
    /// (`C:\hxi-login\login-*.json`, single filename inside `folder`).
    static func localURL(windowsPath value: String, in folder: URL) -> URL? {
        let prefix = "C:\\\(folderName)\\"
        guard value.lowercased().hasPrefix(prefix.lowercased()) else { return nil }
        let filename = String(value.dropFirst(prefix.count))
        guard windowsPath(filename: filename) != nil else { return nil }
        return folder.appendingPathComponent(filename)
    }

    /// The login-file value of a boot command (`--json-file` or `--json`), if it has one.
    static func value(in command: String) -> String? {
        for o in options {
            if let v = Credentials.option(o, in: command) { return v }
        }
        return nil
    }

    /// `command` without its `--json-file`/`--json` option and value.
    static func strip(from command: String) -> String {
        var out: [Substring] = []
        var skip = false
        for t in command.split(separator: " ", omittingEmptySubsequences: false) {
            if skip { skip = false; continue }
            if options.contains(String(t)) { skip = true; continue }
            if options.contains(where: { t.hasPrefix($0 + "=") }) { continue }
            out.append(t)
        }
        return out.joined(separator: " ")
    }

    static func remove(_ url: URL?) {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// Delete our login files older than `age` seconds (0: all of them). A launch removes its own
    /// file shortly after the loader starts; anything older is left from a launcher that quit or
    /// crashed first. Never touches anything outside `login-*.json`.
    static func removeStale(olderThan age: TimeInterval = 600, in folder: URL) {
        let fm = FileManager.default
        guard isPrivateDirectory(folder),
              let names = try? fm.contentsOfDirectory(atPath: folder.path) else { return }
        let now = Date()
        for n in names where n.hasPrefix(namePrefix) && n.hasSuffix(".json") {
            let u = folder.appendingPathComponent(n)
            let made = (try? fm.attributesOfItem(atPath: u.path))?[.modificationDate] as? Date ?? .distantPast
            if age <= 0 || now.timeIntervalSince(made) >= age { try? fm.removeItem(at: u) }
        }
    }
}
