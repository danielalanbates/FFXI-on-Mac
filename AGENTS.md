# AGENTS.md — working on FFXI on Mac from anywhere

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org · help@batesai.org

For Muse, Claude, and any other agent or person working on this project without the owner's Mac.
Read this, then [`docs/OWNER-BRIEF.md`](docs/OWNER-BRIEF.md) (goals and rules), then
[`docs/STATUS.md`](docs/STATUS.md) (what is true now and what is open). Where another file in
`docs/` disagrees with those two, it is history.

## The repositories

| Repository | Default branch | Visibility | What it is |
|---|---|---|---|
| [FFXI-on-Mac](https://github.com/danielalanbates/FFXI-on-Mac) | `master` | public | The launcher (Swift), setup scripts, releases. **Start here** |
| [vanaguide](https://github.com/danielalanbates/vanaguide) | `master` | public | In-game guide addon (Lua), guide data, generators |
| [vanavoice](https://github.com/danielalanbates/vanavoice) | `main` | private | Cutscene narrator: addon (Lua) and Mac app (Swift) |
| [vanagear](https://github.com/danielalanbates/vanagear) | `main` | public | Macro-driven gear swapping addon (Lua) |

GitHub is the source of truth. Google Drive `My Drive/Code/FFXI-remote` is a dated, read-only copy;
never edit it. The launcher bundles the guide and narrator from **sibling folders**, so keep this
layout:

```bash
mkdir ffxi && cd ffxi
for r in FFXI-on-Mac vanaguide vanavoice vanagear; do
  git clone https://github.com/danielalanbates/$r     # vanavoice needs access to the private repo
done
```

## What you can and cannot do away from the Mac

| Task | Without the Mac |
|---|---|
| Read, edit and review any code or docs | yes |
| Lua and Python tests (below) | yes: needs `luajit`, `python3`, `zsh` |
| Guide data, generators, server research | yes |
| Compile either Swift app (launcher, narrator) | **no**: SwiftUI/AppKit, needs macOS |
| Run the game, test an addon in game, measure frame rate | **no**: needs the game client and Wine |
| Install, package, sign, release | **no**: signing certificate lives on the Mac |

Say plainly in every pull request what you ran and what you could not. Swift you have not compiled
is **unverified**; never write "works" or "fixed" for it.

## Tests that run anywhere

```bash
(cd vanaguide && luajit tools/test_offline.lua)
(cd vanaguide && for t in tools/test_*.lua; do luajit "$t" || break; done)
(cd vanaguide && for t in tools/test_*.py;  do python3 "$t" || break; done)
(cd vanaguide && for t in tools/test_*.sh;  do zsh "$t" || break; done)
(cd vanavoice && luajit addon/tests/test_addon.lua)
(cd vanagear  && luajit tests/run.lua)
```

On the Mac only, after `swift build -c release` in `app/`, the launcher binary takes
`--selftest-<name>` flags (list: `grep -o 'selftest-[a-z-]*' app/Sources/HorizonXILauncher/Headless.swift`).

## How to hand work back

1. Branch from the default branch as `muse/<topic>` or `claude/<topic>`.
2. Open a pull request. **Do not push to the default branch and do not merge your own pull request.**
3. In the description list: what changed, what was run and its result, what still needs the Mac.
4. If something is left over, write it in `docs/STATUS.md` in the same pull request.

The Mac reads a branch's diff before building it, because build scripts run on the owner's machine.

## Never

- **Never create, edit or delete a release or tag.** The installed launcher updates itself from
  `/releases/latest`, so a release reaches players' Macs. The `wine-cx-26.3.0-1` release is a
  download mirror used by Setup: never delete it or mark it latest.
- Never commit game files, navigation grids (derived from Square Enix geometry), account names,
  passwords, keys, character data or anything from `.gitignore`.
- Never add or run GitHub Actions (owner rule: no GitHub compute).
- Never test or approve an addon on a hosted server. Addons are for the local LandSandBoat world
  unless a server has approved them (`app/Sources/HorizonXILauncher/AddonPolicy.swift`).
- Never contact a server's staff, post issues on other projects, or reply to players for the owner.
- Never force-push or rewrite history.

# Guide content

Provide all answers and actions required to finish guide steps, including relevant dialogue
choices, puzzle solutions, item sources, waits and map locations. Spoilers are allowed.
Include dialogue only when it is relevant to completing the step; omit unrelated transcripts.
Preserve authored quest_solutions.lua overlays when loading/generated walkthroughs change.
Never test addons on hosted servers. Do not commit real character/profile data.
