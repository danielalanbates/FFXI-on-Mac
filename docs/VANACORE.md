# VanaCore support (optional, beta)

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org · help@batesai.org

[VanaCore](https://github.com/CatsAndBoats/VanaCore) (GPL-3.0-or-later, created by Vekien and
Carver with the CatsEyeXI community) is a modern launcher and runtime for Final Fantasy XI that
replaces the game's Direct3D 8 renderer with Direct3D 11 (`renderer=d3d11`) or Direct3D 12, and
loads Ashita v4 / Windower plugins.

Per the owner directive (*"add VanaCore to any games that don't specifically ban it"*),
`VanaCore.swift` enables on-demand VanaCore install + macOS-safe configuration on every built-in
and custom world that does not enforce a restricting allowlist or pending staff approval. Existing
playable Ashita + DXVK launches are unchanged until live Wine launch testing completes (no dead
switch is exposed in the UI).

## Per-world policy (`VanaCore.policy(for:)`)

| World | Policy | Reason |
| --- | --- | --- |
| **CatsEyeXI** | Supported (opt-in) | Officially developed and supported by CatsEyeXI (`CatsAndBoats/VanaCore`) |
| **Olympus XI** | Supported (opt-in) | Ships VanaCore beta via `bobertdrake/olympus-xi-patch` (`vanacore-0.9`) |
| **Local server** | Supported (opt-in) | Local LandSandBoat world on this Mac — unrestricted |
| **Vanadreams** | Supported (opt-in) | Explicitly permits custom addons and clients (`fairywitch.ca`) |
| **Supernova, OmicronXI, Moghouse XI, LevelDown 99, Scythe, Legendary Relaunch, Eden, ValhallaXI** | Allowed, unlisted (opt-in) | No published VanaCore ban found; UI reminds players to verify rules before use |
| **Custom worlds (with host)** | Allowed, unlisted (opt-in) | No published ban known; verify server rules first |
| **HorizonXI** | **Blocked** | Strict approved allowlist and launcher; VanaCore is not approved |
| **Phoenix XI** | **Blocked** | Strict approved-addons policy; staff ruling pending |
| **AscensionXI, DriftwoodXI, PegasusXI, MistXI, Gaia XI, FFEra** | **Blocked** | Restricting approved addon/ruling lists; do not risk player accounts |
| **Tabula Rasa XI** | **Blocked** | Stopped / no login host |

## macOS Wine configuration (`docs/mac-crossover.md`)

Settings written by `VanaCore.writeConfig(...)`:

- **`renderer=d3d11`**: Direct3D 12 cannot run on macOS MoltenVK (lacks resource binding tier 2;
  Wine's `d3dcompiler_47` cannot compile SM 5.1).
- **`dep=1`**: Avoids 1–2 FPS logo/agreement screens under macOS Wine.
- **`autoclose=1`**: Closes VanaCore's console cleanly after normal game exit.
- **`hairpin=1`**: Set when `server.loaderOptions` includes `--hairpin`.
- **Privacy & permissions**: File is named `vanacore.<first 12 hex of SHA-256(lowercased user)>.ini`
  (matching CatsEyeXI's launcher), stored inside a `0700` directory with mode `0600`
  (`O_EXCL | O_NOFOLLOW`), symlink-refused. `VanaCore.scrubPassword` removes `password=` after
  launch.
- **DXMT requirement**: VanaCore's own benchmark (`docs/mac-crossover.md`, M5 Max + CrossOver 26.3,
  Southern San d'Oria) measured 14.5 fps (D3D8/wined3d) → **52.8 fps (D3D11/DXMT)** with four
  heavy Ashita plugins off. Without i386 DXMT DLLs (`lib/dxmt/i386-windows/d3d11.dll`), Wine falls
  back to slow `wined3d`. `VanaCore.hasDXMT(wine:)` checks for those DLLs.

## Distribution & licensing

No VanaCore binaries are committed to this repository or bundled inside `FFXI-on-Mac.app`.
`scripts/vanacore-install.sh` fetches upstream `CatsAndBoats/VanaCore` release `v0.9.94` on demand,
checks both `VanaCore.exe` and `VanaCore.Core.dll` against pinned SHA-256 hashes from
`VanaCore-core-sha256.json`, and preserves existing `vanacore*.ini`, `logs/`, and `addons/`.

## Verification status

| Check | Status |
| --- | --- |
| `--selftest-vanacore` (policy, SHA-256-12 naming, INI perms/symlinks, `renderer=d3d11`, `dep=1`, scrub, DXMT probe) | Verified offline |
| `scripts/vanacore-install.sh` syntax & offline synthetic zip SHA-256 verification | Verified offline |
| Live `VanaCore.exe` launch under `wine-cx-26.3.0-1` + DXMT + `/vana stats` | **Unverified** (requires mounted game drive & DXMT Wine runtime) |
| Runner launch-path switch when `VanaCore.isEnabled` is true | **Next step** after one live `wine-cx-26.3.0-1` test confirms DXMT & login succeed |
