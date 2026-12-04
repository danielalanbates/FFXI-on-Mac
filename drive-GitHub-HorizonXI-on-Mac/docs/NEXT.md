# What to do next, and what not to bother with

## Checkpoint — 2026-09-25 evening (30 FPS gate MET at 4K max)

- **Beta 44 measured in-world on local LSB at 3840x2160 max settings: avg 39.4 FPS,
  min 25.5, 94% of seconds at or above 30** (120 s steady-state, Northern San d'Oria,
  DXVK fps.csv; copy in `~/Downloads/hxi-fps-4kmax-beta44-2026-09-25.csv`).
- Two login blockers were found and fixed to get there:
  1. **DNS timeouts**: `ffxi00.pol.com`, `pp000.pol.com`, `macbookpro.lan` each burned ~45 s
     resolving. Fixed in the wine prefix hosts file
     (`prefix10/drive_c/windows/system32/drivers/etc/hosts`, all POL names -> 127.0.0.1).
     This lives in the INSTALL, not the repo — installer/docs should seed it.
  2. **LSB pending-session timeout**: first zone-in took ~61 s, LSB cleared it at 60.
     `settings/map.lua MAX_TIME_LASTUPDATE` raised 60 -> 300 on the local server.
- Also learned: the game reads `config/boot/lsb.ini` `[ffxi.registry]` directly; the launcher
  seeds it once and never overwrites, so `graphics.settings.localserver` defaults edits do
  nothing on an existing install. 4K max was applied by editing lsb.ini (720p backup:
  `lsb.ini.bak-720p-2026-09-25`). A locked/asleep screen throttles the client to <1 FPS —
  benchmarks and first zone-in need the display awake and the window unoccluded.
- Remaining release gates before the weekly GitHub build: normal play session survives,
  quit path clean, addons load. FPS gate is done.

## Checkpoint — 2026-09-25 (beta 44 built and installed)

- Beta 44 is now `/Applications/FFXI-on-Mac.app` (signature verifies). It contains the
  App.swift fix that skips the `patch.cfg` read on external volumes when the selected
  server (local LSB) has no client-version requirement — the suspected launch stall.
- Builds now run from `~/Downloads/hxi-build-workspace/HorizonXI-on-Mac/app` (SwiftPM's
  `git status` hangs on the Google Drive checkout). Drive repo stays the source of truth;
  rsync app/, scripts/, vendor/, addons/ plus sibling vanaguide/ and vanavoice/ before
  building. First bundle attempt failed on incomplete Vanaguide staging (missing
  `routing/`) — stage the full addon trees.
- `bundle.sh` CFBundleVersion bumped to 44 in both copies. Local LSB: db ready,
  world stopped, no game client running.
