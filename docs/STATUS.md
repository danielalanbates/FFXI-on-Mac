# Status and open work

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org · help@batesai.org

Update this file in the same pull request as any change to what is true or open.
Older `BETA-*`, `CURRENT-*`, `HANDOFF.md` and `NEXT.md` notes are history.

## As of 2027-01-01

| Item | State |
|---|---|
| Merged PRs | #103 login-file (password off loader argv, 32/32 self-test), #104 UI text trim + SDK 26 fallback, #105 VanaCore opt-in (34/34 self-test), vanaguide #46 achievement mapping (Python tests pass). Zero open PRs afterwards |
| New addons (beta, local world only) | `noblood` 0.1.0 (new repo `danielalanbates/noblood`, 21/21 luajit checks) and `auctionator` 0.1.0 (new repo `danielalanbates/auctionator`, 25/25 luajit checks); both registered in `LocalWorldAddons` for one-tap fetch; luacheck clean |
| Launcher self-test battery | 28/30 groups pass; `--selftest-addon-install` and `--selftest-cursor-fix` exit 0 with no output when Google Drive answers, and stall otherwise (`CursorFix.addonSource` stats the Drive File Provider mount; pre-existing, needs a healthy mount) |
| Swift build here | `swift build --target HorizonXILauncher` passes only with `SDKROOT=.../MacOSX26.sdk` (CLT 6.4.4 default 27.3 SDK lacks the SwiftUI macros plugin; no Xcode on this Mac) |
| Still needs the Mac | in-game proof of noblood's visual effect; any release/tag; game + LSB install (6.3 GB free on this Mac, below the 9 GB floor) |

## As of 2026-12-21

