import Foundation
import Security

/// Account handling. Remembered passwords live in a mode-600 Application Support JSON file and
/// are written to Ashita's mode-600 boot profile for autologin. The loader also receives the
/// password in its command line; see RELEASE-WHEN-STABLE.md for the unresolved exposure.
enum Credentials {
    private static let service = "org.batesai.horizonxi-on-mac"

    static var username: String {
        get { AppDefaults.store.string(forKey: "account.user") ?? "" }
        set { AppDefaults.store.set(newValue, forKey: "account.user") }
    }

    // Accounts are per server on LandSandBoat worlds, so remember which account name was last
    // used on each world and recall it when the user switches back. Falls back to the global
    // last-used name so existing installs keep their filled-in field.
    static func username(forWorld world: String) -> String {
        if let own = AppDefaults.store.string(forKey: "account.user.\(world)") { return own }
        return inheritsLegacyAccount(world) ? username : ""
    }

    /// May `world` use what the store kept before accounts were per world (the global
    /// `account.user`, a password under the bare account name)? Only HorizonXI, the one world the
    /// launcher played when those were written. b71: a world never played here (AscensionXI) came
    /// up with Daniel's HorizonXI name *and password* filled in, and Play would have sent both to
    /// that world's login server. A new world starts with empty fields instead.
    static func inheritsLegacyAccount(_ world: String) -> Bool { world.isEmpty || world == "HorizonXI" }

    /// An account name was saved for this world itself (not the global fallback above).
    static func hasSavedAccount(forWorld world: String) -> Bool {
        !(AppDefaults.store.string(forKey: "account.user.\(world)") ?? "").isEmpty
    }

    static func setUsername(_ name: String, forWorld world: String) {
        username = name
        AppDefaults.store.set(name, forKey: "account.user.\(world)")
    }

    static var remember: Bool {
        get { AppDefaults.store.bool(forKey: "account.remember") }
        set { AppDefaults.store.set(newValue, forKey: "account.remember") }
    }

    // MARK: - Stored password
    //
    // This used to live in the login Keychain, which prompted for the Keychain password on
    // startup after every single rebuild: the ACL is bound to the signing identity, and each
    // build gets a fresh ad-hoc signature. That prompt is also the only thing the Keychain was
    // buying here, because Ashita cannot take a password any other way than as cleartext on the
    // boot loader's command line -- the launcher writes it into `config/boot/<profile>.ini`
    // (mode 600) on every launch, so the secret is already on disk in the clear either way.
    // Storing it in the app's own support directory at mode 600 is the same exposure with no
    // prompt. If this ever ships with a stable Developer ID, the Keychain becomes worth it
    // again; until then it is a prompt for nothing.

    private static var storeURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("HorizonXI-on-Mac", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("accounts.json")
    }

    private static func load() -> [String: String] {
        guard let d = try? Data(contentsOf: storeURL),
              let m = try? JSONDecoder().decode([String: String].self, from: d) else { return [:] }
        return m
    }

