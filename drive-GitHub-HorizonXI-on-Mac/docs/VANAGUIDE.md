# Vanaguide wiring (LSB / unrestricted only)

| Item | Detail |
| --- | --- |
| Swift helper | `app/Sources/HorizonXILauncher/Guide.swift` (parallel to `Narration.swift`) |
| Pref toggle | Setup & Diagnostics → **Quest guide (Vanaguide, local LSB only)** (`PerfSettings.enableVanaguide`) |
| Load line | `/addon load vanaguide` + marker `# Vanaguide quest guide`, written **outside** `--HORIZON_ADDONS_*--` |
| Dest folder | `<game>/addons/Vanaguide` (same layout as `vanaguide/tools/install.sh`) |
| Policy | `Guide.allowed(by:)` — allow only the launcher's `.unrestricted` local LSB policy; refuse + scrub on unknown and allowlist worlds |
| Hosted servers | **Never** offer or auto-load. Ban risk; see `docs/ADDON-POLICY.md` and vanaguide `docs/SERVERS.md` |

## How to enable on local LandSandBoat

1. The launcher app bundles a Vanaguide snapshot at `Contents/Resources/Vanaguide`; a live checkout is only a development fallback.
2. In the launcher, select **Local server (LandSandBoat)** (unrestricted policy).
3. Turn on **Quest guide (Vanaguide, local LSB only)** under Setup & Diagnostics.
4. Press Play. Log should show `==> vanaguide: on (from …, via scripts/…)`.
5. In game: `/vg` (keyboard — Mac port mouse UI is limited; see `docs/MOUSE.md`).

## Source search order

1. Launcher bundle `Contents/Resources/Vanaguide` (versioned with the installed launcher)
2. Matching checkout under any `~/Library/CloudStorage/GoogleDrive-*/My Drive/Code` root:
   `GitHub/vanaguide/Vanaguide`, `GitHub/Vanaguide/Vanaguide`, `vanaguide/Vanaguide`, or
   `Vanaguide/Vanaguide`
3. iCloud `Code/Vanaguide/Vanaguide`, `Code/GitHub/vanaguide/Vanaguide`, or
   `Code/GitHub/Vanaguide/Vanaguide`
4. `~/Downloads/Vanaguide` or `~/Downloads/vanaguide/Vanaguide`

The launcher bundle includes both the Vanaguide Lua addon and the VanaVoice Lua addon. The
separate `/Applications/VanaVoice.app` speech engine/helper is still required for audible
narration; the launcher starts it when local-LSB narration is enabled. If the helper is missing,
the launcher can still install the bundled addon but reports that speech will not play.
Each app remains separately signed and independently usable.

## Verification limits

Offline suites last passed 2026-09-25 (VanaGuide: **1,831**, VanaVoice: **16**); the fixture-only
`zsh tools/test_local_guard.sh` passed **9/9**. No new live client test is claimed here.
`tools/guided_run.sh` uses GM teleports and quest-completion commands; `tools/guided_walk.sh`
uses server-side movement and can teleport long legs. Both remain regression-only, not
player-driven quest tests. Before writing to a game's command pipe, they require exactly one
`horizon-loader.exe` with `--server 127.0.0.1`, a healthy local LSB status, and the configured
local game directory. `/vg walk allow` remains a separate manual opt-in. Never use either
harness on a hosted server. A natural player-driven walkthrough and narrated cutscene remain
outstanding on local LSB.

## Relation to the old `lsb.txt` approach

Earlier Mac notes (`vanaguide/docs/INSTALL_MAC.md`) used a separate `scripts/lsb.txt` plus `script=` in `lsb.ini`. `Guide.swift` instead appends the load line to whichever script the boot profile already names (same resolution as VanaVoice), and removes it when the world is allowlisted. Prefer the launcher toggle going forward; do not put Vanaguide in shipped `addons/default.txt`.
