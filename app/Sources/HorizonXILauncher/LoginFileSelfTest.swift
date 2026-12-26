// Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
// https://batesai.org · help@batesai.org
import Foundation

/// `--selftest-login-file`: the password stays off the loader's command line (Issue #35).
///
/// Fixture clients (an Ashita v4 one with a loader that does or does not carry `--json-file`, an
/// Ashita v3 one like Eden's, and one with a missing `drive_c`) go under $HXI_FIXTURE_DIR (else
/// the temporary folder) and are deleted afterwards, with the login files the checks write. Also
/// confirms the installers' prefix never comes back as the remembered install. Nothing else is
/// written.
extension Headless {
    @MainActor static func runLoginFileSelfTest() -> Never {
        let fm = FileManager.default
        var checks: [(String, Bool)] = []
        func check(_ name: String, _ ok: Bool) { checks.append((name, ok)) }
        let base = ProcessInfo.processInfo.environment["HXI_FIXTURE_DIR"].map { URL(fileURLWithPath: $0) }
            ?? fm.temporaryDirectory
        let tmp = base.appendingPathComponent("login-file-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try? fm.createDirectory(at: tmp, withIntermediateDirectories: true)
        let secret = "p@ss w\"o\\rd-é"

        func perms(_ u: URL) -> Int {
            ((try? fm.attributesOfItem(atPath: u.path))?[.posixPermissions] as? NSNumber)?.intValue ?? -1
        }
        func read(_ u: URL) -> String { (try? String(contentsOf: u, encoding: .utf8)) ?? "" }
        func json(_ u: URL) -> [String: String] {
            (try? JSONSerialization.jsonObject(with: Data(contentsOf: u))) as? [String: String] ?? [:]
        }
        /// A client with a real `drive_c`: v4 (Ashita-cli.exe, bootloader/, horizonxi.ini) or
        /// v3 (ffxi-bootmod/, Eden.xml). Uses a wrapper path with spaces to prove `C:\` avoids them.
        func client(_ name: String, v3: Bool = false, loaderBytes: String, makeDriveC: Bool = true) -> (Install, URL) {
            let i = Install(wrapper: tmp.appendingPathComponent("Wrapper \(name).app"), prefixName: "prefix")
            if makeDriveC {
                try? fm.createDirectory(at: i.driveC, withIntermediateDirectories: true)
            }
            let loaderDir = v3 ? "ffxi-bootmod" : "bootloader"
            let gameRoot = makeDriveC ? i.gameDir : tmp.appendingPathComponent("no-drive-c-\(name)")
            let inst = makeDriveC ? i : Install(wrapper: i.wrapper, prefixName: i.prefixName, gameDirOverride: gameRoot)
            for d in [loaderDir, "config/boot"] {
                try? fm.createDirectory(at: inst.gameDir.appendingPathComponent(d), withIntermediateDirectories: true)
            }
            if !v3 { fm.createFile(atPath: inst.gameDir.appendingPathComponent("Ashita-cli.exe").path, contents: Data()) }
            let loaderName = v3 ? "xiloader.exe" : "horizon-loader.exe"
            fm.createFile(atPath: inst.gameDir.appendingPathComponent("\(loaderDir)/\(loaderName)").path,
                          contents: Data(("MZ junk " + loaderBytes + " more").utf8))
            let profile = inst.gameDir.appendingPathComponent("config/boot/" + (v3 ? "Eden.xml" : "horizonxi.ini"))
            let text = v3
                ? "<settings>\n  <setting name=\"boot_file\">.\\ffxi-bootmod\\xiloader.exe</setting>\n  <setting name=\"boot_command\">--server play.edenxi.com</setting>\n</settings>\n"
                : "[ashita.boot]\nfile        = .\\\\bootloader\\\\horizon-loader.exe\n; command = --server x --pass example\ncommand     = --server play.horizonxi.com\n"
            try? text.write(to: profile, atomically: true, encoding: .utf8)
            return (inst, profile)
        }

        // LoginFile on its own.
        check("Windows path is C:\\hxi-login\\<file>, never Z:\\var\\folders",
              LoginFile.windowsPath(filename: "login-1234.json") == #"C:\hxi-login\login-1234.json"#)
        check("invalid filenames are refused",
              LoginFile.windowsPath(filename: "login-a b.json") == nil
              && LoginFile.windowsPath(filename: "../login-1.json") == nil
              && LoginFile.windowsPath(filename: "other.json") == nil
              && LoginFile.windowsPath(filename: "login-1.txt") == nil)

        let driveC = tmp.appendingPathComponent("unit/drive_c", isDirectory: true)
        try? fm.createDirectory(at: driveC, withIntermediateDirectories: true)
        let folder = driveC.appendingPathComponent(LoginFile.folderName, isDirectory: true)
        let win = LoginFile.write(user: "fixture", password: secret, in: folder)
        let local = win.flatMap { LoginFile.localURL(windowsPath: $0, in: folder) }
        check("login file written inside drive_c/hxi-login",
              win?.hasPrefix(#"C:\hxi-login\login-"#) == true
              && (local.map { fm.fileExists(atPath: $0.path) } ?? false))
        check("folder is 0700, file 0600", perms(folder) == 0o700 && local.map(perms) == 0o600)
        check("file holds username and password exactly",
              local.map(json) == ["username": "fixture", "password": secret])
        check("foreign, Z:, and traversal paths are rejected",
              LoginFile.localURL(windowsPath: #"Z:\var\folders\x\login-1.json"#, in: folder) == nil
              && LoginFile.localURL(windowsPath: #"C:\login-x.json"#, in: folder) == nil
              && LoginFile.localURL(windowsPath: #"C:\hxi-login\..\login-x.json"#, in: folder) == nil
              && LoginFile.localURL(windowsPath: #"C:\hxi-login\sub\login-x.json"#, in: folder) == nil)
        check("lowercase c:\\hxi-login\\ matches our file",
              win.flatMap { LoginFile.localURL(windowsPath: "c" + String($0.dropFirst()), in: folder) } == local)

        let openDirParent = tmp.appendingPathComponent("open/drive_c", isDirectory: true)
        let openFolder = openDirParent.appendingPathComponent(LoginFile.folderName, isDirectory: true)
        try? fm.createDirectory(at: openFolder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o755])
        check("a folder others can read is refused", LoginFile.write(user: "u", password: "p", in: openFolder) == nil)

        let linkParent = tmp.appendingPathComponent("link/drive_c", isDirectory: true)
        let realTarget = tmp.appendingPathComponent("real-target", isDirectory: true)
        try? fm.createDirectory(at: linkParent, withIntermediateDirectories: true)
        try? fm.createDirectory(at: realTarget, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let linkFolder = linkParent.appendingPathComponent(LoginFile.folderName, isDirectory: true)
        try? fm.createSymbolicLink(at: linkFolder, withDestinationURL: realTarget)
        check("a symlinked login folder is refused", LoginFile.write(user: "u", password: "p", in: linkFolder) == nil)

        check("strip drops --json-file and --json=",
              LoginFile.strip(from: "--server h --user u --json-file C:\\hxi-login\\login-1.json --hairpin")
                == "--server h --user u --hairpin"
              && LoginFile.strip(from: "--server h --json=C:\\hxi-login\\login-1.json") == "--server h")

        let loaderYes = tmp.appendingPathComponent("yes.exe"), loaderNo = tmp.appendingPathComponent("no.exe")
        fm.createFile(atPath: loaderYes.path, contents: Data("x --json-file y".utf8))
        fm.createFile(atPath: loaderNo.path, contents: Data("x --pass y".utf8))
        check("loader support read from the binary",
              LoginFile.supported(loader: loaderYes) && !LoginFile.supported(loader: loaderNo)
              && !LoginFile.supported(loader: tmp.appendingPathComponent("missing.exe")))

        // Play's account line, v4 (wrapper path contains a space, C:\ path does not).
        let (a, aProfile) = client("json", loaderBytes: "--json-file --json")
        let aFolder = LoginFile.folder(in: a)
        check("loader resolved from file = .\\\\bootloader\\\\…",
              Credentials.bootLoaderURL(in: a, profile: "horizonxi.ini")?.lastPathComponent == "horizon-loader.exe")
        let ok1 = Credentials.apply(user: "fixture", password: secret, to: a, profile: "horizonxi.ini",
                                    server: "play.horizonxi.com", options: ["--hairpin"])
        let text1 = read(aProfile)
        let cmd1 = text1.split(separator: "\n").first { $0.hasPrefix("command") }.map(String.init) ?? ""
        let file1 = LoginFile.value(in: cmd1).flatMap { LoginFile.localURL(windowsPath: $0, in: aFolder) }
        check("apply succeeds", ok1)
        check("command has --server, --user, --json-file C:\\hxi-login\\... and options in order",
              cmd1.hasPrefix(#"command     = --server play.horizonxi.com --user fixture --json-file C:\hxi-login\login-"#)
              && cmd1.hasSuffix(" --hairpin"))
        check("no password anywhere in the profile", !text1.contains(secret) && !cmd1.contains("--pass"))
        check("commented example left alone", text1.contains("; command = --server x --pass example"))
        check("the file it names holds the password", file1.map(json)?["password"] == secret)
        check("profile counts as having an account and exposes loginFileInUse",
              Credentials.bootHasAccount(in: a, profile: "horizonxi.ini")
              && Credentials.loginFileInUse(in: a, profile: "horizonxi.ini") == file1)

        let ok2 = Credentials.apply(user: "fixture", password: secret, to: a, profile: "horizonxi.ini",
                                    server: "play.horizonxi.com")
        let cmd2 = read(aProfile).split(separator: "\n").first { $0.hasPrefix("command") }.map(String.init) ?? ""
        let file2 = LoginFile.value(in: cmd2).flatMap { LoginFile.localURL(windowsPath: $0, in: aFolder) }
        check("the next Play writes a new file and deletes the old one",
              ok2 && file2 != nil && file2 != file1 && !fm.fileExists(atPath: file1?.path ?? "/")
              && fm.fileExists(atPath: file2?.path ?? "/"))

        // The file is gone (the loader was up): the next Play with no saved password drops it.
        LoginFile.remove(file2)
        let dropped = Credentials.dropMissingLoginFile("horizonxi.ini", in: a)
        let cmd3 = read(aProfile).split(separator: "\n").first { $0.hasPrefix("command") }.map(String.init) ?? ""
        check("a used login file is dropped from the command",
              dropped != nil && cmd3 == "command     = --server play.horizonxi.com --user fixture")
        check("then the profile has no account (the loader will ask)", !Credentials.bootHasAccount(in: a, profile: "horizonxi.ini"))
        check("nothing to drop a second time", Credentials.dropMissingLoginFile("horizonxi.ini", in: a) == nil)

        // A loader without the option keeps --pass, and no login folder is created.
        let (b, bProfile) = client("pass", loaderBytes: "--pass only")
        let okB = Credentials.apply(user: "fixture", password: "plain", to: b, profile: "horizonxi.ini",
                                    server: "h.example")
        check("old loader: --pass as before",
              okB && read(bProfile).contains("command     = --server h.example --user fixture --pass plain"))
        check("old loader: no login folder created", !fm.fileExists(atPath: LoginFile.folder(in: b).path))
        check("old loader: profile counts as having an account", Credentials.bootHasAccount(in: b, profile: "horizonxi.ini"))

        // Missing drive_c: falls back to --pass instead of inventing a fake drive_c.
        let (m, mProfile) = client("nodrivec", loaderBytes: "--json-file", makeDriveC: false)
        let okM = Credentials.apply(user: "fixture", password: "plain", to: m, profile: "horizonxi.ini",
                                    server: "h.example")
        check("missing drive_c: falls back to --pass and does not create drive_c",
              okM && read(mProfile).contains("command     = --server h.example --user fixture --pass plain")
              && !fm.fileExists(atPath: m.driveC.path))

        // Ashita v3 (Eden): boot_command in the XML.
        let (c, cProfile) = client("eden", v3: true, loaderBytes: "--json-file")
        check("v3 loader resolved from boot_file",
              Credentials.bootLoaderURL(in: c, profile: "Eden.ini")?.path
              == c.gameDir.appendingPathComponent("ffxi-bootmod/xiloader.exe").path)
        let okC = Credentials.apply(user: "fixture", password: secret, to: c, profile: "Eden.ini",
                                    server: "play.edenxi.com")
        let xml = read(cProfile)
        check("v3: boot_command carries --json-file C:\\hxi-login\\..., not the password",
              okC && xml.contains(#"<setting name="boot_command">--server play.edenxi.com --user fixture --json-file C:\hxi-login\login-"#)
              && !xml.contains("--pass") && !xml.contains("p@ss"))
        check("v3: counts as having an account", Credentials.bootHasAccount(in: c, profile: "Eden.ini"))

        // An absolute loader path is not guessed at.
        let (d, dProfile) = client("abs", loaderBytes: "--json-file")
        try? "[ashita.boot]\nfile        = C:\\\\x\\\\xiloader.exe\ncommand     = --server h\n"
            .write(to: dProfile, atomically: true, encoding: .utf8)
        check("absolute loader path: not resolved, so --pass",
              Credentials.bootLoaderURL(in: d, profile: "horizonxi.ini") == nil
              && Credentials.apply(user: "u", password: "p", to: d, profile: "horizonxi.ini", server: "h")
              && read(dProfile).contains("--pass p"))

        // Stale files: ours go, anything else stays.
        let other = folder.appendingPathComponent("keep.txt")
        fm.createFile(atPath: other.path, contents: Data())
        LoginFile.removeStale(olderThan: 0, in: folder)
        let left = (try? fm.contentsOfDirectory(atPath: folder.path)) ?? []
        check("removeStale deletes only login files", left == ["keep.txt"])

        // The installers' prefix is never the remembered install.
        let suite = "org.batesai.selftest.login-\(UUID().uuidString.prefix(6))"
        if let defaults = UserDefaults(suiteName: suite) {
            defaults.set("/x/FFXI on Mac Wine.app#prefix-installers", forKey: "install.last")
            let refused = Install.lastChosen(defaults) == nil
            defaults.set("/x/FFXI on Mac Wine.app#prefix10", forKey: "install.last")
            let kept = Install.lastChosen(defaults)?.prefixName == "prefix10"
            defaults.removePersistentDomain(forName: suite)
            check("remembered installers' prefix is ignored, a game prefix kept", refused && kept)
        } else {
            check("fixture defaults", false)
        }

        try? fm.removeItem(at: tmp)
        var failed = 0
        for (name, ok) in checks {
            print("  \(ok ? "ok  " : "FAIL") \(name)")
            if !ok { failed += 1 }
        }
        print(failed == 0 ? "login-file: \(checks.count)/\(checks.count) passed"
                          : "login-file: \(failed) of \(checks.count) FAILED")
        exit(failed == 0 ? 0 : 1)
    }
}
