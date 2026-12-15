**Fresh installs no longer stop at "Downloading Wine"** (#99). Setup fetched Sikarugir's wrapper template from a link Sikarugir has since taken down, so every new install on 3.11.1 to 3.11.3 ended with `Could not download wrapper template: the server answered 404`. Setup now uses their current template, and if that one is ever taken down too it looks up the newest they publish.

**Already on 3.11?** The launcher downloads this update itself and shows one Restart line. **On 3.10 or earlier?** Download the `.dmg` below and drag FFXI on Mac into Applications, replacing the old copy. Quit the game first. If Wine is already set up, nothing changes for you.

**First open:** the app is signed but not notarized by Apple. macOS blocks the first open; allow it under **System Settings → Privacy & Security → Open Anyway**.

### Fixed
- Setup's Wine step downloads the wrapper template that exists now (Template 1.0.31) instead of the deleted 1.0.11, and finds the newest one if it is gone again.

### What has been tested
One Mac: an M1 MacBook Pro with 8 GB on macOS 27.2. A wrapper was assembled from Sikarugir's 1.0.31 template and the pinned Wine engine in a scratch folder, and Wine 10.0 started and created its Windows drive. The launcher's self-tests pass, including 11 new ones for the template lookup. Not tried: a full first-time Setup in the app window on a clean Mac, the fallback against a real 404 (its lookup is tested, the download is not), and the game itself.

Built from launcher 64f4558, Vanaguide 2cedd51 and VanaVoice 7032b11 (the same add-on code as 3.11.3).

---

Apple Silicon · macOS 13 or later · Developer ID signed, not notarized. No Square Enix data is redistributed here. The game's Wine is LGPL 2.1 software, downloaded separately by Setup; see the [mirror's page](https://github.com/danielalanbates/FFXI-on-Mac/releases/tag/wine-cx-26.3.0-1) for its source.

Licence: PolyForm Noncommercial 1.0.0 with a 10% revenue rider for commercial use. All rights reserved, Bates LLC · [batesai.org](https://batesai.org) · help@batesai.org
