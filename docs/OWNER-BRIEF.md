# Owner brief — goals and standing rules

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org · help@batesai.org

As stated by the owner, restated 2026-12-04. This file wins over older goal lists such as
[`GOALS.md`](GOALS.md).

## FFXI on Mac (launcher)

1. Get every LandSandBoat-based private server working in the launcher.
2. Performance as high as the Mac allows, at maximum graphics settings.
3. Well maintained, and able to update itself from this GitHub project.
4. Suggest "update and restart" only when there is an update.
5. No needless text in the interface.
6. Check for new Wine, Rosetta and other dependency releases before structural work.

## Narrator (VanaVoice)

1. Read every Final Fantasy XI cutscene aloud, from an addon built into the launcher.
2. One generic narrator voice for every line, for now.

## Guide (VanaGuide)

1. A Zygor-style guide for Final Fantasy XI, interacting with the world the way the owner's
   World of Warcraft guide addon does. Built into the launcher.
2. All RetroAchievements achievements, viewable live in the guide and usable as to-do lists.
3. Proven on our own LandSandBoat server: a character accepts quests, hears the audio, and follows
   the arrows and directions to each next quest. A bot tests every guide function.
4. For servers that do not allow the addon: **VanaGuide Server-Safe**, a separate window app that
   reads no server data. It takes a screenshot every 10 seconds, reads the chat log, and loads the
   matching quest or mission section. It must not breach any server's terms.
5. Player suggestions land in the guide repository's `suggested-changes/` folder; apply them
   automatically where a step has no information yet.
6. After updating the guide while the owner is playing, relaunch it in the background.

## Builds and releases

- The owner beta-tests the local app. It must stay playable during all development.
- GitHub releases are the public builds. Release only when stable, at most about once a week,
  not for every fix ([`../RELEASE-WHEN-STABLE.md`](../RELEASE-WHEN-STABLE.md)).
- Archive old builds; keep exactly one current version live.

## Rules while working on the owner's Mac

- A logged-in character leaves only by `/shutdown` in game chat. Never kill a client or close a
  game the owner is playing.
- Never test addons on hosted servers.
- Never open apps or run tests in loops, never take over the mouse or focus, never close other
  apps or minimize the terminal, never run duplicate instances.
- Any sound at modest volume. Close browser tabs you opened.

## Project rules

- Licence: PolyForm Noncommercial with a 10% commercial rider; "all rights reserved" and copyright
  notices stay in every code base. Contact help@batesai.org, https://batesai.org.
- Personal information and secrets stay out of git (use `.gitignore`).
- Finish work with a pull request. Document what was done, what is open and the possible pathways
  so the next person or AI can continue.
- Search for related openly licensed projects before starting something new.
- Report to the owner in tables and bullets. State failures and anything unverified plainly.
- At most one sub-agent at a time.
