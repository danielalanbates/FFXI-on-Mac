# Dependency review — 2026-12-25

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org · help@batesai.org

Follow-up check against [`DEPENDENCIES-2026-12-21.md`](DEPENDENCIES-2026-12-21.md). Working
runtime pins are unchanged; `/Applications/FFXI-on-Mac.app` (3.11.5 b131) stays playable.

## Upstream releases checked (2026-12-25)

| Upstream | Latest release | Change vs 2026-12-21 | Action |
| --- | --- | --- | --- |
| [aria2/aria2](https://github.com/aria2/aria2/releases) | `release-1.37.0` | Unchanged | Keep universal2 `aria2 1.37.0` mirror (`aria2-1.37.0`). |
| [Sikarugir Wrapper](https://github.com/Sikarugir-App/Wrapper/releases) | `v1.0` (`Template-1.0.31.tar.xz`) | Unchanged | Keep `1.0.31` with newest-template fallback. |
| [Sikarugir Engines](https://github.com/Sikarugir-App/Engines/releases) | `v1.0` (`WS12WineSikarugir10.0_6.tar.xz` pin) | Unchanged tag | Keep pinned `WS12WineSikarugir10.0_6.tar.xz`. |
| [athei/mach9](https://github.com/athei/mach9/releases) | `v0.9.0-rc.1` (2026-12-22) | Up from `v0.8.1` (prerelease RC) | Do not migrate yet; evaluate with `mtld3d` in an isolated local-LSB lab once `/Volumes/Games` is mounted. |
| [athei/x87sidecar](https://github.com/athei/x87sidecar/releases) | `v1.9.1` (2026-11-03) | Unchanged | Keep existing `x87sidecar-coop` (off by default). |
| [athei/mtld3d](https://github.com/athei/mtld3d/releases) | `v0.20.2` (2026-12-25) | Up from `v0.19.1` | Candidate D3D9-over-Metal backend; evaluate alongside `mach9` in an isolated lab. |
| [KhronosGroup/MoltenVK](https://github.com/KhronosGroup/MoltenVK/releases) | `v1.4.2` (2026-07-24) | Unchanged | Keep bundled `vendor/libMoltenVK-1.4.2.dylib`. |
| [doitsujin/dxvk](https://github.com/doitsujin/dxvk/releases) | `v3.2.1` (2026-12-08) | Unchanged | Keep project-patched `dxvk-1.10.3-x32-d3d9-horizonxi.dll`. |
| [CatsAndBoats/VanaCore](https://github.com/CatsAndBoats/VanaCore/releases) | `v0.9.94` (2026-12-25) | Newly surveyed (GPL-3.0) | Candidate D3D11 client runtime for servers that do not ban it (`docs/mac-crossover.md`: requires `renderer=d3d11`, `dep=1`, and i386 DXMT DLLs; `d3d12` cannot run on macOS MoltenVK). Tracked on `feat/vanacore-support`. |
| [ff-on-anything/xi-on-anything](https://github.com/ff-on-anything/xi-on-anything) | `main` (pushed 2026-12-25, MIT) | Newly surveyed | Native x64 port for macOS/Linux/Windows/mobile; watch for future non-Wine pathway. |

## Tooling note (macOS 27.3 Command Line Tools)

- `xcrun --show-sdk-path` returns the symlink `/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk`
  (pointing to `MacOSX27.3.sdk`), so the `*MacOSX27*` check in `app/bundle.sh` and
  `app/bundle-server-safe.sh` did not match. Checking `xcrun --show-sdk-version` for `27.*`
  selects `MacOSX26.sdk` automatically until the CLT ships `libSwiftUIMacros.dylib`.
