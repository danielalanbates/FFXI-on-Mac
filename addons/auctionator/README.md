# auctionator

Know the price before you bid. auctionator watches the sale histories you open
at the Auction House and remembers every completed sale it sees: item, price,
stack size and time. Ask it what something goes for before you list or bid.

Local only. It never talks to the server, never automates buying or selling,
and never sends anything anywhere. The log is a plain CSV next to the addon.

## Install

Local LandSandBoat world only. In the launcher, open the world, go to Addons and
install auctionator. Or copy this folder to the client's `addons/` folder and
load it with `/addon load auctionator`.

## Use

| Command | What it does |
|---|---|
| `/ah` | Show help |
| `/ah price <item>` | Last, min, median and max seen for an item |
| `/ah check <item> <price>` | Whether a bid sits under or over recent sales |
| `/ah recent [n]` | The last n sales seen |
| `/ah debug` | Packet base in use, items tracked, sale count |

`<item>` is an item id or part of a name you have seen before.

Do not use on servers whose addon rules forbid it. It reads sale packets only,
but some worlds approve no third-party addons at all.

Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
https://batesai.org -- help@batesai.org
PolyForm Noncommercial 1.0.0 with the commercial-use rider in FFXI-on-Mac LICENSE.
