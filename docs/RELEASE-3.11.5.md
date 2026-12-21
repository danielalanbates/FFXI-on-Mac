**HorizonXI updates past 2.0.5 (2.1.0, 2.1.1, 2.1.2) no longer stall at `0B/s`.** Starting with HorizonXI 2.1.0, update manifests switched to BitTorrent v2 hybrid torrents. The older `aria2 1.35.0` binary fetched by `update-client.sh` corrupted the info hash after receiving v2 hybrid metadata, stalling every update at `0B/s` and leaving a mismatched `.aria2` control file behind. FFXI on Mac now automatically installs a standalone universal (`arm64` + `x86_64`) build of `aria2 1.37.0`, replaces any older `1.35.0` copy in `tools/`, and clears any poisoned `.aria2` state left by an earlier failed update so the next attempt completes cleanly.

**Already on 3.11?** The launcher downloads this update itself and shows one Restart line. **On 3.10 or earlier?** Download the `.dmg` below and drag FFXI on Mac into Applications, replacing the old copy. Quit the game first.

**First open:** the app is signed but not notarized by Apple. macOS blocks the first open; allow it under **System Settings → Privacy & Security → Open Anyway**.

### Fixed & updated
- **HorizonXI 2.1.0+ updater (`scripts/update-client.sh`):** upgrades to standalone universal2 `aria2 1.37.0` (from this repository's [`aria2-1.37.0`](https://github.com/danielalanbates/FFXI-on-Mac/releases/tag/aria2-1.37.0) mirror, with upstream GPL source alongside it), requires `aria2 >= 1.36` everywhere (auto-upgrading cached 1.35.0 copies), and clears poisoned `.aria2` partial files whose embedded info hash does not match the magnet's `btih`.
- **Setup Wine download (`scripts/game-wine.sh`):** handles macOS 27.3 `curl -C -` returning exit 0 with 0 bytes on transfer failure as a retryable download error rather than a checksum mismatch.
- **Bundled VanaGuide (`520ec19`):** expanded to **643 quests** (636 with coordinates, including all 10 *The Gobbiebag Part I–X*, all 15 *Borghertz's Hands*, and 103 legacy NPC quests), **459 missions** (364 with coordinates, 387 with zone), **1,102 step cards**, and all **12 HorizonXI RetroAchievements sets** (**537 achievements**, 423 mapped, 334 at ≥ 0.75 confidence).

### What has been tested
One Mac: an M1 MacBook Pro with 8 GB on macOS 27.3. The standalone universal2 `aria2 1.37.0` binary downloaded and zip-verified HorizonXI `2.1.0` (`arm64`), `2.1.1` (`arm64`), and `2.1.2` (`x86_64`) live; live mirror fetch and `1.35.0 → 1.37.0` auto-upgrade passed; the full `setup-scripts-test.sh` suite (including poisoned `.aria2` recovery and built-launcher `--next-action`/`--fix`/`--progress-trace`), all 17 launcher self-test suites, both `VanaGuide Server-Safe` self-test suites, all VanaGuide Lua/Python suites (3,466 offline + 238 achievement + 48 Python checks), and all VanaVoice tests passed. Not tried in this pass: an in-game launch or live cutscene run.

Built from launcher PENDING_SHA, Vanaguide 520ec19 and VanaVoice 7032b11.

---

Apple Silicon · macOS 13 or later · Developer ID signed, not notarized. No Square Enix data is redistributed here. The game's Wine is LGPL 2.1 software ([`wine-cx-26.3.0-1`](https://github.com/danielalanbates/FFXI-on-Mac/releases/tag/wine-cx-26.3.0-1)); `aria2` is GPL-2.0-or-later software ([`aria2-1.37.0`](https://github.com/danielalanbates/FFXI-on-Mac/releases/tag/aria2-1.37.0)), both downloaded separately on demand with source links on their mirror pages.

Licence: PolyForm Noncommercial 1.0.0 with a 10% revenue rider for commercial use. All rights reserved, Bates LLC · [batesai.org](https://batesai.org) · help@batesai.org