    private static func store(_ m: [String: String]) {
        guard let d = try? JSONEncoder().encode(m) else { return }
        try? d.write(to: storeURL, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600],
                                               ofItemAtPath: storeURL.path)
    }

    /// Passwords are keyed per world AND user, because the same account name on two servers is
    /// two different accounts with two different passwords — keying on the name alone let a
    /// CatsEye login overwrite the HorizonXI password of an account with the same name
    /// (2026-08-19). The bare-username key survives as a read fallback for stores written before
    /// this.
    static func passwordKey(_ user: String, world: String) -> String {
        world.isEmpty ? user : "\(world)|\(user)"
    }

    static func savePassword(_ password: String, for user: String, world: String = "") {
        var m = load()
        let storageKey = passwordKey(user, world: world)
        if password.isEmpty { m.removeValue(forKey: storageKey) }
        else { m[storageKey] = password }
        store(m)
    }

    static func password(for user: String, world: String = "") -> String {
        let m = load()
        if let p = m[passwordKey(user, world: world)], !p.isEmpty { return p }
        if inheritsLegacyAccount(world), let p = m[user], !p.isEmpty { return p }
        return ""
    }

    static func deletePassword(for user: String) {
        var m = load()
        m.removeValue(forKey: user)
        store(m)
    }

    /// One-time pickup of a password already sitting in a boot profile, so moving to per-world
    /// storage does not silently present an empty password box. Reads only `--pass` from the live
    /// `command` line and adopts it under that world's key.
    static func adoptPasswordFromProfile(user: String, world: String, install: Install, profile: String) {
        let current = password(for: user, world: world)
        let url = install.gameDir.appendingPathComponent("config/boot/\(profile)")
        guard let text = readFile(at: url) else { return }
        guard let adoption = passwordAdoption(from: text, user: user, world: world,
                                              currentWorldPassword: current) else { return }
        savePassword(adoption.password, for: user, world: world)
    }

    static func passwordAdoption(from text: String, user: String, world: String,
                                 currentWorldPassword: String) -> (key: String, password: String)? {
        guard currentWorldPassword.isEmpty,
              let password = passwordInBootProfile(text) else { return nil }
        return (passwordKey(user, world: world), password)
    }

    private static func passwordInBootProfile(_ text: String) -> String? {
        for raw in text.split(separator: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.hasPrefix(";"), line.hasPrefix("command"),
                  let r = line.range(of: "--pass ") else { continue }
            let rest = line[r.upperBound...].trimmingCharacters(in: .whitespaces)
            let pass = rest.split(separator: " ").first.map(String.init) ?? ""
            return pass.isEmpty ? nil : pass
        }
        return nil
    }

    // MARK: - Ashita boot profile

    /// Write a file safely, falling back to headless shell copy if GUI process file write
    /// is denied by macOS TCC / Seatbelt sandbox on an external volume.
    @discardableResult
    static func writeFile(_ text: String, to target: URL) -> Bool {
        Bridge.writeFile(text, to: target)
    }

    /// Read a file safely, falling back to headless shell base64 read if GUI process file read
    /// is denied by macOS TCC / Seatbelt sandbox on an external volume.
    static func readFile(at url: URL) -> String? {
        Bridge.readFile(at: url)
    }

    /// Boot-profile read-modify-writes, one at a time. Each rewrites the whole file from what it
    /// read, and the window size is written back off the main actor (WindowMemory) while a
    /// further client's launch writes its account line on it; interleaved, the older account
    /// came back just before the new client read the profile.
    static let profileLock = NSLock()

    /// Make sure `config/boot/<profile>` exists, seeding it from a profile that already works.
    ///
    /// A boot profile is mostly graphics and input settings that have nothing to do with which
    /// server it points at, so copying the configured one and letting `apply` rewrite the single
    /// `command` line gives a new world the same working setup rather than Ashita's bare example.
    /// Needed for the local server, whose profile no HorizonXI install ships.
    ///
    /// A world with its own template (`Server.bootTemplate`: HorizonXI) is made from that instead,
    /// with the graphics the user saved for `world` (b64), and every new profile then boots the
    /// world's own loader when it is there (`loader`).
    @discardableResult
    static func ensureProfile(_ profile: String, in install: Install, loader: String = "",
                              template: String = "", host: String = "", world: String = "") -> Bool {
        let fm = FileManager.default
        let dir = install.gameDir.appendingPathComponent("config/boot")
        let name = install.bootProfileName(profile)
        let target = dir.appendingPathComponent(name)
        if fm.fileExists(atPath: target.path) { return true }

        // Ashita v3 client (Eden): seed from whichever <name>.xml its own installer shipped —
        // those already name the right loader and the right server, so only the credentials in
        // `boot_command` need rewriting afterwards. Prefer the largest window size on offer.
        if name.hasSuffix(".xml") {
            // Eden ships one XML per window size (Eden800600 / Eden1024768 / Eden1600900).
            // Pick the largest by the `window_x` each one declares — sorting the *names* picks
            // "Eden800600" because '8' sorts after '1', i.e. the smallest window.
            let xmls = ((try? fm.contentsOfDirectory(atPath: dir.path)) ?? [])
                .filter { $0.lowercased().hasSuffix(".xml") }.sorted()
            let widest = xmls.max { a, b in
                func width(_ n: String) -> Int {
                    guard let t = readFile(at: dir.appendingPathComponent(n))
                    else { return 0 }
                    return Int(xmlSetting("window_x", in: t) ?? "0") ?? 0
                }
                return width(a) < width(b)
            }
            // FFEra's client ships Ashita v3 with **no config folder at all** — v3 normally
            // writes its boot XML from its own GUI configurator, which is not a pathway here.
            // So when there is nothing to seed from, write a minimal one.
            let text: String
            if let seed = widest,
               let t = readFile(at: dir.appendingPathComponent(seed)) {
                text = t
            } else {
                text = v3Profile(loader: defaultLoaderName(in: install),
                                 folder: install.bootLoaderDir.lastPathComponent)
            }
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            guard writeFile(text, to: target) else { return false }
            return true
        }

        // HorizonXI's client ships no horizonxi.ini (their launcher writes it at Play), and
        // Ashita's examples boot the wrong loader: its own profile comes from the app (b61).
        // Without the template (a damaged bundle) the copies below still apply, and Play's
        // `prepareProfile` adds what HorizonXI needs.
        if name.hasSuffix(".ini"), var text = BootProfile.seed(template, for: install, host: host) {
            // The graphics the user saved for this world go in with it. Setup's fresh install on
            // 2026-10-15 got the template's 1920 × 1080 and 4096 textures while Daniel's own saved
            // 1280 × 720 / 512 never reached it, and the 8 GB Mac swapped. Only here, where the
            // file is being made: a profile that exists is the user's, and is not rewritten.
            if let g = GraphicsSettings.shared ?? GraphicsSettings.stored(forWorld: world) { text = g.applied(to: text) }
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            if writeFile(text, to: target) {
                fixBootLoader(profile, in: install, loader: loader)
                return true
            }
        }

        // Seed order: a profile the world's own installer shipped (any non-example .ini in the
        // folder), then HorizonXI's, then Ashita's examples. Whatever it came from, `file =` is
        // then made to name the boot loader that actually exists in this install's bootloader/
        // folder — a profile copied from horizonxi.ini into a CatsEye or Eden install would
        // otherwise try to run horizon-loader.exe, which is not there.
        var seeds = ["horizonxi.ini", "example-privateserver.ini", "example.ini"]
        if let kids = try? fm.contentsOfDirectory(atPath: dir.path) {
            let own = kids.filter { $0.hasSuffix(".ini") && !$0.hasPrefix("example") && $0 != "horizonxi.ini" }.sorted()
            seeds = own + seeds
        }
        for seed in seeds {
            let src = dir.appendingPathComponent(seed)
            guard fm.fileExists(atPath: src.path),
                  let text = readFile(at: src) else { continue }
            guard writeFile(text, to: target) else { continue }
            fixBootLoader(profile, in: install, loader: loader)
            return true
        }
        return false
    }


    /// The loader to boot when a client ships no profile naming one: whatever executable is
    /// actually sitting in this client's loader folder, preferring the names we know.
    static func defaultLoaderName(in install: Install) -> String {
        let present = ((try? FileManager.default.contentsOfDirectory(atPath: install.bootLoaderDir.path)) ?? [])
            .filter { $0.lowercased().hasSuffix(".exe") }
        return knownLoaders.first { k in present.contains { $0.caseInsensitiveCompare(k) == .orderedSame } }
            ?? present.sorted().first ?? "xiloader.exe"
    }

    /// A minimal Ashita v3 boot profile. Only the settings v3 actually reads at boot; the rest
    /// of its schema is display defaults it fills in itself. `boot_command` is rewritten with the
    /// account by `apply` before every launch, exactly as for a v4 `.ini`.
    static func v3Profile(loader: String, folder: String, width: Int = 1600, height: Int = 900) -> String {
        """
        <?xml version="1.0" encoding="utf-8" standalone="yes"?>
        <settings>
          <setting name="config_name">FFXI on Mac</setting>
          <setting name="pol_version">2</setting>
          <setting name="window_x">\(width)</setting>
          <setting name="window_y">\(height)</setting>
          <setting name="windowed">True</setting>
          <setting name="boot_file">.\\\(folder)\\\(loader)</setting>
          <setting name="boot_command"></setting>
          <setting name="startup_script">Default.txt</setting>
          <setting name="test_server">False</setting>
          <setting name="auto_close">False</setting>
          <setting name="show_border">True</setting>
          <setting name="unhook_mouse">True</setting>
          <setting name="startpos_x">-1</setting>
          <setting name="startpos_y">-1</setting>
          <setting name="background_x">\(width)</setting>
          <setting name="background_y">\(height)</setting>
          <setting name="menu_x">\(width)</setting>
          <setting name="menu_y">\(height)</setting>
          <setting name="language">2</setting>
          <setting name="log_level">4</setting>
        </settings>
        """
    }


    /// Boot loaders this launcher knows how to find, in preference order, when a profile names one
    /// that is not in the install.
    static let knownLoaders = BootProfile.knownLoaders

    /// Make `[ashita.boot] file =` name the loader to boot: the world's own (`loader`, see
    /// `Server.loader`) whenever it is in `bootloader/`, whatever the profile named; otherwise the
    /// profile's choice while it exists, or a known one that does. Returns "old -> new" when it
    /// changed the file.
    @discardableResult
    static func fixBootLoader(_ profile: String, in install: Install, loader: String = "") -> String? {
        let fm = FileManager.default
        let name = install.bootProfileName(profile)
        // v3 profiles are seeded from the world's own XML, which already names its own loader.
        guard name.hasSuffix(".ini") else { return nil }
        let url = install.gameDir.appendingPathComponent("config/boot/\(name)")
        profileLock.lock(); defer { profileLock.unlock() }
        guard let text = readFile(at: url) else { return nil }
        let present = ((try? fm.contentsOfDirectory(atPath: install.bootLoaderDir.path)) ?? [])
            .filter { $0.lowercased().hasSuffix(".exe") }
        let named = BootProfile.loaderName(in: text)
        guard let pick = BootProfile.loaderToName(named: named, present: present, worldLoader: loader),
              let out = BootProfile.withLoader(pick, in: text, addIfMissing: !loader.isEmpty,
                                               folder: install.bootLoaderDir.lastPathComponent),
              writeFile(out, to: url) else { return nil }
        return "\(named ?? "none") -> \(pick)"
    }

    /// Everything Play puts right in a world's boot profile before Ashita reads it (b61): the
    /// world's loader, the settings its template requires (`BootProfile.complete`), and XIPivot's
    /// overlay folder. Never a key the user set, never the account line. One line per change,
    /// for launcher.log -- none of it is anything the player has to know or do.
    static func prepareProfile(for server: Server, in install: Install) -> [String] {
        var said: [String] = []
        if let change = fixBootLoader(server.bootProfile, in: install, loader: server.loader) {
            said.append("boot profile: \(install.bootProfileName(server.bootProfile)) loader \(change)")
        }
        said += BootProfile.complete(server.bootProfile, in: install, template: server.bootTemplate,
                                     host: server.host)
        if let line = dropMissingLoginFile(server.bootProfile, in: install) { said.append(line) }
        return said
    }

    /// A boot command still naming a login file Play wrote that is gone (it is deleted once the
    /// loader is up) loses that option: the loader would stop at "file does not exist". This only
    /// matters when Play has no saved password to write a new one; then the loader asks for the
    /// account itself, as it does for any profile without one.
    static func dropMissingLoginFile(_ profile: String, in install: Install) -> String? {
        profileLock.lock(); defer { profileLock.unlock() }
        let folder = LoginFile.folder(in: install)
        let command = bootCommand(in: install, profile: profile)
        guard let value = LoginFile.value(in: command),
              let url = LoginFile.localURL(windowsPath: value, in: folder),
              !FileManager.default.fileExists(atPath: url.path),
              setBootCommand(LoginFile.strip(from: command).trimmingCharacters(in: .whitespaces),
                             in: install, profile: profile)
        else { return nil }
        return "boot profile: \(install.bootProfileName(profile)) dropped a used login file"
    }


    // MARK: - Ashita v3 boot profiles (XML)
    //
    // Eden's client is Ashita v3, whose boot config is
    //   <settings><setting name="boot_file">.\\ffxi-bootmod\\xiloader.exe</setting>
    //             <setting name="boot_command">--server play.edenxi.com</setting>...</settings>
    // rather than v4's `[ashita.boot] file = / command =` ini. Same two facts, different file
    // format, so everything below is the XML spelling of what the ini functions do. Rewritten
    // textually rather than through XMLDocument: these files are written by Ashita's own
    // configuration editor and round-tripping them through a parser reorders and re-indents the
    // whole thing for no reason.

    /// Value of `<setting name="key">…</setting>`, or nil.
    static func xmlSetting(_ key: String, in text: String) -> String? {
        guard let r = text.range(of: "<setting name=\"\(key)\">"),
              let end = text.range(of: "</setting>", range: r.upperBound..<text.endIndex)
        else { return nil }
        return String(text[r.upperBound..<end.lowerBound])
    }

    /// Replace `<setting name="key">…</setting>` in place. Returns nil when the key is absent —
    /// a v3 profile that does not declare the setting is not one we should be inventing keys in.
    static func xmlSetting(_ key: String, to value: String, in text: String) -> String? {
        guard let r = text.range(of: "<setting name=\"\(key)\">"),
              let end = text.range(of: "</setting>", range: r.upperBound..<text.endIndex)
        else { return nil }
        let escaped = value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
        return text.replacingCharacters(in: r.upperBound..<end.lowerBound, with: escaped)
    }

    /// Basename of the executable the profile boots (`[ashita.boot] file`), e.g. horizon-loader.exe.
    static func bootLoaderName(in install: Install, profile: String) -> String? {
        let name = install.bootProfileName(profile)
        let url = install.gameDir.appendingPathComponent("config/boot/\(name)")
        guard let text = readFile(at: url) else { return nil }
        if name.hasSuffix(".xml") {
            guard let v = xmlSetting("boot_file", in: text), !v.isEmpty else { return nil }
            let base = v.replacingOccurrences(of: "/", with: "\\")
                .split(separator: "\\").last.map(String.init) ?? v
            return base.isEmpty ? nil : base
        }
        // The `file` key of [ashita.boot] itself; `hasPrefix("file")` also took any other key that
        // happened to start with those letters, in whatever section came first.
        return BootProfile.loaderName(in: text)
    }

    /// The `--server` the profile's boot command really passes the loader, which is what a
    /// running client is filed under. `apply` rewrites it only when a user and password are set,
    /// so it can differ from the world's Host field.
    static func bootServer(in install: Install, profile: String) -> String? {
        option("--server", in: bootCommand(in: install, profile: profile))
    }

    /// The boot command carries both an account name and a password (or a one-time login file),
    /// so the loader logs in by itself. Without them it goes straight to its account menu, which
    /// nothing here can answer.
    static func bootHasAccount(in install: Install, profile: String) -> Bool {
        let command = bootCommand(in: install, profile: profile)
        return option("--user", in: command) != nil
            && (option("--pass", in: command) != nil || LoginFile.value(in: command) != nil)
    }

    /// The login file (`LoginFile`) the profile's boot command hands the loader, when it is one
    /// Play wrote inside `install.driveC/hxi-login`: what `Runner` deletes once the loader is up.
    static func loginFileInUse(in install: Install, profile: String) -> URL? {
        LoginFile.value(in: bootCommand(in: install, profile: profile))
            .flatMap { LoginFile.localURL(windowsPath: $0, in: LoginFile.folder(in: install)) }
    }

    /// The loader the profile boots, as a file in the client (`[ashita.boot] file`, v3
    /// `boot_file`), when it is given relative to the Ashita folder. Nil for an absolute Windows
    /// path or when the profile names none.
    static func bootLoaderURL(in install: Install, profile: String) -> URL? {
        let name = install.bootProfileName(profile)
        guard let text = readFile(at: install.gameDir.appendingPathComponent("config/boot/\(name)")) else { return nil }
        let raw = name.hasSuffix(".xml") ? xmlSetting("boot_file", in: text)
                                         : BootProfile.value("file", section: "ashita.boot", in: text)
        guard let raw, !raw.isEmpty, !raw.contains(":") else { return nil }
        let parts = raw.replacingOccurrences(of: "/", with: "\\").split(separator: "\\")
            .map(String.init).filter { !$0.isEmpty && $0 != "." }
        guard !parts.isEmpty, !parts.contains("..") else { return nil }
        return parts.reduce(install.gameDir) { $0.appendingPathComponent($1) }
    }

    /// The boot profile's live command line (v4 `command`, v3 `boot_command`), or "".
    private static func bootCommand(in install: Install, profile: String) -> String {
        let name = install.bootProfileName(profile)
        guard let text = readFile(at: install.gameDir.appendingPathComponent("config/boot/\(name)"))
        else { return "" }
        if name.hasSuffix(".xml") { return xmlSetting("boot_command", in: text) ?? "" }
        for raw in TextFile.lines(of: text) {
            let t = raw.trimmingCharacters(in: .whitespaces)
            guard !t.hasPrefix(";"), t.hasPrefix("command"), let eq = t.firstIndex(of: "=") else { continue }
            return String(t[t.index(after: eq)...])
        }
        return ""
    }

    /// The value `--key value` or `--key=value` gives in `command`, when it is not empty.
    static func option(_ key: String, in command: String) -> String? {
        let tokens = command.split(separator: " ").map(String.init)
        for (n, t) in tokens.enumerated() {
            if t == key, n + 1 < tokens.count, !tokens[n + 1].hasPrefix("--") { return tokens[n + 1] }
            if t.hasPrefix(key + "="), t.count > key.count + 1 { return String(t.dropFirst(key.count + 1)) }
        }
        return nil
    }

    /// Rewrite the `command = ...` line of the Ashita boot profile with these credentials.
    /// Returns false if the profile is missing or unwritable.
    ///
    /// `options` (`Server.loaderOptions`) go after the account: arguments the world's own profile
    /// passes its loader, which this line would otherwise drop (AscensionXI's `--hairpin`).
    ///
    /// The password goes in a one-time login file (`LoginFile`, issue #35) when the profile's
    /// loader takes `--json-file` and the prefix has a `drive_c`; only otherwise is `--pass` used.
    @discardableResult
    static func apply(user: String, password: String, to install: Install,
                      profile: String = "horizonxi.ini",
                      server: String = "play.horizonxi.com", options: [String] = []) -> Bool {
        let name = install.bootProfileName(profile)
        profileLock.lock(); defer { profileLock.unlock() }
        guard readFile(at: install.gameDir.appendingPathComponent("config/boot/\(name)")) != nil else { return false }
        let tail = options.isEmpty ? "" : " " + options.joined(separator: " ")
        let folder = LoginFile.folder(in: install)
        // The file a previous Play left the profile pointing at, if it is still there.
        let previous = LoginFile.value(in: bootCommand(in: install, profile: profile))
            .flatMap { LoginFile.localURL(windowsPath: $0, in: folder) }
        LoginFile.removeStale(in: folder)

        var secret = "--pass \(password)"
        var written: URL?
        if let loader = bootLoaderURL(in: install, profile: profile), LoginFile.supported(loader: loader),
           let win = LoginFile.write(user: user, password: password, in: folder) {
            secret = "\(LoginFile.option) \(win)"
            written = LoginFile.localURL(windowsPath: win, in: folder)
        }
        guard setBootCommand("--server \(server) --user \(user) \(secret)" + tail, in: install, profile: profile) else {
            LoginFile.remove(written)
            return false
        }
        if previous != written { LoginFile.remove(previous) }
        return true
    }

    /// The boot profile's live command line (v4 `command`, v3 `boot_command`) set to `command`.
    /// False when the profile is missing, has no live command line, or cannot be written.
    /// Callers hold `profileLock`.
    private static func setBootCommand(_ command: String, in install: Install, profile: String) -> Bool {
        let name = install.bootProfileName(profile)
        let url = install.gameDir.appendingPathComponent("config/boot/\(name)")
        guard var text = readFile(at: url) else { return false }

        if name.hasSuffix(".xml") {
            guard let out = xmlSetting("boot_command", to: command, in: text) else { return false }
            return writeFile(out, to: url)
        }

        let line = "command     = " + command
        var replaced = false
        let eol = TextFile.terminator(of: text)
        let lines = TextFile.lines(of: text).map { l -> String in
            // Only the live setting, never the commented examples.
            if !l.hasPrefix(";"), l.trimmingCharacters(in: .whitespaces).hasPrefix("command"),
               l.contains("=") , !replaced {
                replaced = true
                return line
            }
            return String(l)
        }
        text = TextFile.join(lines, terminator: eol)
        guard replaced else { return false }
        return writeFile(text, to: url)
    }

    /// Set `key = value` lines in the boot profile, leaving commented examples alone.
    /// Used for the per-renderer overrides — `behaviorflags.fpu_preserve` in particular.
    static func applyIniOverrides(_ overrides: [String: String], to install: Install,
                                  profile: String) {
        guard !overrides.isEmpty else { return }
        let name = install.bootProfileName(profile)
        // v3's XML has no `[ffxi.direct3d8]` section, so there is nothing to override there.
        guard name.hasSuffix(".ini") else { return }
        let url = install.gameDir.appendingPathComponent("config/boot/\(name)")
        profileLock.lock(); defer { profileLock.unlock() }
        guard let text = readFile(at: url) else { return }

        let eol = TextFile.terminator(of: text)
        let out = TextFile.lines(of: text).map { l -> String in
            let line = String(l)
            guard !line.hasPrefix(";"), line.contains("=") else { return line }
            let key = line.split(separator: "=", maxSplits: 1)[0]
                .trimmingCharacters(in: .whitespaces)
            guard let v = overrides[key] else { return line }
            // keep the column alignment the file already uses
            let pad = max(1, 48 - key.count)
            return key + String(repeating: " ", count: pad) + "= " + v
        }.joined(separator: eol)

        writeFile(out, to: url)
    }
}
