// Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
// https://batesai.org · help@batesai.org
import Foundation
import CryptoKit
import Darwin

/// Optional support for VanaCore (https://github.com/CatsAndBoats/VanaCore, GPL-3.0-or-later) on
/// worlds that do not ban it. Kept opt-in (off by default) so existing Ashita + DXVK launches stay
/// untouched and playable.
///
/// Mac compatibility notes from CatsAndBoats/VanaCore `docs/mac-crossover.md`:
/// - Always write `renderer=d3d11` (never `d3d12`: MoltenVK lacks resource binding tier 2 and
///   Wine's `d3dcompiler_47` cannot compile SM 5.1).
/// - Always write `dep=1` (avoids 1-2 FPS on logos/agreement screens under macOS Wine).
/// - Fast Direct3D 11 requires i386 DXMT DLLs (`lib/dxmt/i386-windows/d3d11.dll`) in Wine;
///   otherwise Wine falls back to `wined3d`.
enum VanaCore {
    static let releaseTag = "v0.9.94"
    static let archiveURL = "https://github.com/CatsAndBoats/VanaCore/releases/download/v0.9.94/VanaCore-0.9.94.zip"
    static let exeSHA256 = "A6F094E77C3032857F9B766C38CFC81D2E2703B3B5625E06531EBCF6B06C9089"
    static let coreSHA256 = "E445CE8695E74A14C8678521428E76120BB93A1D01875CF7412CA53BEB154620"
    static let folderName = "VanaCore"
    static let enabledWorldsKey = "vanacore.enabledWorlds"

    enum Policy: Equatable {
        /// Officially supported or explicitly permissive (CatsEyeXI, Olympus XI, Local, Vanadreams).
        case supported(reason: String)
        /// No published allowlist or VanaCore ban found; opt-in with a reminder to check rules.
        case allowedUnlisted(note: String)
        /// Allowlisted server, pending staff approval, or no login host.
        case blocked(reason: String)

        var isAllowed: Bool {
            if case .blocked = self { return false }
            return true
        }

        var summary: String {
            switch self {
            case .supported(let reason): return reason
            case .allowedUnlisted(let note): return note
            case .blocked(let reason): return reason
            }
        }
    }

    /// Eligibility per world. Conservative on every server with a published allowlist or pending
    /// staff approval; opt-in on every world that supports VanaCore or publishes no ban.
    static func policy(for server: Server) -> Policy {
        if server.local {
            return .supported(reason: "Local LandSandBoat server — unrestricted.")
        }
        guard !server.host.trimmingCharacters(in: .whitespaces).isEmpty else {
            return .blocked(reason: "No login host configured.")
        }
        switch server.name {
        case "CatsEyeXI":
            return .supported(reason: "Officially supported by CatsEyeXI (CatsAndBoats/VanaCore).")
        case RetailWorld.olympus.world:
            return .supported(reason: "Olympus XI ships VanaCore beta.")
        case VanadreamsChannel.worldName:
            return .supported(reason: "Vanadreams allows custom addons and clients.")
        case "HorizonXI":
            return .blocked(reason: "HorizonXI enforces a strict approved list and launcher; VanaCore is not approved.")
        case "Phoenix XI":
            return .blocked(reason: "Phoenix XI restricts third-party tools pending staff approval.")
        case AscensionChannel.worldName:
            return .blocked(reason: "AscensionXI enforces an approved addon list.")
        case DriftwoodChannel.worldName:
            return .blocked(reason: "DriftwoodXI enforces an approved addon list.")
        case PegasusChannel.worldName:
            return .blocked(reason: "PegasusXI enforces an approved addon list.")
        case RetailWorld.mist.world:
            return .blocked(reason: "MistXI enforces an approved addon list.")
        case "Gaia XI":
            return .blocked(reason: "Gaia XI enforces an approved addon list.")
        case "FFEra":
            return .blocked(reason: "FFEra requires approval for unlisted tools.")
        default:
            return .allowedUnlisted(note: "No published ban found for \(server.name); verify server rules before playing.")
        }
    }

    // MARK: - Opt-in toggle (defaults to false)

    static func isEnabled(for world: String, defaults: UserDefaults = AppDefaults.store) -> Bool {
        let list = defaults.stringArray(forKey: enabledWorldsKey) ?? []
        return list.contains(world)
    }

    static func setEnabled(_ enabled: Bool, for world: String, defaults: UserDefaults = AppDefaults.store) {
        var set = Set(defaults.stringArray(forKey: enabledWorldsKey) ?? [])
        if enabled { set.insert(world) } else { set.remove(world) }
        defaults.set(Array(set).sorted(), forKey: enabledWorldsKey)
    }

    // MARK: - Paths and runtime checks

    static func installDir(in install: Install) -> URL {
        install.driveC.appendingPathComponent(folderName, isDirectory: true)
    }

    static func executableURL(in install: Install) -> URL {
        installDir(in: install).appendingPathComponent("VanaCore.exe")
    }

    static func isInstalled(in install: Install) -> Bool {
        let fm = FileManager.default
        let dir = installDir(in: install)
        return fm.fileExists(atPath: dir.appendingPathComponent("VanaCore.exe").path)
            && fm.fileExists(atPath: dir.appendingPathComponent("VanaCore.Core.dll").path)
    }

