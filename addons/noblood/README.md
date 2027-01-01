# noblood

Take the gore out of combat without touching gameplay. noblood softens the red
blood burst on melee hits. Damage numbers, animations, messages and every other
effect stay exactly as they are.

Beta, and off until you turn it on. Install it, fight one fight with
`/noblood on`, and judge it with your own eyes. `/noblood off` returns the game
to stock instantly.

## Install

Local LandSandBoat world only. In the launcher, open the world, go to Addons and
install noblood. Or copy this folder to the client's `addons/` folder and load
it with `/addon load noblood`.

## Use

| Command | What it does |
|---|---|
| `/noblood` | Show help |
| `/noblood on` | Start softening melee-hit effects |
| `/noblood off` | Stop; packets pass through untouched |
| `/noblood status` | State and counters |
| `/noblood report` | Recent hits with their effect bits, for calibrating |

## Safety

The addon never blocks packets. While on, it rewrites only the five effect
bits of melee results, then re-reads the packet and silently keeps the
original unless every other field matches. Anything unexpected passes through
untouched and is counted under `refused` in `/noblood status`.

Do not use on servers whose addon rules forbid packet-level addons.

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org -- help@batesai.org
PolyForm Noncommercial 1.0.0 with the commercial-use rider in FFXI-on-Mac LICENSE.
