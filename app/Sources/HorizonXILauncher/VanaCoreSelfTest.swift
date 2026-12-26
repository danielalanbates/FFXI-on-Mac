// Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
// https://batesai.org · help@batesai.org
import Foundation

/// `--selftest-vanacore`: verifies VanaCore per-world eligibility policy, privacy-preserving INI
/// generation (`renderer=d3d11`, `dep=1`, `0700`/`0600`, symlink refusal), password scrubbing, DXMT
/// detection, and default-off opt-in storage. Offline; no downloads, Wine, or game servers.
extension Headless {
    @MainActor static func runVanaCoreSelfTest() -> Never {
        let fm = FileManager.default
        var checks: [(String, Bool)] = []
        func check(_ name: String, _ ok: Bool) { checks.append((name, ok)) }

        // Policy across all catalogued worlds (active builtins plus retired/non-LSB entries).
        let byName = Dictionary(uniqueKeysWithValues: Server.all.map { ($0.name, $0) })
        let mustAllow = [
            "CatsEyeXI", RetailWorld.olympus.world, "Local server", VanadreamsChannel.worldName,
            "Supernova", "OmicronXI", RetailWorld.moghouse.world, RetailWorld.levelDown.world,
            ScytheChannel.worldName, RetailWorld.legendary.world, "Eden", "ValhallaXI",
        ]
        let mustBlock = [
            "HorizonXI", "Phoenix XI", AscensionChannel.worldName, DriftwoodChannel.worldName,
            PegasusChannel.worldName, RetailWorld.mist.world, "Gaia XI", "FFEra", "Tabula Rasa XI",
        ]
        for name in mustAllow {
            let s = byName[name]
            check("policy allows \(name)", s.map { VanaCore.policy(for: $0).isAllowed } ?? false)
        }
        for name in mustBlock {
            let s = byName[name]
            check("policy blocks \(name)", s.map { !VanaCore.policy(for: $0).isAllowed } ?? false)
        }
        let custom = Server(name: "MyCustomLSB", host: "play.example.org", bootProfile: "custom.ini",
                            verified: false, note: "")
        if case .allowedUnlisted = VanaCore.policy(for: custom) {
            check("custom world with host is opt-in allowedUnlisted", true)
        } else {
            check("custom world with host is opt-in allowedUnlisted", false)
        }
        if case .supported = VanaCore.policy(for: byName["CatsEyeXI"]!),
           case .supported = VanaCore.policy(for: byName[RetailWorld.olympus.world]!) {
            check("CatsEyeXI and Olympus XI are marked supported", true)
        } else {
            check("CatsEyeXI and Olympus XI are marked supported", false)
        }

        // Default-off opt-in persistence.
        let suite = "org.batesai.selftest.vanacore-\(UUID().uuidString.prefix(6))"
        if let defaults = UserDefaults(suiteName: suite) {
            let initial = !VanaCore.isEnabled(for: "CatsEyeXI", defaults: defaults)
            VanaCore.setEnabled(true, for: "CatsEyeXI", defaults: defaults)
            let on = VanaCore.isEnabled(for: "CatsEyeXI", defaults: defaults)
                && !VanaCore.isEnabled(for: "HorizonXI", defaults: defaults)
            VanaCore.setEnabled(false, for: "CatsEyeXI", defaults: defaults)
            let off = !VanaCore.isEnabled(for: "CatsEyeXI", defaults: defaults)
            defaults.removePersistentDomain(forName: suite)
            check("opt-in defaults false and toggles per world", initial && on && off)
        } else {
            check("opt-in defaults false and toggles per world", false)
        }

        // Privacy-preserving filename.
        let f1 = VanaCore.profileFileName(user: "AlicePlayer")
        let f2 = VanaCore.profileFileName(user: "aliceplayer")
        check("profile filename is deterministic sha256-12 and hides username",
              f1 == f2 && f1.hasPrefix("vanacore.") && f1.hasSuffix(".ini")
              && f1.count == "vanacore.".count + 12 + ".ini".count
              && !f1.lowercased().contains("alice"))
        check("launchArguments passes --ini <filename>", VanaCore.launchArguments(iniFileName: f1) == ["--ini", f1])

        // Fixture filesystem checks.
        let tmp = fm.temporaryDirectory.appendingPathComponent("vanacore-selftest-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try? fm.createDirectory(at: tmp, withIntermediateDirectories: true)
        let inst = Install(wrapper: tmp.appendingPathComponent("Wine.app"), prefixName: "prefix")
        try? fm.createDirectory(at: inst.driveC, withIntermediateDirectories: true)
        let se = inst.driveC.appendingPathComponent("HorizonXI/SquareEnix", isDirectory: true)
        try? fm.createDirectory(at: se, withIntermediateDirectories: true)
        let server = byName[VanadreamsChannel.worldName] ?? custom
        var hairpinServer = server
        hairpinServer.loaderOptions = ["--hairpin"]

        func perms(_ u: URL) -> Int {
            ((try? fm.attributesOfItem(atPath: u.path))?[.posixPermissions] as? NSNumber)?.intValue ?? -1
        }
        let iniURL = VanaCore.writeConfig(server: hairpinServer, install: inst,
                                          user: "fixtureUser", password: "s3cr3t pass")
        let text = iniURL.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        check("writeConfig creates 0700 dir and 0600 ini",
              iniURL != nil && perms(VanaCore.installDir(in: inst)) == 0o700 && iniURL.map(perms) == 0o600)
        check("config selects renderer=d3d11, dep=1, autoclose=1, hairpin=1, never d3d12",
              text.contains("renderer=d3d11") && !text.contains("renderer=d3d12")
              && text.contains("dep=1") && text.contains("autoclose=1") && text.contains("hairpin=1")
              && text.contains("password=\"s3cr3t pass\""))
        if let iniURL {
            let scrubbed = VanaCore.scrubPassword(in: iniURL)
            let after = (try? String(contentsOf: iniURL, encoding: .utf8)) ?? ""
            check("scrubPassword removes password line and keeps settings",
                  scrubbed && !after.contains("s3cr3t") && !after.contains("password=")
                  && after.contains("renderer=d3d11") && after.contains("dep=1") && perms(iniURL) == 0o600)
        } else {
            check("scrubPassword removes password line and keeps settings", false)
        }

        // Unsafe characters rejected.
        check("password with quote or newline is refused",
              VanaCore.configText(server: server, install: inst, user: "u", password: "bad\"pass") == nil
              && VanaCore.configText(server: server, install: inst, user: "u", password: "bad\npass") == nil)

        // Symlinked folder refused.
        let linkParent = tmp.appendingPathComponent("link/drive_c", isDirectory: true)
        let realTarget = tmp.appendingPathComponent("target", isDirectory: true)
        try? fm.createDirectory(at: linkParent, withIntermediateDirectories: true)
        try? fm.createDirectory(at: realTarget, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let linkDir = linkParent.appendingPathComponent("VanaCore", isDirectory: true)
        try? fm.createSymbolicLink(at: linkDir, withDestinationURL: realTarget)
        check("symlinked VanaCore folder is refused",
              VanaCore.writeConfig(server: server, install: inst, user: "u", password: "p", folder: linkDir) == nil)

        // Missing drive_c refused.
        let noDriveC = Install(wrapper: tmp.appendingPathComponent("NoDrive.app"), prefixName: "prefix")
        check("missing drive_c is refused without creating it",
              VanaCore.writeConfig(server: server, install: noDriveC, user: "u", password: "p") == nil
              && !fm.fileExists(atPath: noDriveC.driveC.path))

        // DXMT probe.
        let wineBin = tmp.appendingPathComponent("wine/bin/wine")
        let dxmtDLL = tmp.appendingPathComponent("wine/lib/dxmt/i386-windows/d3d11.dll")
        check("hasDXMT is false without DLL", !VanaCore.hasDXMT(wine: wineBin))
        try? fm.createDirectory(at: dxmtDLL.deletingLastPathComponent(), withIntermediateDirectories: true)
        fm.createFile(atPath: dxmtDLL.path, contents: Data())
        check("hasDXMT is true with i386 DXMT d3d11.dll", VanaCore.hasDXMT(wine: wineBin))

        try? fm.removeItem(at: tmp)
        var failed = 0
        for (name, ok) in checks {
            print("  \(ok ? "ok  " : "FAIL") \(name)")
            if !ok { failed += 1 }
        }
        print(failed == 0 ? "vanacore: \(checks.count)/\(checks.count) passed"
                          : "vanacore: \(failed) of \(checks.count) FAILED")
        exit(failed == 0 ? 0 : 1)
    }
}
