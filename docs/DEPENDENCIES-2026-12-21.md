# Dependency review — 2026-12-21

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org · help@batesai.org

Checked before structural work and the HorizonXI 2.1.x update fix. Preserves the playable
runtime pins unless an update is explicitly tested and required (here: `aria2` 1.35.0 → 1.37.0,
required to fix BitTorrent v2 hybrid torrents introduced in HorizonXI 2.1.0).

## Local machine baseline

| Component | Observed 2026-12-21 |
| --- | --- |
| macOS | 27.3, build `26C62` (Apple Silicon) |
| Rosetta 2 | Receipt `com.apple.pkg.RosettaUpdateAuto` version `1.0.0.0.1796971661` (updated since Oct 29's `1792711153`) |
| Installed launcher | `/Applications/FFXI-on-Mac.app` 3.11.4 build 130 (Developer ID signed, team `MG4YW8XX2Z`) |
| Game Wine (`wine-coop`) | Pinned `wine-cx-26.3.0-1` mirror (`scripts/game-wine.sh`); retained |
| Wrapper template & engine | Sikarugir `Template-1.0.31.tar.xz` + `WS12WineSikarugir10.0_6.tar.xz`; retained |
| Rendering | `dxvk-1.10.3-x32-d3d9-horizonxi.dll` + `libMoltenVK-1.4.2.dylib`; retained |
| x87 sidecar | Bundled `x87sidecar-coop` / `x87sidecar_entitled`; retained |

## Upstream releases checked (2026-12-21)

| Upstream | Latest release | Change vs 2026-10-29 | Action |
| --- | --- | --- | --- |
| [aria2/aria2](https://github.com/aria2/aria2/releases) | `release-1.37.0` | Project was pinned to `1.35.0` (last official macOS binary) | **Upgraded to 1.37.0 universal2 (`arm64` + `x86_64`)** hosted on non-latest `aria2-1.37.0` mirror release alongside upstream `aria2-1.37.0.tar.xz`. Required to fix BitTorrent v2 hybrid info-hash corruption on HorizonXI 2.1.0+. |
| [Sikarugir Wrapper](https://github.com/Sikarugir-App/Wrapper/releases) | `Template-1.0.31.tar.xz` | Unchanged (current pin) | Keep `1.0.31` with automatic newest-template fallback. |
| [Sikarugir Engines](https://github.com/Sikarugir-App/Engines/releases) | `WS12WineSikarugir11.0_2.tar.xz` (10.0_8 on 10.x) | Newer 10.0_7/8 and 11.0_x engines | Keep pinned `WS12WineSikarugir10.0_6.tar.xz` (verified Dec 15) until 11.0_2 is validated in an isolated prefix. |
| [athei/mach9](https://github.com/athei/mach9/releases) | `v0.8.1` (2026-12-16) | Up from `arm64-11.20-4` (Oct 27) | Candidate ARM64/FEX/mtld3d replacement for Rosetta; requires isolated local-LSB gameplay & FPS lab before migrating off `wine-cx-26.3.0-1`. |
| [athei/x87sidecar](https://github.com/athei/x87sidecar/releases) | `v1.9.1` (Nov 2026) | Up from `v1.9.0` | Keep existing `x87sidecar-coop` (off by default); test only as a unit with a matching Wine build. |
| [athei/mtld3d](https://github.com/athei/mtld3d/releases) | `v0.19.1` (2026-12-16) | Up from `v0.15.1` | Candidate D3D9-over-Metal backend; evaluate alongside `mach9 v0.8.1` in an isolated lab. |
| [KhronosGroup/MoltenVK](https://github.com/KhronosGroup/MoltenVK/releases) | `v1.4.2` | Unchanged | Already bundled (`vendor/libMoltenVK-1.4.2.dylib`). |
| [doitsujin/dxvk](https://github.com/doitsujin/dxvk/releases) | `v3.2.1` (2026-12-08) | Up from 2.x/3.1 | Keep project-patched `dxvk-1.10.3-x32-d3d9-horizonxi.dll` (DXVK 2.x/3.x requires Vulkan features beyond MoltenVK's D3D9 baseline and lacks our FFXI readback/cursor fixes). |