- Next (needs Daniel's GUI go-ahead): start LSB world, launch beta 44 with
  `FFXI_ON_MAC_FPSLOG=1`, capture in-world FPS at max settings; 30+ FPS sustained is
  the release gate. MoltenVK 1.4.2 A/B candidate staged at `~/Downloads/hxi-renderer-ab/`.

## Checkpoint — 2026-09-25 (stable release and 30 FPS priority)

- Daniel set 30+ in-world FPS as the current goal and paused the guide and narration projects
  until the client reaches a stable release. No hosted server addon testing is allowed.
- Beta 43 is now `/Applications/FFXI-on-Mac.app`; `/Applications/HorizonXI.app` build 21
  remains the untouched playable install. The beta's signature verifies. The bundle script now
  defaults to `/Applications` and keeps Swift build intermediates in Downloads.
- Removed 47 obsolete FFXI/VanaVoice `.app` bundles from Downloads. The old beta watchdog had
  exited before its bundle was removed. The local LSB world was started once and reported ready
  on `127.0.0.1`; no game client or hosted server was contacted.
- The current beta still has no in-world FPS measurement. The only available `fps.csv` is dated
  August 21 and cannot establish performance after macOS 27. The last beta launch was blocked
  while reading game data on `/Volumes/Games`; moving the beta to Applications has not yet been
  tested as a fix for that privacy gate.
- Staged upstream MoltenVK v1.4.2 under `~/Downloads/hxi-renderer-ab/moltenvk-1.4.2/` for a
  future A/B run. The release tar SHA-256 matches GitHub's published asset digest
  `f95765a6229cb7b915990a2890ce12ebe36a730b021545d3d52ae69ce4c4024e`, and the dylib
  has arm64 and x86_64 slices. The shared Wine runtime still points to its existing CrossOver
  MoltenVK; no renderer substitution has occurred. Source:
  https://github.com/KhronosGroup/MoltenVK/releases/tag/v1.4.2
- Next: one beta launch on local LSB with `FFXI_ON_MAC_FPSLOG=1`, capture a comparable in-world
  scene, and inspect FPS plus draws/submits. Do not cut a GitHub release until sustained 30+
  FPS and the remaining stability gates pass.

## Checkpoint — 2026-09-25 (FPS measurement beta; external-volume TCC gate)

- Added `FFXI_ON_MAC_FPSLOG_PATH` as an optional destination for the bundled DXVK one-second
  metrics CSV, preserving the pre-existing `fps.csv`. Built and ad-hoc signed beta **43** at
  `~/Downloads/hxi-beta-2026-09-25-fps43/FFXI-on-Mac.app`. Its source, installer, policy, profile,
  scrub, cursor, and disabled-addon headless checks pass. Build **42** was superseded and archived
  under `~/Downloads/archive/app-builds/`.
- A local-only `.app` attempt with beta 43 reached the Play flow but stopped before Wine. A process
  sample shows the main thread blocked in `ClientVersion.installed()` while opening the external
  game-data file `FINAL FANTASY XI/patch.cfg` on `/Volumes/Games`. macOS has not granted this
  Downloads beta access to that external volume. The FPS CSV therefore contains no new run data;
  the only existing CSV is dated **2026-08-21** and its later samples are approximately **8–9 FPS**,
  which does not measure the current renderer setup.
- Changed `LocalServer.refreshAsync()` to treat a responding `127.0.0.1:54231` login socket as a
  ready local server before reading mounted-volume status files. This compiles in beta 43, but its
  live effect was not reached because the later client-version read blocks first. Local LSB's four
  services remain running on loopback; no hosted server was contacted. No game client is running.
- To continue, the user must grant the Downloads beta access to `/Volumes/Games` through the macOS
  Files & Folders / Removable Volumes permission or Full Disk Access. Do not automate System
  Settings or attempt another launch until this access is granted. Then launch beta 43 once with
  `FFXI_ON_MAC_FPSLOG=1` and `FFXI_ON_MAC_FPSLOG_PATH` set to a `Z:\Users\...\Downloads\...csv`
  path; compare its per-second FPS/draw/submit rows in the same local LSB scene. If FPS remains
  low, investigate renderer submission next. Upstream MoltenVK is newer, but Gcenx's latest
  macOS-specific DXVK release is still the 2023 1.10.3 repack; don't replace renderer assets until
  there is an isolated reversible A/B path.
- `/Applications/HorizonXI.app` remains build **21**, unchanged. Beta 43 remains in Downloads,
  unsigned by Developer ID and unpublished. Do not treat the old Metal-stall diagnosis as confirmed
  until the current build produces FPS samples and a comparable in-world measurement.
- Handoff state: the blocked beta 43 process was stopped; no FFXI client, Wine, or x87 sidecar is
  running. VanaVoice and the four local LSB services were left as they were; no hosted server was
  contacted. Temporary launch environment overrides were removed. The next AI must wait for the
  user to grant beta 43 removable-volume access in System Settings, then run one measured local
  `.app` session. Do not try to bypass macOS privacy permissions or repeatedly relaunch while the
  permission is missing.

## Checkpoint — 2026-09-25 (fps regression diagnosed: Metal 4 submission, NOT x87)

Daniel reported ~1 fps after the macOS 27 update (was ~60). Diagnosed by measurement, no guessing:

| layer | test | result | verdict |
|---|---|---|---|
| x87 emulation | `drive_c/x87real.exe` under wine, cooperative sidecar via `ROSETTA_X87_PATH` | 0.382 s vs 38.238 s stock (~100x); sidecar confirmed attached to `horizon-loader.exe` | **healthy — not the regression** |
| frame-thread CPU | `ps -M` on horizon-loader in-world | hot thread ~34 s system vs ~4 s user, state "stuck" | not compute-bound |
| GPU | `ioreg -c IOAccelerator` Device Utilization | 18–19% | not GPU/fill-rate bound |
| wine sync | relaunch `WINEMSYNC=0 WINEESYNC=0` | identical stall | not mach-semaphore |
| GPU driver | `log show` for AGX/GPU faults | none | GPU not crashing/recovering |

**Conclusion:** the frame thread blocks in the kernel on Metal command submission/completion while
the GPU sits idle. The wrapper bundles an old MoltenVK (reports only Vulkan 1.0–1.2) + DXVK 1.10.3
+ Apple D3DMetal; macOS 27 ships **Metal 4**, which broke efficient submission for that stack. This
is the whole regression — the historic x87 wall is fully resolved and stays resolved.

**Fix path (real asset update — local LSB only, never hosted):**
1. Update the renderer stack: newer MoltenVK built against the macOS 27 SDK, and/or newer DXVK, or
   Apple's current D3DMetal (Game Porting Toolkit).
2. A/B the launcher's two renderer paths under Metal 4 (`Metal / DXVK` vs D3DMetal) — one may
   already submit acceptably; the launcher log line `renderer: ...` shows which is active.
3. Iterate without the full client: CPU side proven by the 2-line `x87real.exe` wine run above; GPU
   side measured by `ps -M <horizon-loader>` system-vs-user + `ioreg` GPU util in-world.

Runtime is on internal disk and boots to gameplay; only the renderer speed remains. Do not ship a
GitHub .app until this is fixed and verified in-world on local LSB.


## Checkpoint — 2026-09-25 (playability restored: internal runtime; login blocker is server-side)

- After the macOS 27 update, the installed launcher (ad-hoc signed) lost TCC access to /Volumes/x10:
  it could not write the boot ini and wine failed `dlopen ntdll.so` ("file system sandbox blocked
  open()"), so every launch died instantly. The shell could read x10 fine — per-app TCC only.
- Fix: the runtime now lives on the internal disk at
  `~/Library/Application Support/BatesAI/ffxi-runtime/` (wine-coop + siku.app, minus the unused
  prefix-installers/prefix32, which were left as empty dirs). `install.prefix`/`install.last`
  defaults point there. `/Volumes/Games/FFXI` is now a real directory whose wine-coop and siku.app
  entries link to the internal copies; everything else still links to x10. The old symlink is kept
  at `/Volumes/Games/FFXI-x10-link`. Beware: `BatesAI/ffxi-runtime` was previously a symlink to the
  x10 "Mac Offload" dir — the first copy silently went x10→x10 before this was caught.
- Verified end-to-end with a single deliberate `FFXI-on-Mac --play` run: wineboot on the internal
  prefix, "re-pointed 94 dylib links", Ashita 4.3.1.2 injected, horizon-loader reached
  play.horizonxi.com. **The only remaining failure is server-side: "login refused: Invalid
  username or password"** for danielbates — stale password, 2FA, or a temporary lockout from the
  day's failed attempts. Do NOT retry automated logins; only Daniel can resolve credentials.
  All verification processes were shut down cleanly; only the pre-existing LSB watchdog remains.
- Internal disk was left at ~8.4 GB free — at the floor. Reclaim space before further internal
  copies (candidates: SharedSupport/prefix 698M if confirmed unused, or move archives to x10).
- VanaGuide Rescue Drill offline simulation is now fully green: fixed the sword-trade fixture to
  move the world to Ruillont (zone 193) before the trade, `luajit tools/test_offline.lua` passes
  **1,831/1,831**. Doc counts updated in both repos.


## Checkpoint — 2026-09-25 (San d'Oria M2-1 Rescue Drill in progress)

- Added `../vanaguide/Vanaguide/guides/sandoria_mission_2_1.lua` and registered it in the addon.
  It covers Ambrotien acceptance, La Theine's rescue drill dialogue sequence, Ruillont's random
  instruction, the conditional guard choice, sword trade, Rescue Training Certificate key item
  65, and mission turn-in. The three rescue dialogues and player actions are explicit manual
  checkpoints; no interaction automation is used.
- Local LSB `npc_list` Unix-socket queries confirmed nine guide markers: Augevinne, Deaufrain,
  Equesobillot, Galaihaurat, Laurisse, Narvecaint, Ruillont, Vicorpasse, and Yaucevouchat.
  Equesobillot's arrow was corrected to exact x/z `-286.48,287.82`. LSB source confirms key item
  65 and that Ruillont's instruction randomly selects one of three guards.
- Expanded the guide's offline simulation and read-only NPC SQL audit, but neither has passed yet.
  The Drive File Provider repeatedly stalls opening repository files; a bounded offline-suite run
  timed out with an empty log, and copying the source to Downloads also stalled. Syntax-only Lua
  and zsh checks pass. Do not treat this route as tested or release-ready until
  `luajit tools/test_offline.lua`, the SQL audit, and `./scripts/test-addons.sh` all complete.
- `/Applications/HorizonXI.app` remains build **21**. The older build **40** candidate is still
  ad-hoc signed in Downloads and predates this mission; it is not installed or published. Local
  LSB was healthy on the last status check; no game client was started, no quest was played, and
  no hosted server was contacted. Preserve the release gates in `RELEASE-WHEN-STABLE.md`.

## Checkpoint — 2026-09-25 (San d'Oria M1-3 Save the Children, build 40 candidate)

- Added the next sequential San d'Oria mission from local LSB source: Ambrotien acceptance,
  required Arnau briefing, Ghelsba Outpost battlefield, server-awarded Orcish Hut Key 157,
  Hut Door event, and Ambrotien turn-in. BCNM and dialogue steps stay explicit manual checkpoints;
  no GM automation substitutes for natural completion.
- Added local-source offline coverage for route order, accepted/completed mission flags, all
  three exact NPC/door markers, the key-item gate, and manual checkpoints. VanaGuide now passes
  **1,743 assertions**. The read-only local SQL audit checks Arnau and Hut Door coordinates.
- `./scripts/test-addons.sh` passes with **1,743** VanaGuide assertions, local-only guards **9/9**,
  path guards **3/3**, VanaVoice **16/16**, and all launcher policy/install/profile/scrub/off
  fixtures. Captured output is `$HOME/Downloads/hxi-test-artifacts/test-addons-sandoria-m1-3.log`;
  exit status **0**. No game client or server was started.
- Built ad-hoc signed build **40** at
  `$HOME/Downloads/FFXI-on-Mac-candidate-2026-09-25-sandoria-mission-1-3/FFXI-on-Mac.app`.
  Strict codesign verification passes, the new route and VanaVoice source compare to their
  checkouts, addon licenses are bundled, and all nine launcher self-tests pass. It is not
  notarized or installed. Build 39 is archived at
  `$HOME/Downloads/archive/app-builds/FFXI-on-Mac-build39-candidate-2026-09-25-exact-npc-arrows/`.
  Keep `/Applications/HorizonXI.app` at build **21** until live local walkthrough and release
  stability gates pass.

## Checkpoint — 2026-09-25 (NPC waypoint precision, build 39 candidate)

- Matched authored arrows to exact selected local LSB NPC spawn positions: Ambrotien, Cleades,
  Cid, Balasiel, Janshura-Rashura, Hakkuru-Rinkuru, Apururu, and Pore-Ohre. Added offline tests
  for coordinates and zero-distance targets and expanded the read-only SQL audit to assert nine
  named NPC rows, alongside the existing spawn/drop checks.
- `luajit tools/test_offline.lua` passes **1,702/1,702**; Python quest-generator tests pass **2/2**;
  local NPC/objective SQL audit passes. `./scripts/test-addons.sh` passes the full offline gate;
  no client was started and no gameplay packets were sent.
- Built ad-hoc signed build **39** at
  `$HOME/Downloads/FFXI-on-Mac-candidate-2026-09-25-exact-npc-arrows/FFXI-on-Mac.app`. Strict
  signature verification and all nine bundled launcher self-tests pass; the updated route files
  compare byte-for-byte to source and licenses are bundled. Build 38 is archived at
  `$HOME/Downloads/archive/app-builds/FFXI-on-Mac-build38-candidate-2026-09-25-world-password-migration/`.
  Keep `/Applications/HorizonXI.app` at build **21** until live local gameplay and stability are
  verified.

## Checkpoint — 2026-09-25 (credential migration and disclosure, build 38 candidate)

- Fixed migration of a remembered password from an Ashita boot profile: it now saves against the
  selected world and username instead of writing the password to the legacy global username key.
  This prevents the profile's credential from becoming a fallback for a same-named account on a
  different server. Added headless regression checks for per-world key isolation, parsing an
  active credential, and ignoring commented command lines.
- `./scripts/test-addons.sh` passes, including the three new launcher fixture checks; all nine
  bundled launcher suites pass individually in the packaged candidate. No credentials were
  read, changed, or logged by these tests.
- Corrected the launcher password tooltip, credentials code comment, packaging guide, announcement,
  and handoff: Remember me uses mode-600 Application Support and boot-profile files, while the
  loader command line remains visible to same-user processes. This is not Keychain storage.
- Reconciled stale “current test count” documentation: `docs/VANAGUIDE.md` now reports VanaGuide
  **1,675** and VanaVoice **16**; `../vanaguide/docs/VERIFICATION.md` matches. Fresh LuaJIT,
  Python generator, both-repo whitespace, and read-only local objective-marker audits pass.
- Built ad-hoc signed build **38** at
  `$HOME/Downloads/FFXI-on-Mac-candidate-2026-09-25-world-password-migration/FFXI-on-Mac.app`.
  Strict signature validation passes; both VanaGuide and VanaVoice resources are bundled. It is
  not notarized or installed. Build 35 is archived under
  `$HOME/Downloads/archive/app-builds/FFXI-on-Mac-build35-candidate-2026-09-25-endracion-marker/`.
  `/Applications/HorizonXI.app` remains build **21** with a valid signature.
- This does not fix the broader issue that the loader reads the password from a plaintext boot
  profile and receives it on its command line. Natural local-LSB quest progression, arrow
  following, audible cutscene capture, and full launcher stability gates are also unverified.
  No client/server gameplay was performed, and no hosted server was contacted. Do not install or
  publish build 38 until the release gates in `RELEASE-WHEN-STABLE.md` pass.

## Checkpoint — 2026-09-25 (verified NPC markers, build 35 candidate)

- Corrected the A Squire's Test item marker to `POS|2.9,-99.3`, matching the local LSB level
  11-13 Spook row at x=2.9, y=-0.6, z=-99.3. `POS` stores x/z, not a height coordinate; the
  previous marker's trailing `20` was incorrectly being interpreted as a radius. The local
  `mob_droplist` confirms item 940 at 15%; the Crypt Ghost alternative remains source-derived.
- VanaGuide offline walkthrough passes **1,675/1,675**, including explicit checks for the
  Spook, Makarim, Naji, and all four Fetich objective arrows' coordinates and arrival behavior;
  Python generator fixtures pass **2/2**
  with `ResourceWarning` treated as an error. `./scripts/test-addons.sh` passes all addon,
  local-only guard, cursor, bundle-source, tail, and launcher policy/install/profile/scrub/off
  fixtures. `git diff --check` passes.
- Added an opt-in end-to-end narrator gate: `VV_E2E_RENDER=1 ./scripts/test-addons.sh`. It
  builds a Downloads-only VanaVoice helper candidate with `VV_INSTALL=0`, runs the Lua addon
  fixture to emit actual `Cid: Take a look at this.` JSONL, consumes it through `AddonTail`,
  starts the installed local Piper model, and verifies a nonempty RIFF/WAVE output. It does not
  start FFXI, play sound, download anything, or contact any server. The current output is
  `$HOME/Downloads/hxi-test-artifacts/vanavoice-addon-e2e/render/captured-dialogue.wav` (98 KB).
  The helper smoke uses `VV_TEST_DATA_DIR` to keep its config/logs in Downloads and
  `VV_TEST_ENGINE_HOME` to read the installed model without copying it. Use the packaged `.app`
  executable rather than the raw SwiftPM binary: `Bundle.main` must find the bundled
  `vanavoice-engine.py` resource for the local Piper process to start.
- Hardened both guarded client walkthrough harnesses: their default reports/screenshots now go
  to `$HOME/Downloads/vanaguide-results/`, caller paths must resolve inside Downloads, and
  symlink escapes are rejected. Three focused path fixtures pass. The harness still requires a
  player-started local client and healthy local LSB before it can send commands.
- Corrected Bastok M1-1's Zeruhn Report arrow from the older mission-script comment to Makarim's
  exact local `npc_list` x/z (-60.92, -333.29); the note now identifies Rasmus as a fallback at
  (-11.67, 70.78). The guide explicitly targets Makarim, whose mission event grants key item 1.
- Tightened the Naji turn-in arrow to its local `npc_list` x/z (66.9, -4.6), rather than the
  older rounded mission-script comment that placed it about nine yalms away.
- Tightened the San d'Oria M1-1 Endracion turn-in arrow to the exact local `npc_list` x/z
  (-112.82, -37.19); offline checks verify both the coordinate and zero-distance arrival.
- Rechecked all four authored kill/objective markers against concrete local `mob_spawn_points`
  rows and `mob_droplist`: Spook, Orcish Fodder, Ding Bats, and Amber Quadav all align with the
  local target spawn(s); the offline suite now has explicit coordinate and arrow-distance checks
  for all four Bastok Fetich item steps.
- Added `../vanaguide/tools/audit_local_objective_markers.sh`, a repeatable read-only local `xidb`
  Unix-socket audit. It filters placeholder spawns, enforces that each of the four K-route markers
  is within 1 yalm of a concrete spawn, asserts all seven expected item-drop rates exactly, and
  now verifies Endracion's exact local `npc_list` coordinate. It passes; it sends no client or
  server packets and is separate from the offline addon gate.
- Built a fresh ad-hoc signed build-**35** candidate at
  `$HOME/Downloads/FFXI-on-Mac-candidate-2026-09-25-endracion-marker/FFXI-on-Mac.app`.
  Its embedded quest guide matches source, both licenses are present and match their checkouts,
  strict signature verification passes, and each of nine launcher headless suites passes alone.
  It is not notarized or installed. Superseded build 32 and build 33 candidates are archived at
  `$HOME/Downloads/archive/app-builds/FFXI-on-Mac-build32-candidate-2026-09-25-squire-waypoint/`
  and `$HOME/Downloads/archive/app-builds/FFXI-on-Mac-build33-candidate-2026-09-25-npc-markers/`.
  `/Applications/HorizonXI.app` remains build **21** and `/Applications/VanaVoice.app` remains
  **1.5**. A read-only `./scripts/lsb-server.sh status` reports `dbReady=1`, `running=1`, and
  all four local services up (`xi_connect`, `xi_search`, `xi_world`, `xi_map`); its existing
  watchdog remains active.
- These are local static DB and offline/candidate checks only. No FFXI client was started, no
  quest/gameplay test was sent to the local server, and no hosted server was contacted. Natural
  local-LSB quest progression, arrow-following/turn-in, and captured cutscene narration through
  audible playback remain unverified. Do not install or publish build 35 until those stability
  and gameplay gates in `RELEASE-WHEN-STABLE.md` pass.

## Checkpoint — 2026-09-25 (addon JSONL through speech render)

- Added `--captured-line-wav <Downloads-folder> [addon-dialogue.jsonl]` to the VanaVoice helper.
  It passes the first record in a supplied addon-format JSONL through `AddonTail`, then through
  installed local Piper and AVAudioEngine's offline renderer at the saved narration volume. It
  never starts FFXI or plays audio; with no input file it creates a synthetic Cid record.
- Ran the current Lua addon fixture with `VV_TEST_SINK` set under Downloads (**16/16**), then fed
  its emitted file into a fresh candidate at
  `$HOME/Downloads/VanaVoice-candidate-2026-09-25-addon-e2e-current/VanaVoice.app`. Tail logging
  shows the actual first Lua record (`Cid: Take a look at this.`) was parsed; Piper rendered a
  2.20-second mono 22,050 Hz / 16-bit WAV with peak −4.4 dBFS. Candidate policy/install and tail
  tests pass; ad-hoc signature verifies, and addon/license resources match source.
- The full `./scripts/test-addons.sh` passes against the current three-repo worktrees. This proves
  addon serialization → Swift tail parsing → local neural synthesis → offline WAV output, not
  delivery from a running FFXI cutscene, device playback, or guide gameplay. Installed launcher
  and helper apps remain unchanged; no game client or hosted server was used.
- Archived the superseded synthetic-only helper candidate and its Swift scratch under
  `$HOME/Downloads/archive/app-builds/VanaVoice-candidate-2026-09-25-capture-smoke-before-jsonl-fix/`.

## Checkpoint — 2026-09-25 (fresh VanaVoice helper candidate)

- Rebuilt the current `../vanavoice` sources to
  `$HOME/Downloads/VanaVoice-candidate-2026-09-25-current/VanaVoice.app` with `VV_INSTALL=0`.
  It is version **1.5**, ad-hoc signed, and not notarized or installed. Strict signature
  verification passes; addon source and license match the checkout.
- The candidate's `--selftest-install` world-policy fixtures and `--selftest-tail` framing tests
  pass. Its own `--narrator-wav` smoke test starts installed local Piper `en_US-ryan-high` and
  writes a 4.20-second mono 22,050 Hz / 16-bit WAV to
  `$HOME/Downloads/hxi-test-artifacts/vanavoice-render-current/narrator.wav`; `ffmpeg` finds
  non-silent signal with peak −4.4 dBFS. No audio was played and the engine/model were not
  downloaded.
- `/Applications/VanaVoice.app` remains untouched. These checks prove the current packaged
  helper's policy, tail framing, local synthesis, and offline rendering, not dialogue capture,
  actual output-device playback, or timing during a real local-LSB cutscene.

## Checkpoint — 2026-09-25 (quest generator test hygiene)

- Closed quest-source generator file handles with context managers after focused Python tests
  exposed `ResourceWarning`s. Added `.gitignore` rules for Python cache/bytecode so offline
  generator tests do not leave cache files reported as source changes.
- `PYTHONWARNINGS='error::ResourceWarning' PYTHONDONTWRITEBYTECODE=1 python3 -m unittest
  tools/test_gen_quests.py` passes **2/2**; `luajit tools/test_offline.lua` passes **1,650/1,650**.
  `git diff --check` passes. No game client or server was started; quest and route checks remain
  stubs and do not establish live LSB behavior.

## Checkpoint — 2026-09-25 (VanaVoice offline narrator render)

- Ran the packaged Downloads helper with `--narrator-wav` to render a sentence through the
  installed local Piper engine and AVAudioEngine's offline graph, using the user's configured
  narration volume. Piper reported ready with `en_US-ryan-high`; the result is
  `$HOME/Downloads/hxi-test-artifacts/vanavoice-render/narrator.wav` (4.10 seconds, mono,
  22,050 Hz, 16-bit). `ffmpeg` measured non-silent output (mean −20.8 dBFS, peak −4.4 dBFS).
- No sound was played, no engine/model was downloaded, and no FFXI client or server was contacted.
  This confirms local TTS and WAV rendering only; it does not verify audio-device playback,
  dialogue capture from a real cutscene, or narration timing in-game.

## Checkpoint — 2026-09-25 (local-only winecursor launcher wiring)

- Added `addons/winecursor/winecursor.lua` for the previously verified cursor-visibility fix,
  recorded it in `addons/default.txt`, and wired `CursorFix.prepare` into local-world launch.
  The launcher bundle includes the addon resource. Local unrestricted profiles receive the copied
  addon and startup line; unknown/allowlist profiles are scrubbed. Removed `ShowCursor`/`SetCursor`
  handling from diagnostic `mousediag`; risky synthetic click-message injection remains there,
  off by default.
- Added a 43-assertion LuaJIT stub test for cursor-count clamping, arrow setup, and per-frame
  cursor setting. Wired it into `./scripts/test-addons.sh` with checks that the default load line
  exists and the extracted API calls are absent from `mousediag`. The fixture and both addon
  syntax checks pass. This is not a fresh visual test under Wine; it requires a future local
  client session. Do not enable synthetic click injection by default.
- Launcher policy fixture proves local staging, active-profile load line, and HorizonXI-policy
  cleanup plus unknown-policy scrubbing; `scripts/test-bundle-guards.sh` rejects an incomplete
  cursor source. The full
  `./scripts/test-addons.sh` gate passed with VanaGuide 1,650/1,650, local-only guards 9/9,
  cursor fixture 43 assertions, VanaVoice 16/16, tail framing 6/6, and all launcher fixtures.
- Built an ad-hoc signed build-31 candidate at
  `$HOME/Downloads/FFXI-on-Mac-candidate-2026-09-25/FFXI-on-Mac.app`; strict signature check
  passes, its bundled `winecursor.lua` matches source, and its own nine headless launcher
  self-tests pass using bundled resources, including local install plus unknown/allowlist cleanup
  for VanaVoice, Vanaguide, and winecursor. Installed apps remain unchanged.
  No game or server was started: fresh in-game cursor visibility and ImGui clicks remain
  unverified, and the shell-to-game command bridge remains diagnostic-only in `mousediag`.

## Checkpoint — 2026-09-25 (Squire timed-marker retry regression)

- Extended the Squire's Test II offline walkthrough to cover timer-expiry recovery: after reaching
  the second marker, `/vg back` returns to the fixed first-marker interaction, the arrow points
  back to that marker, and manual confirmation restores the second-marker objective.
- `./scripts/test-addons.sh` passes with VanaGuide **1,650/1,650**, local-only command guards
  **9/9**, bundle source guards **2/2**, VanaVoice **16/16**, tail framing **6/6**, and every
  launcher policy/source/staging/profile/scrub/install/off self-test. This simulates guide cursor
  and location logic only; it does not wait for the 30-second timer or interact with the
  quest/server/client. No game or server was started for this regression.

## Checkpoint — 2026-09-25 (isolated VanaVoice helper candidate)

- The installed helper `/Applications/VanaVoice.app` is version **1.5**, signature-valid. Updated
  `../vanavoice/mac/bundle.sh` so its app and Swift scratch default under Downloads, added a
  `VV_INSTALL=0` candidate path, and package the VanaVoice license into `Contents/Resources`.
- Built current VanaVoice sources to
  `$HOME/Downloads/VanaVoice-build-2026-09-25/VanaVoice.app` with `VV_INSTALL=0`. The candidate
  is version **1.5**, ad-hoc signed, and its `vanavoice.lua`, engine/installer scripts, and
  license match the source tree. Installer world-policy fixtures pass and `--selftest-tail`
  passes all **6/6** framing checks. No audio was played or claimed verified.
- Moved the previous VanaVoice helper candidate into
  `$HOME/Downloads/archive/app-builds/VanaVoice-byte-safe-candidate-2026-09-25/`.
- `/Applications/VanaVoice.app` remains unchanged at version **1.5**. Candidate is not Developer
  ID signed, notarized, installed, or published. The launcher build-31 candidate remains in
  Downloads; `/Applications/HorizonXI.app` remains build **21**. No game/client was started, and
  no server was contacted. Natural local-LSB cutscene capture/audio and guide quest progression
  remain required before changing either installed app or publishing.

## Checkpoint — 2026-09-25 (build 31 Downloads candidate)

- Ran `./scripts/test-addons.sh` against the current three-repo worktrees before packaging:
  VanaGuide **1,644/1,644**, local-only harness fixtures **9/9**, bundle-source rejection **2/2**,
  VanaVoice addon **16/16**, and the installer/tailer/launcher policy, source, staging, profile,
  scrub, local-install, and disabled-toggle checks all passed.
- Built `$HOME/Downloads/FFXI-on-Mac-build/FFXI-on-Mac.app` as build **31**. Strict deep
  ad-hoc signature verification passes; the bundled VanaGuide/VanaVoice source files and both
  license files match their checkouts. The candidate executable passes all eight bundled
  headless policy/source/staging/profile/scrub/install/off suites. It is ad-hoc signed, not
  Developer ID signed or notarized, and is not installed or published.
- Moved the superseded build-30 Downloads candidate to
  `$HOME/Downloads/archive/app-builds/FFXI-on-Mac-guides-build30-candidate-2026-09-25/`.
  `/Applications/HorizonXI.app` remains build **21** with a valid existing install; no game
  client was started. Only the local LSB watchdog is running; offline tests did not connect to
  it or contact any hosted world.
- Natural player-driven local-LSB quest progression and audible cutscene capture remain
  unverified, as do the multi-cold-launch, mouse, window-close, max-settings frame-rate, and
  normal-session stability gates. Keep build 31 in Downloads until those checks can be completed;
  do not install it or publish it as a stable release yet.

## Checkpoint — 2026-09-25 (Downloads-only bundle defaults)

- Redirected `app/bundle.sh`'s default candidate output to
  `$HOME/Downloads/FFXI-on-Mac-build`, keeping generated app bundles out of the Google Drive
  source tree. The one-time installer now looks for/builds that same candidate, and
  `scripts/package.sh` defaults its disk image to Downloads and creates its build/staging scratch
  directories there too. Explicit output-directory overrides remain available for bundle/package
  destinations.
- Made bundle creation fail before staging if a required VanaGuide local module or the VanaVoice
  entry file is missing. The required source paths were checked against the sibling checkouts;
  zsh syntax checks and `git diff --check` pass. No bundle was built, no app was installed, and no
  app/client process was touched in this checkpoint.
- Added a fixture-only bundle guard test: with a stub executable, incomplete guide and voice input
  trees both fail before any `.app` staging. The integrated `./scripts/test-addons.sh` gate passes
  with those two new cases, VanaGuide **1,644/1,644**, local-only guards **9/9**, VanaVoice
  **16/16**, tail framing, and all launcher policy/install/profile/scrub/on/off checks.
- `/Applications/HorizonXI.app` remains untouched. Current candidate **30** remains stale with
  respect to current addon source. The complete offline addon gate passed after these changes;
  rerun it again before building a candidate.

## Checkpoint — 2026-09-25 (reject incomplete addon source snapshots)

- Hardened launcher source discovery: it now skips an incomplete VanaGuide checkout and keeps
  searching for a complete bundled/Drive/fallback snapshot instead of selecting a folder merely
  because `Vanaguide.lua` exists. The check covers required local core, guide, routing, UI, and
  data modules, including the gear/drop/NM/vendor data used by lookups. VanaVoice remains a
  single-file addon; its `common` module is supplied by Ashita.
- Added `--selftest-addon-source` with scratch fixtures for partial and complete VanaGuide and
  VanaVoice trees; wired it into `./scripts/test-addons.sh`. The full gate passes, including
  VanaGuide **1,644/1,644**, local harness guards **9/9**, VanaVoice **16/16**, addon-tail,
  launcher policy, source validation, staging, profile, scrub, install, and off-toggle tests.
  `git diff --check` passes. Generated quest bytecode was moved outside the checkout.
- Tests use scratch/temporary files only: no game client was started, and no server was contacted
  by the test suite. The existing local LSB watchdog remains running; no hosted world was used.
  Installed build **21** and candidate **30** were untouched. Natural in-game quest and narrated
  cutscene checks and the client stability gates remain required before install/release.

## Checkpoint — 2026-09-25 (integrated addon gate rerun)

- Re-ran `./scripts/test-addons.sh` from the launcher repo. VanaGuide passes **1,644/1,644**;
  local-only harness guards pass **9/9**; VanaVoice addon fixtures pass **16/16**; installer
  world-policy fixtures pass; tail framing fixtures pass **6/6**; and all launcher policy,
  staging/install, active boot-profile, scrub, addon-enable, and addon-disable self-tests pass.
- The only observed compiler diagnostics are existing Swift warnings in `App.swift`,
  `LocalServer.swift`, and `Runner.swift`; no errors. Python generator testing creates a pyc in
  its source checkout, which was moved to `/tmp/hxi-test-artifacts/` after the run.
- This is still offline/temporary-file evidence only. No client was started and no server was
  contacted by the test script; the pre-existing local LSB watchdog remains running. No hosted
  world was contacted. Installed build **21** remains unchanged; candidate **30** remains stale.
  Natural local-LSB quest and audible cutscene verification, then launcher stability criteria,
  remain necessary before install or public release.

## Checkpoint — 2026-09-25 (fixed checkpoint test and semantics)

- Clarified `FIXED||` in `../vanaguide/docs/GUIDE_FORMAT.md`: a fixed step never advances from
  game-state conditions or waypoint arrival; `/vg next` / Done is the explicit release action.
  Added an offline progression regression verifying a POS-targeted fixed step remains active at
  zero distance and advances only after manual confirmation.
- VanaGuide offline suite passes **1,644/1,644**, including Python generator fixtures **2/2**;
  `git diff --check` passes. The generator leaves a Python cache artifact outside the checkout.
- This does not validate the server's timed-marker interaction or real quest play. No game,
  client, or server was started. Installed build **21** remains untouched; build **30** is stale
  relative to the current source worktree and must not be installed or published. Next meaningful
  proof still requires an authorized, player-driven local-LSB quest and narrated cutscene session.
  Never test addons on hosted servers.

## Checkpoint — 2026-09-25 (Squire trial timed-marker checkpoint)

- Fixed the Squire's Test II route: arrival at the first Ordelles ??? now completes the waypoint
  but does not auto-skip the interaction step. The step uses `FIXED` and retains the first-marker
  arrow until the player examines the pool, then `/vg next` advances to the second marker. Its
  note emphasizes the local LSB script's 30-second timer. The route still does not run a timer or
  automate marker interaction; expired attempts can use `/vg back` to retry.
- Added three offline assertions for the fixed manual checkpoint, its marker arrow, and remaining
  on that checkpoint at zero distance. VanaGuide passes **1,638/1,638**, Python generator fixture
  **2/2**, and local-only guard **9/9**. `./scripts/test-addons.sh` passes end-to-end, including
  launcher install, policy, profile, scrub, and both addon-off fixtures. No game/client or server
  was started.
- The active Vanaguide checkout contains extensive unrelated uncommitted changes, including the
  prior quest-location generator work. The Downloads build-30 candidate therefore remains stale
  relative to the guide checkout; do not repackage from an unreviewed tree or publish it. The
  installed app remains build **21**. Natural quest/arrow/turn-in and narrated cutscene testing on
  local LSB, plus the client stability gates, remain outstanding. Never test on hosted servers.

## Checkpoint — 2026-09-25 (quest source location coverage)

- Extended the sibling VanaGuide generator to retain all parsed `!pos` markers from the first
  40 header lines of each recognized local LSB quest as separate `locations` data. Existing
  `npc`/coordinate fields still use the first marker, preserving the current generated-guide
  arrow target; secondary markers are reference-only and are not guessed as turn-ins.
- Regenerated 505 quest records from the local `~/Games/lsb/server` checkout; 345 existing
  primary markers remain and are now represented in `locations`, and multi-marker quests retain
  their additional labeled NPC/objective points. Added a temporary-source generator fixture that
  verifies multiple coordinates serialize without relabeling the giver. Python fixtures pass
  **2/2**; VanaGuide offline Lua suite passes **1,635/1,635** including the generator fixture;
  local-only harness guards pass **9/9**.
- These are source/data and offline checks only; they do not demonstrate that any secondary
  marker is an interaction or turn-in target in game. No client was launched and no server state
  changed. Existing unrelated VanaGuide changes remain in the dirty checkout; no commit or
  publication was made, and build-30's embedded guide is now stale relative to the checkout.
- After review of that sibling worktree, rebuild a Downloads candidate from its selected commit.
  Natural local-LSB quest, arrow, turn-in and VanaVoice audio verification remains required;
  never test these addons on hosted servers.

## Checkpoint — 2026-09-25 (personal-data and script-path audit)

- Audited tracked paths for account stores, database passwords, private keys, mobile provisioning
  profiles, and Ashita boot `.ini`/`.xml` files; none are tracked. No mail address or obvious
  literal secret was found in source/docs. Added ignore coverage for boot-profile subtrees, `.env`
  variants, and a `secrets/` directory; verified representative paths with `git check-ignore`.
- Replaced hardcoded `/Users/daniel/...` roots in build/benchmark/renderer helper scripts with
  `$HOME` defaults and optional environment overrides (`HXI_WORKSPACE`, `HXI_WRAPPER`, `HXI_REPO`,
  `HXI_PREFIX`, `HXI_GAME_DATA`, etc.). Python syntax and zsh syntax checks pass; static search
  finds no remaining literal `/Users/daniel/` references in scripts.
- Reviewed the benchmark helpers before validating: several launch, keyboard-drive, and process
  termination actions against the game, so they were deliberately not run. No game or server was
  started. `git diff --check` passes.
- This is a working-tree privacy/portability audit, not a release audit; older committed history
  was not rewritten. Existing machine-specific paths in prior commits may remain in history.

## Checkpoint — 2026-09-25 (disabled Vanaguide cleanup)

- Fixed `Guide.prepare`: when the local-LSB guide toggle is disabled, the launcher now removes
  both the managed startup line/marker and a previously copied `addons/Vanaguide` tree. Previously
  stale guide files remained installed (though no load line was retained).
- Fixed the matching `Narration.prepare` path so turning the narrator off also removes its
  launcher-managed addon folder; it leaves the speech helper and shared temporary dialogue queue
  untouched.
- Added four-check `--selftest-guide-disabled` and five-check `--selftest-narration-disabled`
  fixtures. They verify addon files and load-line markers are removed, user commands remain,
  logging is accurate, and disabled narration neither creates a queue nor starts a helper.
  `./scripts/test-addons.sh` passes end-to-end: VanaGuide **1,635/1,635**, local-only guard
  **9/9**, VanaVoice **16/16**, and all launcher policy/install/profile/scrub/install/off fixtures.
- Rebuilt build **30** in Downloads. Its strict ad-hoc signature verifies; candidate guide-off
  **4/4** and narrator-off **5/5** self-tests pass. It is not installed or published. No game
  was launched and no server was contacted; only offline temporary files were used.
- The installed `/Applications/HorizonXI.app` remains build **21**. Do not install or publish
  until natural local-LSB quest/audio play and the stable-client gates are verified.

## Checkpoint — 2026-09-25 (VanaVoice addon retransmit suppression)

- In sibling `vanavoice/addon/vanavoice/vanavoice.lua`, added a two-second exact-signature
  suppression window keyed by `(speaker, cleaned text)`. This targets rapid client retransmits;
  it does not suppress the same text from different speakers, and older repeats remain eligible.
- Added two isolated offline addon cases: same-speaker duplicate suppression and same text from
  two speakers. `luajit addon/tests/test_addon.lua` passes **16/16**. This does not prove actual
  cutscene retransmit timing or speech playback in Ashita.
- Rebuilt build **30** only in Downloads from current source. The embedded narrator Lua is
  byte-for-byte current and contains the new filter; the Vanaguide entry source matches its
  checkout. Strict ad-hoc signature passes, and candidate policy **8/8**, install **6/6**, and
  scrub **6/6** headless checks pass. No game client or server was started.
- The installed `/Applications/HorizonXI.app` remains build **21**. Candidate is not Developer ID
  signed/notarized or published. Both sibling checkouts contain pre-existing unrelated uncommitted
  changes; review and release deliberately rather than publishing broad working-tree commits.
- Next: perform local-only natural quest/audio verification when GUI interaction is authorized;
  verify in-client that legitimate same-speaker repeated dialogue is not over-suppressed. Keep
  hosted worlds refused and scrubbed.

## Checkpoint — 2026-09-25 (fresh offline suite and local-server readiness)

- Rechecked `zsh scripts/lsb-server.sh status`: MariaDB and LSB report ready, with
  `xi_connect`, `xi_search`, `xi_world`, and `xi_map` running. This is a readiness check only;
  no client connected and no game/server state was changed.
- Reran `./scripts/test-addons.sh`: VanaGuide **1,635/1,635**, local-only guard **9/9**, VanaVoice
  **14/14**, installer policy/tailer checks passed, and launcher policy **8/8**, installer **3/3**,
  profile **12/12**, scrub **6/6**, and install **6/6** passed. Re-ran the five launcher fixtures
  directly from the completed scratch build as well; all passed. No hosted server was contacted.
- `git diff --check` is clean. No source behavior changed in this checkpoint. The installed app
  remains `/Applications/HorizonXI.app` build **21**; build **30** remains an ad-hoc Downloads
  candidate only.
- The next meaningful proof still requires an authorized local-only GUI session: naturally play
  through a supported sequential quest, confirm server-backed steps/arrow/items/turn-in, and hear
  cutscene narration. The user has not authorized GUI control in this session, so do not launch the
  client or claim those gates passed. Then complete the multi-cold-launch/mouse/frame-rate/session
  stability checks before installing or publishing.

## Checkpoint — 2026-09-25 (offline local addon install flow)

- Added `--selftest-addon-install` to exercise the real local-policy `Narration.prepare` and
  `Guide.prepare` install path against a fully temporary game/profile tree. An injected no-op
  helper callback proves the test does not launch the narrator process; it also checks both addon
  installs, active boot-script lines, preservation of user script/default content, and isolated
  speech-queue storage. All **6/6** assertions pass.
- `./scripts/test-addons.sh` passes: VanaGuide **1,635/1,635**, local-only guard **9/9**, VanaVoice
  **14/14**, launcher world-policy **8/8**, installer **3/3**, boot-profile **12/12**, scrub
  **6/6**, and local addon install **6/6**.
- Refreshed the build **30** Downloads candidate after the source change. Strict ad-hoc signature
  verification and candidate install, policy, installer, profile, and scrub self-tests all pass.
  The candidate is not Developer ID signed/notarized, installed, or published. The installed
  `/Applications/HorizonXI.app` remains build **21**.
- No game client or server was started. Hosted servers were not contacted. Natural quest/audio
  verification and the documented stability gates remain required before installation or release.

## Checkpoint — 2026-09-25 (direct allowlist scrub verification)

- Added `--selftest-addon-scrub` to exercise actual `Narration.prepare` and `Guide.prepare` behavior
  using temporary game files, not only their `allowed(by:)` policy helpers. For both `.unknown`
  and a hosted allowlist, it proves VanaVoice and Vanaguide folders are removed, their load lines
  are removed from the active `lsb.ini` → `lsb.txt` script, and a player's unrelated command is
  preserved. The fixture passes **6/6**.
- `./scripts/test-addons.sh` passes: VanaGuide **1,635/1,635**, local-only guard **9/9**, VanaVoice
  **14/14**, launcher world-policy **8/8**, installer **3/3**, boot-profile **12/12**, and scrub
  **6/6**. No game or server was started; the policy fixtures use only temporary files.
- Refreshed build **30** candidate in Downloads. Strict ad-hoc codesign passes, embedded mission
  guide and narrator addon match source, and all four launcher candidate self-tests pass. It is not
  Developer ID signed/notarized and is not installed or published. `/Applications/HorizonXI.app`
  remains signed build **21**.
- Fault-injected a second package attempt with an invalid signing identity against that existing
  Downloads candidate. `bundle.sh` failed at signing as expected; the previous build-30 app still
  exists, its strict signature still verifies, and no staging bundle remains. This verifies the
  staged-build failure path preserves the last candidate instead of leaving a partial app.
- Still required: authorized natural quest and audible cutscene verification on local LSB, multiple
  normal/cold sessions and the remaining stability checks before installing a new current app or
  publishing. Never test addons on hosted servers.

## Checkpoint — 2026-09-25 (per-world addon script management)

- Fixed the Addons screen to scan and update the active server's actual Ashita startup script,
  resolved from that world's boot profile via the same `script=` / `boot_script` parser used by
  narration and Vanaguide. Previously it always used `scripts/default.txt`, so addon changes
  silently missed profiles such as local LSB's `lsb.ini` → `lsb.txt`. Profile reads now use the
  launcher's sandbox-aware file fallback.
- Kept `vanavoice` and `Vanaguide` out of the generic AddonSuite list because their dedicated
  launcher toggles own them. When AddonSuite first adopts a user's unmarked script, it preserves
  those startup lines outside its managed blocks so generic addon Apply cannot override the
  narrator/guide preferences.
- Added `--selftest-addon-profile` and wired it into `./scripts/test-addons.sh`. Its fixture proves
  `lsb.ini` resolves to `lsb.txt`, scanning detects a regular addon but not the two dedicated
  addons, disable/re-enable applies to the active script, dedicated load lines survive adoption,
  and `default.txt` remains unchanged. It also verifies the v3 `eden.ini` → `eden.xml` →
  `eden-start.txt` path. All **12/12** profile assertions pass. Full suite
  passes with VanaGuide **1,635/1,635**, local-only guard **9/9**, VanaVoice **14/14**, launcher
  policy **8/8**, installer **3/3**, and profile **12/12**.
- Refreshed the staged Downloads candidate at
  `$HOME/Downloads/FFXI-on-Mac-guides-build30-candidate-2026-09-25/FFXI-on-Mac.app`; it includes
  the current boot-profile and managed-addon fixes. Build **30** has a valid strict ad-hoc signature, both addon
  licenses, and current VanaGuide/VanaVoice resources verified against source. Candidate policy,
  installer and profile self-tests pass. It is not Developer ID signed or notarized.
- `/Applications/HorizonXI.app` remains signature-valid build **21**. No client or server was
  started and no hosted server was contacted. The candidate is not installed or published; live
  local-LSB quest/audio playback, multi-session stability and official release gates remain open.

## Checkpoint — 2026-09-25 (Windurst M1-2)

- Added `Windurst - The Heart of the Matter` to Vanaguide. It follows mission acceptance,
  Apururu's six Dark Mana Orbs, Pore-Ohre's Southeastern Star Charm, the six Magical Gizmo
  placements, the gate, six glowing orbs, the East Sarutabaruta Cardian scene, and Apururu's
  completion. The local LSB mission script confirms the item ordering and scene branches; the six
  gizmo arrows use coordinates from local `npc_list.sql`. Since addon-visible story flags cannot
  reveal how many gizmos were used, placement and gate actions are explicit manual checkpoints.
- Added offline assertions and a route simulation: `luajit tools/test_offline.lua` passes
  **1,635/1,635**. The full `./scripts/test-addons.sh` suite passes with local-only guard **9/9**,
  VanaVoice **14/14**, installer/tailer fixtures, and launcher policy **8/8**. No client or server
  was started; no hosted server was accessed.
- No app bundle was rebuilt or installed this checkpoint. Build-29 packaging script inputs are
  tracked in source but its original launcher binary was not present in Downloads, so a new signed
  candidate was not attempted. `/Applications/HorizonXI.app` remains build **21** and playable;
  do not replace it until this route is naturally verified on local LSB and the release stability
  gate is met. The source changes are in the adjacent `vanaguide` checkout, not yet committed or
  published.
- Next: naturally walk the route on the user's local LSB world with permission, verify the six
  gizmo locations and order, and listen to the cutscene narration. Then package a candidate to
  Downloads only, compare embedded resources with source, and keep it unpublished until the
  weekly stable-release decision. Never run addons on hosted worlds.

## Checkpoint — 2026-09-25 (addon installer resilience)

- Revalidated live state: local LSB reports `dbReady=1`, all four services running, and the
  installed `/Applications/HorizonXI.app` remains build **21**. Do not replace it while any Wine
  session is active; the release checklist also requires fresh GUI permission before live play.
- Added launcher headless self-test `--selftest-addon-installer` for atomic addon replacement.
  It proves a missing/staging-failure source leaves the existing addon directory intact, a
  successful install replaces it, and no staging or backup directories remain. Wired it into
  `./scripts/test-addons.sh`.
- The full offline suite passes after this change: VanaGuide **1,635/1,635**, local-only guard
  **9/9**, VanaVoice **14/14**, installer/tailer fixtures, launcher world-policy **8/8**, and the
  new installer fixture **3/3**. No game client or server was started; no hosted server was
  contacted. Swift emits existing warnings in `App.swift`, `LocalServer.swift`, and `Runner.swift`.
- No build, install, commit, or publication was made. Next required action remains a naturally
  played local-LSB quest and narrated cutscene in an authorized GUI session. Then build a Downloads
  candidate from reviewed sources; only install or publish after multiple cold launches and all
  stability checks pass. The previous build-29 candidate is not available now, so do not cite it
  as the current artifact.

## Checkpoint — 2026-09-25 (candidate bundle safety)

- Fixed `app/bundle.sh` so output cannot be created inside another `.app` or overlap either addon
  source tree. It preflights required assets before constructing a staged bundle, signs and strictly
  verifies the staged app, then swaps it into place while preserving the prior candidate on failure.
  Signing errors now fail the build rather than being ignored.
- Built build **30** to
  `$HOME/Downloads/FFXI-on-Mac-guides-build30-candidate-2026-09-25/FFXI-on-Mac.app`. Strict
  codesign verification passes; it is ad-hoc signed (`Signature=adhoc`), not Developer ID signed
  or notarized. Bundled Windurst M1-2 guide/registry and VanaVoice addon compare byte-for-byte with
  the current checkouts; both addon licenses are present. Candidate policy self-test passes **8/8**
  and installer-safety self-test passes **3/3**. Full offline addon suite passes with VanaGuide
  **1,635/1,635**, local-only guard **9/9**, VanaVoice **14/14**, installer/tailer fixtures, and
  launcher policy/installer checks.
- A first path-safety probe incorrectly targeted a subfolder of a temporary candidate under
  Downloads and produced an invalid nested app there. The damaged test artifact was moved to
  `$HOME/Downloads/archive/FFXI-on-Mac-invalid-nested-bundle-test-2026-09-25/`; it is not source,
  not installed, and not a release candidate. The new guard rejects creating an app under any
  existing app's `Contents` tree. The valid build-30 candidate is in a separate path.
- The installed `/Applications/HorizonXI.app` remains build **21**; no client or server was
  started, no hosted server was contacted, and no commit or release was made. The candidate stays
  in Downloads pending live local-LSB quest/audio verification and the multi-session stability
  gate. Never replace the playable install based only on offline tests.

## Checkpoint — 2026-09-25 (Bastok M1-3)

- Added `Bastok - Fetichism`: gather one each of four Quadav fetich items (IDs **606–609**) from
  Quadav in Palborough Mines and trade all four to Cleades. The local LSB mission test confirms
  the trade contract and rank progression. Read-only local SQL confirms the four pieces drop from
  Amber Quadav at 25% each; the guide marks a nearby level 3-4 spawn at `(52,60)`.
- Added offline route tests for the mission acceptance flag, all four item conditions, the local
  spawn arrow, return routing, and completion flag. The full offline addon suite passes: Vanaguide
  **1,567/1,567**, local-only guard **9/9**, VanaVoice **14/14**, installer/tailer fixtures, and
  launcher addon policy **8/8**. No client or server was started.
- Packaged signed build-**29** candidate at
  `$HOME/Downloads/FFXI-on-Mac-nation-mission-guides-build29-2026-09-25/FFXI-on-Mac.app`.
  It reuses the unchanged build-25 launcher executable; the M1-3 guide, guide registry, narrator
  entry, and both licenses compare with source; strict codesign and launcher policy **8/8** pass.
  Candidate only, not installed or published. Retain `/Applications/HorizonXI.app` at build **21**
  until the local live-test and stability gates are met.
- Do not run the local LSB `xi_test` against the active `xidb`: its test-character setup deletes
  rows from accounts, delivery, auction, and other tables. It needs an isolated test database to
  avoid interfering with the user's running local world. The addon suite remained offline, and the
  local GUI/client harness was not run because no loader is active and GUI interaction is not
  authorized.

## Checkpoint — 2026-09-25 (San d'Oria M1-2)

- Added `San d'Oria - Bat Hunt`: accept mission 1, inspect the upper tombstone, collect Orcish
  Mail Scales (item **1112**) from Ding Bats, and trade one bundle to Ambrotien. Local LSB mission
  code and the server mission test establish the sequence and turn-in. A read-only local SQL query
  confirms the 10% drop and a nearby level 3-5 Ding Bat spawn at `(-10,-89)` in King Ranperre's
  Tomb.
- Added a route simulation covering mission acceptance, manual tombstone confirmation, both local
  arrows, item-gated progression, return, and mission completion. The full offline addon suite
  passes: Vanaguide **1,536/1,536**, local-only guard **9/9**, VanaVoice **14/14**, installer/tailer
  fixtures, and launcher addon policy **8/8**. No game or server was started.
- Packaged a signed Downloads candidate at
  `$HOME/Downloads/FFXI-on-Mac-nation-mission-guides-build28-2026-09-25/FFXI-on-Mac.app`; it
  reuses the unchanged build-25 launcher executable and embeds the latest guide and narrator
  resources with both licenses. Candidate only; not installed or published.
- Keep `/Applications/HorizonXI.app` at signed build **21** until live local verification. Local
  LSB status is healthy, but no game loader is running and GUI interaction is not authorized.
  Next verify the full walkthrough naturally on local LSB, including audible cutscene speech.

## Checkpoint — 2026-09-25 (Bastok and Windurst nation mission guides)

- Added authored Bastok M1-1 (`The Zeruhn Report`) and Windurst M1-1 (`The Horutoto Ruins
  Experiment`) routes to Vanaguide and its guide registry. The first uses key item 1 and mission
  0 completion; the second uses key item 28 across all six source-defined randomized gizmo
  locations. The coordinates are derived from local LSB source comments, not player-walk verified.
- Added Bastok M1-2 (`A Geological Survey`): accept mission 1, collect Blue/Red Acidity Tester
  key items **3/4** from Cid and a Dangruf Wadi geyser, then return to Cid. The three geyser
  marker positions and trigger behavior come from the local LSB zone script and mission test.
  Offline tests exercise both a failed geyser and successful alternative and verify completion.
- At this checkpoint, the offline suite passed: Vanaguide **1,509/1,509**, local-only guard **9/9**,
  VanaVoice **14/14**, installer/tailer fixtures, and launcher addon policy **8/8**. No game or
  server was started; hosted-server testing remains prohibited.
- Packaged a Downloads-only build-**27** candidate at
  `$HOME/Downloads/FFXI-on-Mac-nation-mission-guides-build27-2026-09-25/FFXI-on-Mac.app`.
  It reuses the unchanged build-25 launcher executable, embeds current authored guides plus
  VanaVoice/Vanaguide resources, has both licenses, passes strict codesign verification, and the
  launcher policy self-test passes **8/8**. The candidate remains unpublished and uninstalled.
- The installed `/Applications/HorizonXI.app` remains build **21** and signature-valid; it was not
  replaced. The candidate is not a stable release. Next: naturally walk the nation mission guides
  on local LSB, verify markers, progression, cutscene speech, and non-interference, then collect
  stability evidence before any scheduled release.
- Read-only `./scripts/lsb-server.sh status` reports `dbReady=1`, `running=1`, and all four local
  services up. The current process scan finds no game loader; no client was launched because GUI
  interaction remains unauthorized. Resume with the local-client gate and follow
  `../vanaguide/docs/DRIVING_THE_CLIENT.md`; never run the GM harness on a hosted world.

## Checkpoint — 2026-09-25 (first San d'Oria mission walkthrough)

- Added a mission-acceptance condition: `MA|area,id|` completes when the server's current mission
  matches that id and stays satisfied after mission completion. Existing `M` still confirms
  finished progress, while quests continue to use `QA`/`Q` flags.
- Added a guided San d'Oria M1-1 route: accept at Ambrotien, travel to a local West Ronfaure
  Orcish Fodder spawn, collect Orcish Axe (item **16656**), return to Endracion, and wait for
  mission 0 completion. NPC coordinates come from the local mission script; mob coordinates,
  levels 3-4, and 15% drop come from local LSB SQL. Not live-walk verified.
- LuaJIT VanaGuide suite passes **1,419/1,419**; `./scripts/test-addons.sh` passes guide **1,419**,
  local-only guard **9/9**, VanaVoice **14/14**, installer and tailer fixtures, and launcher policy
  **8/8**. All are offline/fixture checks; no game or server was started.
- Reused the unchanged launcher executable from candidate 24 and repackaged current addons as
  `$HOME/Downloads/FFXI-on-Mac-sandoria-m1-1-candidate-2026-09-25/FFXI-on-Mac.app` (build **25**).
  Strict signature verification passes; the M1-1 guide and VanaVoice Lua entry compare
  byte-for-byte with source; both licenses are present; launcher policy self-test passes **8/8**.
  The candidate is ad-hoc signed, not installed or released. `/Applications/HorizonXI.app` remains
  signed build **21** while Siku Wine is active.

## Checkpoint — 2026-09-25 (first Squire quest level gate)

- Cross-checked `A_Squires_Test.lua` in local LSB: its available-quest section has no character-
  level check. Removed the guide's unsupported level-7 blocker; it now directs any-level players
  to Balasiel and warns that Spook is level 11-13. This distinguishes a quest gate from combat
  readiness instead of hiding an available quest.
- Updated the offline route simulation to start at level 1 and verify acceptance remains its
  current step until the server's active-quest flag arrives. `luajit tools/test_offline.lua` passes
  **1,390/1,390**; `./scripts/test-addons.sh` passes the same guide suite, local-only guard **9/9**,
  VanaVoice **14/14**, installer/tailer policy checks, and launcher policy **8/8**.
- Incremented the next packaged candidate to build **24**. Build to Downloads only; keep the
  installed build-21 app untouched while Siku Wine remains active. No live quest, GUI, hosted-server
  test, or release was performed. A real local player run remains required.
- Built `$HOME/Downloads/FFXI-on-Mac-squire-any-level-candidate-2026-09-25/FFXI-on-Mac.app` from
  a Downloads copy of the Swift package (the Drive-hosted SwiftPM Git status scan stalled; the
  previous build was stopped and rebuilt without changing source). Candidate build **24** passes
  strict signature verification, its bundled Squire guide and VanaVoice entry files compare
  byte-for-byte with current source, both licenses are present, and its launcher addon-policy
  self-test passes **8/8**. This is an ad-hoc candidate, not installed or released.
- `/Applications/HorizonXI.app` remains build **21** and strict-signature-valid. Siku Wine is still
  active; do not attach or replace the app until that session ends. No client was started and no
  addon test contacted a game server.

## Checkpoint — 2026-09-25 (release gate audit)

- Rechecked the latest Downloads build-23 candidate against the current VanaGuide source: the
  embedded `knight_trial.lua` is byte-identical. Candidate signature verifies, both addon licenses
  and entry points are present. This remains a candidate only; `/Applications/HorizonXI.app` is
  build **21** and its existing signature verifies.
- Read-only `zsh scripts/lsb-server.sh status` reports `dbReady=1`, `running=1`, and all four
  services up (`xi_connect`, `xi_search`, `xi_world`, `xi_map`). No `horizon-loader.exe` is running;
  Siku Wine processes remain active. Do not attach to or stop that session, and do not replace the
  installed app while it is active.
- The stability gate still has no fresh multi-launch/player-session evidence and GUI testing is
  not authorized in this continuation. Do not publish or claim stable from offline fixtures.
- Clarification for the next release-gate pass: `Vanaguide.lua` already implements its own
  `addons/Vanaguide/cmd.txt` queue for guide commands. `mousediag/mousediag.lua` still contains
  the cursor visibility/injection experiment and a separate diagnostic command pump;
  `scripts/default.txt` currently auto-loads `mousediag`, and `scripts/twoclient.py` writes to its
  queue. The diagnostic pump also accepts `LUA ` lines through `loadstring`, so it should not be
  treated as a production command interface. `docs/FRIENDLIST.md` documents that capability in
  the two-client local verification, so do not remove it until that diagnostic path is migrated.
  VanaGuide's production guide commands use their own player-command queue. The cursor fix still
  needs isolation and real stability/input verification
  before shipping. Do not change a player's active startup profile or strip the known-working
  cursor visibility behavior until a replacement passes a local-LSB visual test.
- Added narrowly scoped ignore rules for `addons/mousediag/cmd*.txt` in the launcher repo and
  `Vanaguide/*.txt` in the guide repo; `git check-ignore` confirms the generated command and chat
  capture files are not accidentally committed. No authored `.txt` files currently live in the
  guide addon source directory.

## Update — 2026-09-24

- VanaVoice and Vanaguide launcher gates now require the launcher's `.unrestricted` local LSB
  policy. Unknown server policy is denied for these two addons, even though the general addon
  browser remains unfiltered there. See `ADDON-POLICY.md`.
- `Narration.addonSource` now prefers the Lua addon snapshot embedded by `app/bundle.sh`, checks
  the expected entry file for all source candidates, and falls back to the live Drive tree or the
  VanaVoice helper app. The speech engine stays in `/Applications/VanaVoice.app` because it runs
  independently and needs its own Screen Recording permission; the launcher carries the Lua
  addon, not a duplicate engine.
- `CodeFolders` discovers Google Drive Code roots by volume name rather than embedding the owner's
  account email in launcher source paths.
- `app/bundle.sh` now embeds VanaGuide and VanaVoice snapshots plus their licenses in
  `Contents/Resources/Vanaguide` and `Contents/Resources/vanavoice`. The final local build
  compiled from the updated Swift sources on macOS 27. Both resource trees were verified in the
  installed app (32 VanaGuide files plus license; one VanaVoice Lua file plus license), and
  `/Applications/HorizonXI.app` passes `codesign --verify --deep --strict` with the Developer ID
  signature. The previous installed bundle is preserved at
  `$HOME/Downloads/HorizonXI.app.before-guide-local-only-wording-2026-09-24`.
- Offline tests: `vanaguide/tools/test_offline.lua` **1,240 passed, 0 failed** and
  `VanaVoice/addon/tests/test_addon.lua` **14 passed, 0 failed**. Both use local stubs; no game
  server was contacted. An initial voice-test invocation from the wrong working directory was
  corrected; the documented-root run passed.
- `swift build -c release` passed. Existing Swift warnings remain in `App.swift` and `Runner.swift`.
  `swift test` did not progress beyond SwiftPM planning; its temporary test target was removed.
  Build and offline test evidence do not establish in-game runtime behavior.
- `spctl` previously reported `Unnotarized Developer ID` for local builds. This installation is
  Developer ID signed but is not claimed to be notarized or a public stable release.
- No game client was launched. No live addon test was run. The existing guide harness uses GM
  teleports and `!completequest`, so it proves guide wiring/regression only; it does not prove a
  player can accept and naturally complete sequential quests by following the arrow. Full
  gameplay/audio verification still needs a local-LSB client session and UI authorization.
- At the latest local-server check, LSB was running and ready. Wine processes tied to the separate
  `siku.app` environment were also present; do not attach to or close them. Any GUI/client test
  requires explicit user authorization and must target local LSB only.
- The guide walk opt-in is only a manual flag; it is not a host check. This follow-up adds a
  fail-closed guard to both GM harnesses: exactly one `horizon-loader.exe` must carry
  `--server 127.0.0.1`, and the sibling LSB status command must report the DB ready and all four
  services up, before either script writes to the addon command pipe. `guided_walk.sh` still
  forces server-side movement and can teleport long legs; both harnesses remain regression tools,
  not player-driven quest tests. Mocked local/hosted/multiple/no-client branches and an actual
  no-client refusal passed. No harness was run against a live client.
- VanaVoice fresh-config output default is now 40% (`Config.volume`); saved player settings are
  preserved. The local 1.5 helper app was rebuilt and signed, with the prior bundle backed up at
  `$HOME/Downloads/VanaVoice.app.before-narrator-wav-tool-2026-09-24`. No sound was played; no public
  version bump or release was made.
- Offline `--cast-wav` now applies the same configured, clamped volume gain as realtime playback,
  so future generated WAV checks will reflect the actual output level without playing audio.
- `VanaVoice --narrator-wav <folder>` now renders the configured single narrator and gain through
  the offline AVAudioEngine graph. Smoke test succeeded with the installed `en_US-ryan-high`
  model: a 4.12-second, mono 22.05 kHz WAV was written under Downloads. This verifies synthesis
  and file rendering only—not audible playback or capture of an in-game cutscene.
- Fresh verification on 2026-09-24: from their respective repository roots,
  `luajit tools/test_offline.lua` in `vanaguide` passed **1,240/1,240**, and
  `luajit addon/tests/test_addon.lua` in `vanavoice` passed **14/14**. Do not substitute the
  system `lua` (Lua 5.5): these tests and the Ashita addon target LuaJIT/Lua 5.1 semantics.
  `lua` failures observed during this rerun (`math.atan2` and `loadstring` missing) are
  interpreter mismatch, not addon regressions. Both installed bundles were rechecked with
  `codesign --verify --deep --strict`; local LSB status was running/ready with all four
  services up. No game client was started and no hosted server was contacted.
- A source-derived, hand-authored Vanaguide route for **A Squire's Test II** now covers
  server quest acceptance, the two Ordelles Caves markers and their 30-second timer, the
  Stalactite Dew key item, travel back to Balasiel, and the quest-log turn-in flag. Its NPC
  positions and event requirements match the local LSB script, but are not live-client verified.
  A guide-condition bug found while authoring it is fixed: `R`/`F` steps with only `Z` now
  complete when the player enters that zone. Offline tests verify the guide's four-hop route
  from Southern San d'Oria into the cave and simulate the sequence from level/prerequisite
  checks through acceptance, both cave-waypoint arrow distances, the four-hop return, key item,
  and quest-log completion: **1,295 assertions passed**. This is a stubbed regression, not an
  in-game quest run.
- Quest prerequisite audit found log-area aliases that made 43 valid prerequisites look
  cross-area or missing. `Q.canonical_area` and `tools/gen_quests.py` now normalize those names;
  generated guides order same-area chains, insert routed completion gates for real external
  prerequisites, and warn when prerequisite rows are absent. Tests cover Aht Urhgan and Crystal
  War chains plus both external prerequisites in the Outlands catalog. A dry-run refresh from
  the current local LSB source yielded 505 rows and removes one existing quest row, so the data
  table was not replaced wholesale; review the source-version delta before regenerating it.
- The launcher bundle script's local build number is now 23. A candidate app containing the
  new guide, prerequisite resolver, and updated guide logic was built under
  `$HOME/Downloads/FFXI-on-Mac-prerequisite-guide-candidate-2026-09-24/`;
  it is ad-hoc signed, not notarized, and is not a public release. Do not replace the installed
  app while Wine processes from the separate `siku.app` environment are present. The installed
  app remains untouched; copy/install the candidate only at an idle, authorized time.
- No GitHub release was made. Keep the public `.app` cadence at no more than weekly and wait for
  a stable, locally verified build.

## Checkpoint — 2026-09-24 (VanaVoice availability)

- Fixed a launcher capability mismatch: bundled VanaVoice Lua previously did not make the
  narration toggle available unless the separate `/Applications/VanaVoice.app` helper was also
  installed. The toggle now reflects whether the bundled/development addon source exists; the
  speech helper is checked separately. On local LSB, the launcher installs the addon either way,
  starts the helper only when present, and clearly logs that speech will not play if it is absent.
- Updated the toggle help and `docs/VANAGUIDE.md` to explain this split. Hosted-server allowlist
  gating is unchanged: these addons remain refused and scrubbed outside the local unrestricted
  LSB policy.
- `swift build -c release --scratch-path ~/Downloads/hxi-followup-swift-build` passes; existing
  warnings in `App.swift`, `LocalServer.swift`, and `Runner.swift` remain. VanaGuide offline tests
  pass **1,295/1,295**; VanaVoice addon tests pass **14/14**.
- Built an updated build-23 candidate at
  `$HOME/Downloads/FFXI-on-Mac-narration-helper-candidate-2026-09-24/`. It passes strict code
  signature verification and contains both `vanavoice.lua` and the `squire_trial.lua` guide. It is
  still ad-hoc signed, not installed, not notarized, and not a public release. The installed app
  stays at build 21 and remains untouched while the separate Siku Wine processes are live.
- No game client or addon test was started. Runtime proof still requires an authorized player
  session on the local LSB world; no hosted server was contacted.

## Checkpoint — 2026-09-24 (launcher helper diagnostics)

- The previous code review showed `Narration.isAvailable` represented the speech helper rather
  than the bundled addon source, which disabled the toggle in bundled-only installs. The current
  source separates `isAvailable` (addon source) from `narratorAvailable` (VanaVoice.app), and
  reports **“addon loaded, speech off”** when the helper is missing rather than claiming narration
  is on. Allowlist policy checks remain before all addon install logic.
- Release compilation passes using a Downloads-only SwiftPM scratch directory; existing compiler
  warnings are in `App.swift`, `LocalServer.swift`, and `Runner.swift`, not the edited narration
  code. Offline suites pass: VanaGuide **1,295/1,295**, VanaVoice **14/14**.
- The refreshed build-23 candidate is at
  `$HOME/Downloads/FFXI-on-Mac-narration-helper-candidate-2026-09-24/`. It passes strict code
  signature verification and contains both shipped addon entry points. It is ad-hoc signed, not
  notarized, and was not installed; `/Applications/HorizonXI.app` remains build 21.
- Local LSB remains ready, but Siku Wine processes are present. No client was started and no
  addon was tested in-game. A local player walkthrough and audible cutscene verification remain
  outstanding.

## Checkpoint — 2026-09-24 (addon replacement safety)

- Added shared `AddonInstaller.replaceDirectory`: it stages source data beside the destination,
  then swaps the staged directory into place and restores the previous directory if the swap
  fails. VanaVoice and Vanaguide use it instead of deleting their current addon before a copy.
  This keeps a working installed addon intact when a source copy fails.
- `swift build -c release --scratch-path ~/Downloads/hxi-followup-swift-build` passes. The
  refreshed build-23 app under
  `$HOME/Downloads/FFXI-on-Mac-narration-helper-candidate-2026-09-24/` passes strict codesign
  verification and contains both addon sources; its signature is ad-hoc. VanaGuide tests pass
  **1,295/1,295**, VanaVoice tests **14/14**, and focused diff whitespace checks are clean.
- `/Applications/HorizonXI.app` remains build 21 and unchanged. No client/game interaction or
  addon test was performed; local LSB is available but Siku Wine processes remain live. Do not
  install the candidate or publish until an authorized local player test and release checklist.
- A Downloads-only `swiftc` harness compiled the production `AddonInstaller.swift` and verified
  first install/replacement, preservation of the previous addon when staging a missing source
  fails, and cleanup of temporary staging/backup directories. The rebuilt candidate carries
  these latest sources and passes `codesign --verify --deep --strict`.

## Checkpoint — 2026-09-24 (local-only GM harness guard)

- Added `vanaguide/tools/require_local_client.sh` and wired both `guided_run.sh` and
  `guided_walk.sh` to call it before creating results or writing to the addon command file. It
  requires exactly one active `horizon-loader.exe` explicitly launched with
  `--server 127.0.0.1`, plus a successful read-only sibling `lsb-server.sh status` reporting the
  local database ready and all four services up. `VG_GAME` must resolve to the configured local
  game install. Missing, multiple, hosted, redirected, or unhealthy states fail closed. Updated
  both guide pathway docs and script comments; no hosted test is allowed.
- `zsh -n` passes for the helper, both harnesses, and the new `tools/test_local_guard.sh`.
  That repeatable fixture-only regression reports **6 passed, 0 failed** for healthy-local,
  hosted, multiple-loader, no-loader, redirected-path, and unhealthy-LSB cases; it writes no
  game command file. A separate positive mocked-client check used the real read-only LSB status,
  which reported ready. Invoking either actual harness in the no-loader state refuses before
  creating results. VanaGuide offline suite remains **1,295/1,295**.
- This hardens the automated regression harness but does not verify live gameplay: the existing
  Siku Wine processes are still present, so no guide/audio test was launched.

## Checkpoint — 2026-09-24 (addon stable-release gates)

- Extended `RELEASE-WHEN-STABLE.md` with explicit VanaVoice/Vanaguide gates: review candidate
  resources/licenses/signature, run both addon offline suites plus the local-guard regression,
  naturally play a supported quest and representative cutscene on local LSB, and verify hosted /
  unknown policy still refuses and scrubs both addons. The existing weekly ceiling and all prior
  client stability gates remain unchanged.
- Re-ran `zsh tools/test_local_guard.sh` (**6/6**), VanaGuide offline (**1,295/1,295**) and
  VanaVoice offline (**14/14**). Build-23 candidate resources and strict signature check pass;
  candidate is still ad-hoc signed. `/Applications/HorizonXI.app` remains build 21.
- The real in-game quest/audio gates are still open. A running Siku Wine session remains; no
  client was attached or started and no hosted server was contacted.

## Checkpoint — 2026-09-24 (offline addon test entry point)

- Added executable `scripts/test-addons.sh` as the main-repo entry point for offline release
  checks. It runs VanaGuide behavior tests, the local-only client guard fixtures, and VanaVoice
  addon tests using sibling checkouts by default (overridable repo paths are documented in
  `README.md`). It uses LuaJIT and explicitly does not start a client or contact a game server.
- Verified the documented `./scripts/test-addons.sh` invocation: **1,295 VanaGuide assertions**,
  **6/6 guard cases**, and **14/14 VanaVoice cases** pass. Focused whitespace checks are clean.

## Checkpoint — 2026-09-24 (required addon bundle inputs)

- `app/bundle.sh` previously warned and exited successfully when an addon entry point was absent,
  and copied its license only when found. It now requires both addon entry points and both
  licenses before removing or writing the output `.app`; copy failures remain fatal. This avoids
  producing an apparently complete launcher missing an addon or its license.
- Verified the missing-source failure path with a Downloads-only output containing a sentinel:
  bundling failed on the required-input check and preserved the existing output. The normal
  build used the existing release binary and created
  `$HOME/Downloads/FFXI-on-Mac-required-addons-candidate-2026-09-24/`; build number 23, strict
  signature verification, both Lua entry points, and both licenses were verified. The candidate
  is ad-hoc signed and not installed or published.
- Clarified in `README.md` that source-root overrides do not replace the sibling repos needed for
  their license files. `/Applications/HorizonXI.app` remains build 21; no game client or hosted
  server was touched.

## Checkpoint — 2026-09-24 (sequential San d'Oria trials)

- Added an authored A Squire's Test route and an A Knight's Test route alongside the existing
  A Squire's Test II walkthrough. The first quest uses local LSB source for its level gate,
  quest flag, and Balasiel position. Follow-up SQL inspection found Tomb Spook spawn coordinates,
  levels 11-13, and a 15% Revival Tree Root drop; the guide now arrows there and waits for item 940.
  Crypt Ghost (levels 20-21, 10%) is documented as a fallback source. These details are database-
  derived, not player-walk verified.
- Extended offline guide simulation across the first Squire quest, including the route arrow to
  the Tomb spawn, inventory completion, return leg, and quest flag. `luajit tools/test_offline.lua`
  now reports **1,361 passed, 0 failed**; `./scripts/test-addons.sh` passes that suite, the local
  client guard fixtures (**6/6**), and VanaVoice (**14/14**). These are offline regressions only,
  not proof of live LSB movement, quest behavior, cutscene capture, or speech.
- Built and refreshed the build-23 candidate after the new item waypoint at
  `$HOME/Downloads/FFXI-on-Mac-paladin-guide-candidate-2026-09-24/`. Its embedded guide source
  and strict code-signature verification were checked; it is **ad-hoc signed**, not notarized,
  and not installed or published. The installed `/Applications/HorizonXI.app` remains build 21
  and passes strict signature verification.
- No live client or server was used. No files were pushed to GitHub. The worktrees still contain
  broad uncommitted changes, so do not publish them wholesale. Do not install candidate build 23
  over the playable app while Siku/Wine processes may be active. Required local-player quest and
  audio verification, true stability gates, and authorized signing/release steps remain open.

## Checkpoint — 2026-09-24 (headless narrator render)

- The latest installed `/Applications/VanaVoice.app` v1.5 headless `--narrator-wav` command
  successfully generated `$HOME/Downloads/vanavoice-render-check-installed-2026-09-24/narrator.wav`
  using the configured Piper narrator and configured output-volume processing. `file` and
  `afinfo` verified a valid 4.05-second mono 22.05 kHz PCM WAV. The helper ran in CLI mode only;
  it did not open its menu-bar UI or play sound. The file remains in Downloads for manual review.
- A separate SwiftPM executable built outside the app bundle could not find its bundled Piper
  engine resource; that expected standalone-resource limitation is not evidence of an installed
  app failure. The installed app's headless command did find its packaged engine and rendered.
- This verifies local synthesis and WAV volume processing only—not dialogue capture from FFXI,
  actual audible playback, or narration during a cutscene. No game client/server was contacted.
  Do not count it as the required local-LSB cutscene gate.

## Checkpoint — 2026-09-24 (installer policy in offline release gate)

- Extended `scripts/test-addons.sh` to compile VanaVoice into a Downloads-only SwiftPM scratch
  directory and run `--selftest-install`. This brings local/unrestricted vs hosted/restricted
  profile classification and shared-script refusal into the routine offline gate rather than
  relying on a one-off manual test. Updated the release-gate note and root README accordingly.
- The expanded gate passes: VanaGuide **1,351**, local-only harness guards **6/6**, VanaVoice
  Lua tests **14/14**, and seven VanaVoice installer-policy assertions (five profile classifications,
  two load-line outcomes). No game or server was started. Swift emits an existing Sendable warning
  for `Narrator.synth` (`AVSpeechSynthesizer`). `git diff --check` passes for the launcher repo.
- `/Applications/HorizonXI.app` remains build 21 and strict-signature valid. Current source tree
  still has broad uncommitted work; no commit or push was made. Local player walkthrough, audible
  narration, and stability/release gates are still outstanding.

## Checkpoint — 2026-09-25 (launcher addon-policy fixtures)

- Added `--selftest-addon-policy` to the launcher's existing headless entry point. It directly
  exercises the production `Narration.allowed(by:)` and `Guide.allowed(by:)` gates: both permit
  local LSB and deny unknown policy or even an allowlist fixture containing their names.
- Extended `scripts/test-addons.sh` with those six checks. Its launcher build uses a source-only
  snapshot under `$HOME/Downloads` because SwiftPM's first attempt blocked in a `git status` child
  while scanning the large Drive checkout. The stalled job was cancelled; its orphaned Git child
  later exited. The snapshot build completed normally with existing Swift warnings, then all six
  policy checks passed. Full offline gate also passed: VanaGuide **1,361**, local-only harness
  fixtures **6/6**, VanaVoice Lua **14/14**, VanaVoice installer policy **7/7**. No game/server
  was started.
- `/Applications/HorizonXI.app` remains build 21 and strict-signature valid. This improves
  repeatable policy regression coverage, but does not prove cleanup/install behavior on actual
  game files or a live hosted world. No app was installed and nothing was published.
- Follow-up hardened the test snapshot lifecycle: the script now creates a unique directory under
  Downloads with `mktemp` and removes only that generated directory through an exit trap, rather
  than deleting a fixed user path. Re-ran the complete `./scripts/test-addons.sh` gate after that
  change; all five groups passed (VanaGuide **1,361**, LSB-only fixtures **6/6**, VanaVoice **14**,
  VanaVoice world fixtures **7/7**, launcher policy fixtures **6/6**).

## Checkpoint — 2026-09-25 (revalidate every GM command write)

- The guarded harnesses previously checked that one `horizon-loader.exe` targeted local LSB only
  at startup. If the client/server changed during a long run, later commands could still be
  appended to the pipe. Added `safe_local_command` to `require_local_client.sh` and switched both
  `guided_run.sh` and `guided_walk.sh` to revalidate the sole local loader plus ready LSB before
  every append. If any check fails, the harness exits instead of writing.
- Expanded fixture-only tests from **6/6** to **9/9**: existing local/hosted/multiple/no-loader,
  redirected-path and unhealthy-service cases, plus explicit safe-write acceptance for healthy
  local and zero-write refusal for hosted and unhealthy conditions. `zsh -n` and focused guard
  tests pass. These mocks do not contact any world and do not prove live harness execution.
- The full `./scripts/test-addons.sh` gate also passes after this change: VanaGuide **1,361**,
  local guard **9/9**, VanaVoice addon **14/14**, VanaVoice installer policy **7/7**, and launcher
  addon policy **6/6**. The launcher snapshot compiled with its pre-existing Swift warnings; no
  game/server was started.
- Separately invoked both actual harness entrypoints while no loader was present. `guided_run.sh`
  and `guided_walk.sh` each exited **2** before creating their requested results directory. This
  confirms the startup guard fails closed in the current no-client state; it does not validate a
  live quest run or any hosted server.
- The installed launcher remains build 21 and is not touched by this guide-repo change. No client
  or server was started. Keep hosted testing prohibited.

## Checkpoint — 2026-09-25 (prove addon policy is local-world-only)

- Expanded the launcher's offline policy self-test from six to eight cases. In addition to
  checking both addons allow the explicitly designated local LSB policy and deny unknown and
  allowlist policies, it verifies only `Server.local` receives that policy and every configured
  remote server does not.
- Fixed `scripts/test-addons.sh`'s isolated Swift source snapshot to include `Servers.swift`,
  which the new classification assertions exercise. The complete gate passes: VanaGuide
  **1,361/1,361**, local harness guard **9/9**, VanaVoice addon **14/14**, installer policy
  **7/7**, launcher policy **8/8**. No game or server was started.
- The installed `/Applications/HorizonXI.app` remains build 21. Siku Wine processes were live at
  inspection, so no app replacement or client/UI operation was attempted. Live local quest and
  in-game narration verification remain outstanding; no hosted addon testing or public release
  was performed.

## Checkpoint — 2026-09-25 (strict Vanaguide step-tag validation)

- The step parser previously ignored unrecognized tags, allowing a typo such as `QAZ` in a
  quest-acceptance step to silently remove its automatic condition. It now rejects unknown and
  duplicate tags, and rejects malformed or non-positive numeric values for item/level/rank/job
  conditions. Regression cases cover unknown, duplicate, malformed item, and zero-level tags.
- Strict parsing exposed generated quest steps that emitted two `N` tags when a quest had both
  location context and an external prerequisite note. `guides/generated.lua` now combines those
  into one note while preserving both messages and replacing embedded pipe delimiters.
- `luajit tools/test_offline.lua` passes **1,365/1,365**. The complete launcher addon gate also
  passes: VanaGuide **1,365**, local harness guard **9/9**, VanaVoice addon **14/14**, VanaVoice
  installer policy **7/7**, launcher local-only policy **8/8**. No game/server was started.
- Updated `vanaguide/docs/VERIFICATION.md`. Installed launcher remains build 21; Siku Wine is
  still active, so no app replacement or UI/client operation was attempted. Live quest/audio
  verification and stable release gates remain outstanding.

## Checkpoint — 2026-09-25 (invalidate stale guide progress safely)

- Saved Vanaguide progress now carries a deterministic signature of the guide's ordered step
  text, route, and completion conditions. On update, unchanged guides resume normally; changed
  guides clear stale step marks/cursor rather than attaching an old step number to new content.
  Matching but out-of-range cursors clamp to the completion boundary. Existing unversioned saved
  records are reset once because they cannot prove which guide structure they belong to.
- Offline tests cover compatible resume, preserved manual checks, changed-guide reset, restoration
  of matching state, and cursor clamping. `luajit tools/test_offline.lua` passes **1,377/1,377**;
  updated `docs/VERIFICATION.md`. No game/server was started.
- The prior full `./scripts/test-addons.sh` passed before this progress change. Rerun it to verify
  this source revision before bundling. Installed app stays build 21; Siku Wine is active, so no
  replacement or UI operation. Live quest/audio verification and release gates remain open.

## Checkpoint — 2026-09-25 (VanaVoice tailer regression coverage)

- Added `--selftest-tail` to the VanaVoice helper and its offline launcher gate. The self-test
  writes only under `$HOME/Downloads`, with cleanup on exit; it verifies incomplete JSON is held
  until newline, fragmented CRLF lines remain intact, multiple lines split correctly, and an
  inode-replaced session file resets the read offset. It never plays audio or starts FFXI.
- `./scripts/test-addons.sh` passes after this addition: VanaGuide **1,377**, local-only guard
  **9/9**, VanaVoice addon **14/14**, installer world policy **7/7**, tailer **4/4**, and launcher
  local-only policy **8/8**. Swift emits existing Sendable/Combine/Runner warnings.
- Updated `vanavoice/docs/ARCHITECTURE.md`. `/Applications/HorizonXI.app` remains signed build 21;
  Siku Wine is active, so installation and UI/client operations remain deferred. Live quest and
  audible cutscene verification are still required before stable publication.

## Checkpoint — 2026-09-25 (sanitize damaged Vanaguide progress)

- Hardened saved-state loading: only numeric in-range integer step marks set to `true` are
  retained; malformed mark maps are discarded, and malformed cursors default to step 1. Matching
  fingerprints still gate all resume state.
- Added three offline regressions for damaged cursor, invalid step marks, and malformed skip maps.
  `luajit tools/test_offline.lua` passes **1,380/1,380**; full aggregate gate passes: VanaGuide
  **1,380**, local guard **9/9**, VanaVoice addon **14/14**, installer policy **7/7**, tailer
  **4/4**, launcher policy **8/8**. No client or server was started.

## Checkpoint — 2026-09-25 (preserve split UTF-8 narrator records)

- Changed `AddonTail` to frame newline-delimited JSON as raw bytes before decoding. If a poll
  boundary splits a multibyte UTF-8 character, its bytes now remain buffered until the complete
  line arrives; complete CRLF records are normalized before JSON parsing. This prevents permanent
  mojibake in accented NPC dialogue from being mis-decoded through the Latin-1 fallback.
- Extended `--selftest-tail` from four to six cases, including an `é` split exactly between polls.
  Full `./scripts/test-addons.sh` passes: VanaGuide **1,380**, local guard **9/9**, VanaVoice Lua
  **14/14**, installer policy **7/7**, tailer **6/6**, launcher policy **8/8**. The Swift build
  has existing warnings; no game/server was started and no audio was played.
- Updated `vanavoice/docs/ARCHITECTURE.md`. The installed launcher remains signed build 21; Siku
  Wine remains active, so no app replacement or UI/client work. Local live quest/narration proof
  and release gates remain outstanding.

## Checkpoint — 2026-09-25 (refresh integrated launcher candidate)

- Built the current launcher source and addon snapshots with `app/bundle.sh` into
  `$HOME/Downloads/FFXI-on-Mac-vana-current-candidate-2026-09-25/FFXI-on-Mac.app`. Candidate is
  build **23**, includes 36 VanaGuide files plus license, VanaVoice `vanavoice.lua` plus license,
  and passes `codesign --verify --deep --strict`. Signature is ad-hoc (not notarized, not a
  public release). The bundled launcher's `--selftest-addon-policy` passes **8/8**.
- `/Applications/HorizonXI.app` remains signed build **21** and unchanged. Siku Wine processes
  were active, so the candidate was not installed; no game/client was started and no server or
  audio was touched. This candidate refreshes launcher/Lua resources, not the separate
  `/Applications/VanaVoice.app` helper; live local quest/narration and full stability gates remain.

## Checkpoint — 2026-09-25 (refresh VanaVoice helper candidate without install)

- Built the current `vanavoice/mac` sources into
  `$HOME/Downloads/VanaVoice-byte-safe-candidate-2026-09-25/VanaVoice.app` with
  `VV_INSTALL=0`. It remains helper version **1.5**, ad-hoc signed, and passes strict signature
  verification. Candidate `--selftest-tail` passes **6/6**, including split UTF-8, CRLF batches,
  and replacement; `--selftest-install` passes all profile/script-policy checks.
- `/Applications/VanaVoice.app` was not replaced; `/Applications/HorizonXI.app` remains signed
  build **21**. This verifies candidate helper behavior only, not audio playback or live dialogue
  capture. Siku Wine remains active; no game/server was started, no sound played, and no release
  was published.

## Checkpoint — 2026-09-25 (wait for Knight trial acceptance reward)

- Re-read the local `server/scripts/quests/sandoria/A_Knights_Test.lua` and `scripts/enum/key_item.lua`.
  Completing Balasiel's acceptance event grants Book of Tasks (key item **143**) before the two
  book NPCs; the hand-authored Vanaguide route previously went directly to Baunise after the quest
  accepted flag. Added an explicit server-backed `KI|143` checkpoint at Balasiel, then retained the
  existing West/East book and Knight's Soul requirements.
- Extended the offline walkthrough to prove the step does not advance from quest-accepted alone
  and waits for key item 143; added arrow and later-step index assertions. LuaJIT suite passes
  **1,385/1,385**. Updated `vanaguide/docs/VERIFICATION.md`. No game/server was started.
- Installed `/Applications/HorizonXI.app` remains signed build 21; Siku Wine is active. No app
  install, hosted test, audio playback, or release was performed. A natural player quest/cutscene
  session remains required.
- The integrated gate now passes with the update: VanaGuide **1,385**, local-only harness
  **9/9**, VanaVoice Lua **14/14**, installer policy **7/7**, tailer **6/6**, launcher policy
  **8/8**. Built `$HOME/Downloads/FFXI-on-Mac-knight-reward-candidate-2026-09-25/FFXI-on-Mac.app`
  (build **23**): strict signature valid, embedded `knight_trial.lua` contains the `KI|143`
  wait, and its bundled policy self-test passes **8/8**. Ad-hoc signed; not installed/not released.

## Checkpoint — 2026-09-25 (quest active-to-completed flag regression)

- Extended VanaGuide's offline quest-packet fixture to verify the accepted quest's current flag
  satisfies `QA`, the active flag clears on turn-in, the completed bit becomes visible, and the
  acceptance step remains complete afterward. LuaJIT reports **1,390 passed, 0 failed**.
- Updated `vanaguide/docs/VERIFICATION.md`; `./scripts/test-addons.sh` passes the integrated
  offline gates: VanaGuide **1,390**, local-only guard **9/9**, VanaVoice Lua **14/14**, installer
  policy, tailer **6/6**, and launcher policy **8/8**. It started no game or server.
- `/Applications/HorizonXI.app` remains build **21**, and strict code-signature verification
  passes. Siku Wine processes remain active; no client was started or attached. Candidate build 23
  remains in Downloads, ad-hoc signed and uninstalled. No hosted testing or publishing occurred.
- A natural local-LSB player quest walkthrough plus cutscene narration test is still outstanding;
  the packet fixtures do not prove live quest packet delivery. Do not install/release until that
  authorized player test and the stable-release checklist are complete.

## Checkpoint — 2026-09-24 (follow-up)

- Re-inspected the actual worktrees and installed bundle. The Drive repositories still contain
  broad uncommitted work; do not stage or publish the whole tree without a separate content,
  licensing, and personal-data review. GitHub remotes are reachable, but no commit or release was
  made in this checkpoint.
- Re-verified the Downloads build-23 candidate: `CFBundleVersion` is `23`, the guide snapshot
  matches the source tree except for its bundled `LICENSE`, and `codesign --verify --deep --strict`
  succeeds. `codesign -dv` identifies it as **ad-hoc signed** (no Team ID/notarization claim).
  This is a development candidate, not a distributable build.
- Re-verified `/Applications/HorizonXI.app` with strict codesign verification and left it
  untouched. The local LSB status script reports the database ready and all four services up.
  Separate `siku.app` Wine processes remain active; no game was launched, no client was attached,
  and no hosted server or addon was contacted.
- Re-ran focused offline suites from repository roots: VanaGuide **1,295/1,295** and VanaVoice
  **14/14**. Focused `git diff --check` passes for the touched launcher/roadmap files and for the
  guide and voice trees.
- Audited tracked files and ignore behavior across all three repositories. No boot credentials,
  account JSON, or database-password files are tracked; launcher and guide ignore rules cover
  those artifacts, while VanaVoice ignores its runtime `dialogue.jsonl`, `config.json`, WAVs,
  voice models, and local voice cache.
- A live walkthrough and a representative cutscene still require a player session on local LSB,
  UI authorization, and the active Siku Wine processes to be safely absent. Offline tests do not
  prove natural quest acceptance/completion, arrow-following, cutscene capture, or audible output.
  Keep the installed app in place; do not replace it or publish build 23 until that test and the
  normal stable-release checks are completed.

### Next work

1. At a time the player session is idle and UI authorization is available, run A Squire's Test II
   on local LSB and verify normal acceptance, the timed marker sequence, key-item evidence, normal
   completion, arrows, and speech. Do not use `!completequest` as a substitute for gameplay.
2. In that local session, exercise a representative cutscene and confirm VanaVoice captures and
   narrates it at its configured modest output level; offline tests cannot prove capture.
3. Rebuild from the reviewed source, preserve the prior playable app, and complete the usual
   cold-boot, playability, signing/notarization, and release checklist before deciding whether a
   public launcher release is stable and due. Public `.app` releases remain at most weekly.

Written 2026-08-14, for whoever — human or model — picks this up. `HANDOFF.md` is the long
orientation document; this is the short list of live leads, ranked, with the reasoning that
produced the ranking. Read [`MAX4K.md`](MAX4K.md) first: it has the measurements everything below
depends on.

## Added 2026-08-22

**3.8 is the public release.** First one that has the per-world `Download…` flow; 2.6 (the
previous public build) had no such button at all, while the README described one — a mismatch a
new user would hit within a minute. Check that again before every release: install the *published
DMG* on a clean path and read the README next to it.

**Sound output now follows the Mac** — see [`AUDIO.md`](AUDIO.md). Verified on the host side,
**not yet heard moving inside a live game.** That ten-minute test is the top of this list.

**Two things found and not fixed:**

1. **The account password is passed to the game on the command line.** `ps` shows it in clear
   text to every process on the Mac:
   `horizon-loader.exe --server play.horizonxi.com --user <name> --pass <password>`. The launcher
   is careful to keep it in the Keychain and out of files, and then hands it to `argv` anyway,
   which is world-readable. Ashita's boot profile (`.ini`) or stdin would both be better; the
   `.ini` route is already gitignored for exactly this reason. Worth fixing before this gets much
   wider use.
2. **The retail pathway can fill the internal disk.** Every bring-your-own-retail world used to
   download its own copy of the identical 7.7 GB Square Enix client; the shared cache at
   `~/Games/FFXI/_shared-retail` fixed the duplication, but the default location is still the
   startup disk. The *Game data* card lets the user pick a drive — it should probably refuse a
   destination that would leave the boot volume under ~15 GB, the way the local-server build
   already refuses below 9 GB.

## The state in one paragraph

Final Fantasy XI runs natively on Apple Silicon under Wine, correctly, at **~24 fps in the world
at 4K with every setting at maximum**. The goal is 30. The renderer is not the limit and has not
been for some time. The limit is that the client blocks ~26 ms of a ~40 ms frame inside `Map`,
waiting for a 16×16 render target it reads back four times a frame, and that read-back decides
whether entities are drawn. Everything else — the launcher, the branding, the addon rules, the
local LandSandBoat server — works.

## The one measurement to keep in mind

    fps    map_wait_ms  map_wait_n  map_blocked_ms  sync_cs_ms
    24.9   28.8         4.0         25.8            3.0

Turn it on with `DXVK_STALL_LOG=<path>`. If a change does not move `map_wait_ms`, it does not
move the frame rate, whatever else it does. Two separate sessions have now produced write-ups of
changes that turned out to affect nothing, so: **measure the mechanism, not just the fps.**

## Live leads, best first

### 1. Make the read-back not serialise the frame

Not *skip* it — that breaks the game, twice proven (`MAX4K.md`). Not *reschedule* it either; that
was tried on 2026-08-14 and three runs each way overlap completely.

What is left is changing what the wait waits *for*. The client blocks until the GPU has finished
the draws that produce that 16×16 surface. Those draws are a visibility test against scene
geometry that has already been submitted. Ideas, none tried:

- Find out what FFXI actually renders into that surface. If it is a handful of draws against
  already-resident geometry, they could be issued into their own command buffer at the *top* of
  the frame, before the scene, so the result is ready when asked for. `DXVK_PASS_PROBE` and a
  draw-call dump between the `SetRenderTarget` to that surface and the one away from it will say.
- Two frames of the result in flight, with the game reading frame N−1's *completed* result. This
  is not the same as the `ReadbackShadow` that failed: that served a stale-or-zero buffer with no
  guarantee it had ever been written. A proper double-buffer that only ever returns a fully
  written previous result may be visually acceptable, and unlike the shadow it can be checked —
  `blinkprobe.py` measures exactly this.

### 2. Ask whether 4K max is the right target for open beta

24 fps at 3840×2160 with everything maxed is a much harder ask than 30 fps at 1080p, and open
beta is for other people's Macs, most of which are not this 8 GB M1. Nobody has yet measured the
fps-vs-resolution curve on this stack. If 1440p max clears 30 comfortably, then "30 fps" as a
release gate is met for the configuration most testers will use, and the 4K number becomes a
known limitation rather than a blocker. This is cheap to measure and nobody has done it.

### 3. Verify the branding fix at true 4K fullscreen

`docs/BRANDING.md` records that the game draws the title texture with its left ~175 pixels off
the left of a 1440-px-wide window — HorizonXI's own logo was clipped by it too. The replacement
is nudged right to compensate. **Whether that clip exists at 4K fullscreen is untested**, and if
it does not, the nudge is now a misalignment. One screenshot answers it.

## Dead ends — do not spend time here again

Each of these was measured, not guessed. `MAX4K.md` has the numbers.

| tried | result |
| --- | --- |
| Skipping the read-back wait (`D3D9_RT_READBACK_NOWAIT`) | 2× fps, NPCs blink in and out. 17 of 39 frame pairs spike. |
| Serving a cached read-back (`ReadbackShadow`) | 53.8 fps, and the plaza is empty — every NPC gone. |
| Recording the copy early + flushing (`D3D9_RT_READBACK_EARLY`) | No effect distinguishable from noise, 3 runs each way. |
| MoltenVK command-buffer prefill | 22.30 vs 24.88 baseline. Worse. |
| Early buffer copies (`DXVK_EARLY_BUFFER_COPY`) | 21.84. Worse. |
| Eliminating render-pass spills | Costs frames. Symptom, not cause. |
| Disabling vsync | +0.6 fps. Noise. |
| Optimising the renderer at all | `DXVK_SKIP_DRAWS=1` — discarding *every* draw call — makes fps go *down*. |

## Traps that cost real time

- **Confirm the code path runs before believing a null result.** The 2026-08-14 early-read-back
  work benchmarked two builds whose new code never executed once; a per-object "has been locked
  before" flag was still 0 after 6,500 locks, because FFXI creates a fresh render target for each
  test. A flat frame rate and an optimisation that never ran look identical from outside.
- **Run-to-run spread is ~7 fps.** Single runs prove nothing. Three runs each way, minimum, and
  compare medians *and* ranges.
- **Kill leftovers between runs.** A crashed client leaves `winedbg --auto` sitting there and the
  next launch silently never renders; `wineserver -k` between runs fixes it. Two "failures" this
  session were only that.
- **Never `kill -9` a client that is in the world.** The session stays open server-side and the
  next login fails with FFXI-3201 for several minutes. Use `/shutdown` in chat — `inworld.py`
  does this already.
- **Modified is not relevant.** ~2,800 client DATs post-date the base install. That narrows a
  search; it does not identify anything on its own. An earlier session named four files as the
  title resources on that basis alone and they contain no images at all.

## Where things live

| what | where |
| --- | --- |
| Repo | `~/Games/hxi-workspace/repo-push`, branch `master`. **Internal SSD, not iCloud** — the iCloud copies are stale. |
| Harness | `~/Games/hxi-workspace/{bench,inworld,launch,drive_inworld}.py` |
| DXVK source | `~/Games/hxi-workspace/src/dxvk-1.10.3`, build with `ninja` in `build32` |
| Installing a built DLL | `./install-d3d9.sh <dll>` — it writes to five paths, and missing one silently tests the old build |
| The .app | `/Applications/FFXI-on-Mac.app`; prior versions archived to iCloud `Code/FFXI-on-Mac-archived/` |
| Local server | `./scripts/lsb-server.sh status` |