    /// True when the Wine bundle ships 32-bit DXMT (`lib/dxmt/i386-windows/d3d11.dll`), required
    /// for fast Metal-backed Direct3D 11 (`docs/mac-crossover.md`).
    static func hasDXMT(wine: URL) -> Bool {
        // `wine` is typically .../wine/bin/wine; walk up to the wine root.
        let root = wine.deletingLastPathComponent().deletingLastPathComponent()
        let candidates = [
            root.appendingPathComponent("lib/dxmt/i386-windows/d3d11.dll"),
            root.appendingPathComponent("lib32on64/dxmt/i386-windows/d3d11.dll"),
        ]
        return candidates.contains { FileManager.default.fileExists(atPath: $0.path) }
    }

    // MARK: - Privacy-preserving per-account INI (`vanacore.<sha256-12>.ini`)

    /// Matches CatsEyeXI launcher naming: first 12 hex digits of SHA-256 of the lowercased
    /// username, so logs and screenshots never expose account names.
    static func profileFileName(user: String) -> String {
        let digest = SHA256.hash(data: Data(user.trimmingCharacters(in: .whitespaces).lowercased().utf8))
        let hex = digest.prefix(6).map { String(format: "%02x", $0) }.joined()
        return "vanacore.\(hex).ini"
    }

    static func launchArguments(iniFileName: String) -> [String] {
        ["--ini", iniFileName]
    }

    private static func safeINIValue(_ raw: String) -> String? {
        guard !raw.contains("\0"), !raw.contains("\n"), !raw.contains("\r"), !raw.contains("\"")
        else { return nil }
        return raw
    }

    private static func isDirectory(followingSymlinks url: URL) -> Bool {
        var st = stat()
        return stat(url.path, &st) == 0 && (st.st_mode & S_IFMT) == S_IFDIR
    }

    private static func isPrivateDirectory(_ url: URL) -> Bool {
        var st = stat()
        return lstat(url.path, &st) == 0
            && (st.st_mode & S_IFMT) == S_IFDIR
            && st.st_uid == getuid()
            && (st.st_mode & 0o077) == 0
    }

    /// Build the macOS-safe INI text (`renderer=d3d11`, `dep=1`, `autoclose=1`). Returns nil if
    /// credentials contain characters unsafe for Win32 `GetPrivateProfileStringW` INI syntax.
    static func configText(server: Server, install: Install, user: String, password: String) -> String? {
        guard let host = safeINIValue(server.host.trimmingCharacters(in: .whitespaces)), !host.isEmpty else {
            return nil
        }
        let polPath = install.squareEnix.appendingPathComponent("PlayOnlineViewer")
        let ffxiPath = install.squareEnix.appendingPathComponent("FINAL FANTASY XI")
        guard let pol = safeINIValue(Install.winePath(polPath, driveC: install.driveC)),
              let ffxi = safeINIValue(Install.winePath(ffxiPath, driveC: install.driveC))
        else { return nil }

        var lines = [
            "; Generated by FFXI on Mac for VanaCore (macOS Wine settings)",
            "[client]",
            "pol=\(pol)",
            "ffxi=\(ffxi)",
            "dep=1",
            "autoclose=1",
            "",
            "[server]",
            "server=\(host)",
        ]
        if server.loaderOptions.contains("--hairpin") {
            lines.append("hairpin=1")
        }
        let trimmedUser = user.trimmingCharacters(in: .whitespaces)
        if !trimmedUser.isEmpty {
            guard let safeUser = safeINIValue(trimmedUser) else { return nil }
            lines.append("user=\(safeUser)")
        }
        if !password.isEmpty {
            guard let safePass = safeINIValue(password) else { return nil }
            lines.append("password=\"\(safePass)\"")
        }
        lines += [
            "",
            "[graphics]",
            // Direct3D 12 cannot run under macOS MoltenVK (missing resource binding tier 2 / SM 5.1).
            "renderer=d3d11",
            "",
        ]
        return lines.joined(separator: "\n")
    }

    /// Write a `0600` per-account INI inside a `0700` directory (`folder`), refusing symlinks or
    /// a missing `drive_c`. Returns the created file URL, or nil if anything failed safely.
    @discardableResult
    static func writeConfig(server: Server, install: Install, user: String, password: String,
                            folder: URL? = nil) -> URL? {
        guard let text = configText(server: server, install: install, user: user, password: password) else {
            return nil
        }
        let dir = folder ?? installDir(in: install)
        let parent = dir.deletingLastPathComponent()
        guard isDirectory(followingSymlinks: parent) else { return nil }
        var st = stat()
        if lstat(dir.path, &st) != 0 {
            guard mkdir(dir.path, 0o700) == 0 else { return nil }
        }
        guard isPrivateDirectory(dir) else { return nil }

        let url = dir.appendingPathComponent(profileFileName(user: user))
        // Remove any prior copy of our own hash-named INI before recreating with O_EXCL | O_NOFOLLOW.
        var existing = stat()
        if lstat(url.path, &existing) == 0 {
            guard (existing.st_mode & S_IFMT) == S_IFREG, existing.st_uid == getuid() else { return nil }
            try? FileManager.default.removeItem(at: url)
        }
        let data = Data(text.utf8)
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
            try? FileManager.default.removeItem(at: url)
            return nil
        }
        return url
    }

    /// Strip `password=` from a written VanaCore INI once VanaCore has read it, keeping all other
    /// settings intact.
    @discardableResult
    static func scrubPassword(in url: URL) -> Bool {
        var st = stat()
        guard lstat(url.path, &st) == 0, (st.st_mode & S_IFMT) == S_IFREG, st.st_uid == getuid(),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { return false }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).filter {
            !$0.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("password=")
        }
        let updated = lines.joined(separator: "\n")
        do {
            try updated.write(to: url, atomically: true, encoding: .utf8)
            chmod(url.path, 0o600)
            return true
        } catch {
            return false
        }
    }
}