| Item | State |
|---|---|
| Public release | 3.11.5 build 131 (2026-12-21), Developer ID signed, not notarized. Fixes HorizonXI 2.1.0+ update stalls: upgrades bundled `aria2c` from 1.35.0 to a standalone universal2 (`arm64` + `x86_64`) `aria2 1.37.0` on non-latest mirror release `aria2-1.37.0` (with GPL source `aria2-1.37.0.tar.xz`), enforces `aria2 >= 1.36` so cached 1.35.0 copies auto-upgrade, and automatically clears poisoned `.aria2` control files left behind by 1.35.0 on BitTorrent v2 hybrid torrents. Also fixes `game-wine.sh` offline retry handling on macOS 27.3 `curl -C -`, adds `MacOSX26.sdk` fallback in `bundle.sh`/`bundle-server-safe.sh` for macOS 27.3 CLT missing `SwiftUIMacros`, and bundles updated VanaGuide data |
| `master` | the 3.11.5 sources |
| Fresh clone, `swift build --build-system native -c release` | passed (Swift 6.4.4, macOS 27.3 using `MacOSX26.sdk`) for both `HorizonXILauncher` and `VanaguideCompanion` |
| Launcher self-tests from that build | passed (17/17): bootstrap (11/11), server-catalog (20/20), ui-text, updater, addon-policy, primary-action (95/95), multiworld, installer (58/58), perf, news (40/40), setup-progress (27/27), retroachievements (63/63), guide-companion, boot-profile (44/44), graphics (80/80), dxvk-cache (35/35), world-prefix (13/13) |
| VanaGuide Server-Safe (`VanaguideCompanion`) self-tests | passed: `--selftest-parser` and `--selftest-layout` against expanded 643-quest / 459-mission / 12-RA-set database |
| `scripts/tests/setup-scripts-test.sh` (with built launcher & universal2 `aria2 1.37.0`) | all checks passed, including 1.35.0 → 1.37.0 auto-upgrade, poisoned `.aria2` clearing, live GitHub mirror fetch, and `--next-action`/`--fix`/`--progress-trace` |
| Live HorizonXI 2.1.0 / 2.1.1 / 2.1.2 torrent downloads | verified end-to-end with standalone universal2 `aria2 1.37.0` (`2.1.0` & `2.1.1` on `arm64`, `2.1.2` on `x86_64`); all 3 passed `zipfile.testzip()` |
| vanaguide | expanded to **643 quests** (636 with coordinates, 0 broken prerequisites), **459 missions** (364 with coordinates, 387 with zone), **1,102 step cards**, and **all 12 HorizonXI RetroAchievements sets (537 achievements, 423 mapped, 334 at >= 0.75)**; LandSandBoat 2026+ YAML enum/NPC support added (`data/enums/*.yaml`, `data/zones/*/npcs.yaml`). All Lua/Python/shell tests passed (3,466 offline + 238 achievement + 48 Python assertions) |
| vanavoice tests | all passed: 14/14 addon tests, NPC/event capture checks, 9/9 bundle-install tests, narrator cancellation/backlog tests (9 + 12 + 352), and `/Applications/VanaVoice.app --selftest-install` |
| vanagear tests | 97 of 97 passed |
| Dependencies & LSB server re-survey | updated 2026-12-25 in [`DEPENDENCIES-2026-12-25.md`](DEPENDENCIES-2026-12-25.md) (previous: [`DEPENDENCIES-2026-12-21.md`](DEPENDENCIES-2026-12-21.md)) and [`LSB-SERVERS.md`](LSB-SERVERS.md) |
| Open PRs (2026-12-25) | `FFXI-on-Mac` [#103](https://github.com/danielalanbates/FFXI-on-Mac/pull/103) (`fix/login-file-35`, `drive_c/hxi-login` `--json-file`, 22/22 self-tests passed, awaiting 1 live local-LSB login before merge); `vanaguide` [#46](https://github.com/danielalanbates/vanaguide/pull/46) (RA mapping fixes, `--remap-lua`, repo results-path guard, stale doc counts: 421 mapped / 337 at >= 0.75) |
| In-game checks | none run on 2026-12-21 (local LSB server is built and ready at `/Volumes/Games/FFXI/lsb`, `dbReady`/`running` offline during build/packaging) |

## Open: can be done without the Mac

| Item | Where |
|---|---|
| Owner goal (2026-12-15): complete every quest, mission and piece of content in every expansion pack, in the guide data | vanaguide `data/`, `docs/QUEST_DATABASE.md`, `docs/RETROACHIEVEMENTS.md` |
| Re-survey LandSandBoat worlds (new launches, changed logins or client versions) | [`LSB-SERVERS.md`](LSB-SERVERS.md) |
| Quest and mission steps with no giver or location | vanaguide `data/`, `docs/QUEST_DATABASE.md` |
| Apply player suggestions where data is missing (`tools/apply_suggestions.py`) | vanaguide `suggested-changes/` |
| RetroAchievements coverage: every achievement viewable and listed as a to-do | vanaguide `docs/RETROACHIEVEMENTS.md` |
| Solo and server-specific guides (coverage incomplete; keep server scoping and attribution) | vanaguide `docs/SOLO-GUIDES.md` |
| Interface text audit: trim remaining verbose lines in `App.swift` | in progress on `chore/sdk-ui-deps-audit` (`unknownPolicyNote`, `allowlistNote`, `emptyAddonReason`, Server-Safe blurb, Graphics subtitle) |
| Keep the game password off the loader command line: PR [#103](https://github.com/danielalanbates/FFXI-on-Mac/pull/103) (`fix/login-file-35`; replaces `Z:\var\folders` with `drive_c/hxi-login`, needs 1 live local-LSB login before merge) | `app/Sources/` |
| Check Wine, Rosetta, MoltenVK, DXVK, Ashita and x87sidecar releases | [`DEPENDENCIES-2026-12-25.md`](DEPENDENCIES-2026-12-25.md), [`WINE-BUILD.md`](WINE-BUILD.md) |

## Open: needs the Mac

| Item | Notes |
|---|---|
| Strict two-quest walkthrough on the local world, no interventions | walking failed in the last private run (2026-11-01) |
| Listen to narration in a live cutscene; try pause, skip, stop | submission to the voice is logged; sound is unverified |
| Arrow and ground line against screenshots | |
| Server-Safe screenshot mode against real chat logs | |
| Performance benchmark at maximum settings | [`PERFORMANCE.md`](PERFORMANCE.md), `scripts/harness/` |
| First full Setup in the window on a clean Mac | not tried (3.11.4's template change is the newest part of it; the 404 fallback has only been tested on the listing parser, never against a real 404) |
| In-app update clicked through in the window | not tried since 3.11 |
| Three or more clients of one world | [`MULTI_WORLD_LIVE_TEST.md`](MULTI_WORLD_LIVE_TEST.md) |

## Open: needs the owner

| Item | Notes |
|---|---|
| Phoenix XI and Titan XI: written approval from each staff | the owner asks; agents do not contact them |
| Eventide XI: decide whether its codebase qualifies | [`LSB-SERVERS.md`](LSB-SERVERS.md) |
| Pull requests #18 and #23: contributor's agreement to the contribution licence | ports kept on `port/rdbell-*` branches |
| Remote agents: connect GitHub to the agent with pull-request rights; add it to the private `vanavoice` repository | without it, vanavoice cannot be read and no pull request can be opened |

## Unmerged branches

Most predate large changes on the default branch: read them for ideas, do not merge them whole.

| Repository | Branches (newest first) |
|---|---|
| FFXI-on-Mac | `port/rdbell-23-docs`, `port/rdbell-18-aria2-metadata`, `fix-login-file-35` (work in progress), `draft/horizon-party-camps`, `beta-local-verification`, `password-json`, `quiet-updater-and-vanaguide`, `friendlist-native-re` and older August branches |
| vanaguide | `experiment-center-only-navmesh`, `suggestions-validation`, `suggested-changes`, `companion-and-retroachievements`, `arrow-drag-talk-range` and older August branches |
| vanavoice | `modest-volume-default`, `harness-pipe` |

## Older copies found off GitHub

Branch `archive/mac-only-2026-12-04` (here and in vanavoice) holds every older working copy found
on 2026-12-04 in iCloud, Google Drive and the external drive that GitHub did not have, with each
file's closest commit. Reference only, never merge. One item was new: it is in
`patches/mtld3d/`.

## Google Drive copy

`My Drive/Code/FFXI-remote` is refreshed by hand on the Mac with
`scripts/drive-mirror.sh "<Drive>/My Drive/Code/FFXI-remote"`: each default branch's files plus a
git bundle of every branch. The older Drive folders (`HorizonXI-on-Mac`, `Vanaguide`, `VanaVoice`,
`Vanagear`, `GitHub/*`) are stale.

## Only on the Mac, on purpose

Game clients and DATs (Square Enix), Wine wrappers (a repack of the pinned Wine is on the
`wine-cx-26.3.0-1` release), navigation grids (derived from game geometry; generate with
vanaguide `tools/gen_navgrid.py`), the local LandSandBoat server's database, accounts and keys,
and the signing certificate.
