# Status and open work

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org · help@batesai.org

Update this file in the same pull request as any change to what is true or open.
Older `BETA-*`, `CURRENT-*`, `HANDOFF.md` and `NEXT.md` notes are history.

## As of 2026-12-15

| Item | State |
|---|---|
| Public release | 3.11.4 build 130 (2026-12-15), signed, not notarized. Fixes #99: fresh Setup died at "Downloading Wine" with a 404 because Sikarugir deleted wrapper template 1.0.11. Setup now pins 1.0.31 and falls back to the newest template Sikarugir publishes |
| `master` | the 3.11.4 sources |
| Fresh clone, `swift build -c release` | passed (Swift 6.4.2, macOS 27.2) |
| Launcher self-tests from that build | passed: server-catalog, ui-text, updater, addon-policy, primary-action, multiworld, installer, perf, news. The other self-tests were not run |
| vanaguide tests | all 16 test files passed (2,965 offline assertions) |
| vanavoice addon tests | 14 of 14 |
| vanagear tests | 97 of 97 |
| Lua/Python tests on a case-sensitive volume | passed. Not yet run on Linux |
| Fresh-install assembly with the new template | passed 2026-12-15 in a scratch folder: Sikarugir's 1.0.31 template + the pinned engine, `fix-wine-rpath.sh`, `wineboot` made the Windows drive (Wine 10.0). Not run through the app's window |
| New self-test | `--selftest-bootstrap` (11 checks: template picker, host allow-list, 404 wording) |
| In-game checks | none run on 2026-12-04 or 2026-12-15 |

## Open: can be done without the Mac

| Item | Where |
|---|---|
| Owner goal (2026-12-15): complete every quest, mission and piece of content in every expansion pack, in the guide data | vanaguide `data/`, `docs/QUEST_DATABASE.md`, `docs/RETROACHIEVEMENTS.md` |
| Re-survey LandSandBoat worlds (new launches, changed logins or client versions) | [`LSB-SERVERS.md`](LSB-SERVERS.md) |
| Quest and mission steps with no giver or location | vanaguide `data/`, `docs/QUEST_DATABASE.md` |
| Apply player suggestions where data is missing (`tools/apply_suggestions.py`) | vanaguide `suggested-changes/` |
| RetroAchievements coverage: every achievement viewable and listed as a to-do | vanaguide `docs/RETROACHIEVEMENTS.md` |
| Solo and server-specific guides (coverage incomplete; keep server scoping and attribution) | vanaguide `docs/SOLO-GUIDES.md` |
| Interface text audit: remove needless lines (Swift change, needs a Mac build) | `app/Sources/` |
| Keep the game password off the loader command line: `fix-login-file-35` (work in progress, issue #35); older attempt `password-json` | `app/Sources/` |
| Check Wine, Rosetta, MoltenVK, DXVK, Ashita and x87sidecar releases | [`DEPENDENCIES-2026-10-27.md`](DEPENDENCIES-2026-10-27.md), [`WINE-BUILD.md`](WINE-BUILD.md) |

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
