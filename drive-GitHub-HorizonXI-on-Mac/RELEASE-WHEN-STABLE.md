# Standing instruction: ship an official release once the client is definitively stable

**From Daniel, 2026-08-17. This is a standing directive, not a one-off task.**

Whenever the HorizonXI-on-Mac client reaches a state that is *definitively stable*,
roll out an official release. Do not wait to be asked again — the ask has already been
made, permanently, right here.

## What "definitively stable" means
Not "it launched once." All of these, verified, not assumed:

- Client boots to the world reliably across several consecutive cold launches (no
  crash before addons load, no silent exit).
- Mouse works: cursor visible in-window, and addon/ImGui windows can be hovered and
  clicked. See `docs/MOUSE.md` — the click path still has an open rough edge
  (`io.MousePos` reading ImGui's -FLT_MAX sentinel) that must be closed first.
- No Wine window can end up unclosable (the `winedbg --auto` reaper is in the launch
  path; `scripts/quit-wine.sh` works).
- Frame rate holds at **30 FPS or higher in-world** at the project's max-settings target —
  never benchmark or ship with reduced effects; use `scripts/max.json` / `max4k.json`.
  Record the scene, duration, and per-second FPS log from the current app build.
- A normal play session survives without needing manual intervention.

## What rolling out a release means
1. Confirm `/Applications/FFXI-on-Mac.app` is the single current build and is playable.
2. Archive every prior version/build out of the active tree first — keep exactly one
   current version live.
3. Fold the remaining working fixes out of the diagnostic addon into their own proper addon.
   Cursor visibility is isolated in `addons/winecursor` and launcher-managed for local LSB only;
   fresh in-game verification is still required. The shell->game command channel remains in
   `mousediag` and is still a diagnostic-only dependency to review.
4. Tag and cut a GitHub release with real notes covering what changed and what is
   still known-broken. Stability gates the release; a clock only caps it (Daniel,
   2026-08-22): the published .app is NOT re-cut for every fix — at most about once
   a week, and only once the build has been judged stable. Every criterion above
   verified fresh, plus several real play sessions on the current build without a
   single manual intervention. If a week passes and the tree is not stable, no
   release goes out — the cadence is a ceiling, never an obligation.
5. Say plainly in the notes what was verified and what wasn't. No "works" claims that
   were not actually tested.

## The local .app is a different thing from the release
`/Applications/FFXI-on-Mac.app` must stay playable at ALL times — Daniel plays on it
during development. It tracks the working tree: rebuild and reinstall it (`app/bundle.sh`,
then copy into `/Applications`) as soon as a fix lands, so his session is never stuck on a
stale build. Never replace the bundle while the launcher or a client is running; check
with `pgrep -fl "FFXI-on-Mac|horizon-loader|wine"` first and wait for an idle moment.

The GitHub release is the opposite: slow, gated, at most weekly. Fast local .app,
rare public release.

## VanaVoice and Vanaguide release gates

For a release that includes either addon or its launcher wiring, all of the following are
additional release gates; offline tests alone do not establish in-game behavior.

- Build from reviewed source and verify the candidate bundle contains the intended VanaGuide
  tree and `vanavoice.lua`, with licenses present. Record its build number, signature identity,
  and notarization result. Do not call an ad-hoc signed candidate a public build.
- Run `./scripts/test-addons.sh` from this repo. It invokes the VanaGuide offline suite, its
  local-only guard fixtures, the VanaVoice addon suite, and VanaVoice installer world-policy
  fixtures through the sibling checkouts, plus the launcher's VanaVoice/Vanaguide local-only
  policy fixtures; it requires LuaJIT and Swift, builds in Downloads, and does not launch a client
  or contact a server. Preserve the output in the release notes or work log.
- On a real client connected only to the launcher-owned local LSB world, naturally accept and
  play through at least one supported sequential quest: verify the server-backed step advances,
  target arrow, route, quest item/flag, and normal turn-in. GM teleport/completion harnesses are
  regression tools and do not substitute for this player walkthrough.
- In the same local-only session, play a representative cutscene and verify dialogue capture
  and audible narration at the configured modest volume. Offline TTS/WAV rendering is not proof
  of in-game capture or playback.
- Confirm launcher policy still refuses and scrubs both addons on hosted/unknown-policy worlds.
  Never test these addons on a hosted server, even when the server is the published-release
  target or uses the same client installation.

Until these gates pass, keep the candidate separate from `/Applications/FFXI-on-Mac.app` and do
not publish it as a stable release. Preserve the existing playable install while a game client or
Wine session is active.

## Why this note exists
This project has repeatedly reached a good state mid-session and then lost it to the
next round of experiments. Cutting a release at the stable point is what makes the
good state recoverable.

## Verified 2026-08-28 — window memory (PR #14)

Full drag-resize → exit → relaunch cycle on the local world: window dragged 642×390 → 902×583 pt,
exit via the Ashita close dialog, `lsb.ini` `0001/0002` (and `0037/0038`) rewritten 1280×720 →
1800×1106, next Play opened at exactly 902×583 with the UI rendered natively at that size
(not stretched). Local `/Applications/FFXI-on-Mac.app` now carries this build; prior build 21
archived in `archive/app-builds/`.
