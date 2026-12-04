#!/usr/bin/env python3
"""Drive an ALREADY RUNNING client from the title screen into the world, sample, log out.

Why this exists alongside inworld.py: inworld.py launches the client itself and then drives it
from a process that turns out not to be able to post keystrokes reliably -- runs stalled on the
Rules of Conduct dialog with the game focused, while the identical calls from an interactive
shell advanced it immediately. This script does only the driving half, streams its progress
unbuffered, and never swallows its own output through a pipe, so a stall says where it is.

    python3 -u drive_inworld.py --tag lsb-1080p --sample 45

It assumes the client is already up (launched with whatever profile is being measured, with
x87sidecar already attached) and that the character logs in where it last logged out.
"""
import argparse, importlib.util, json, os, statistics, subprocess, sys, time

WORK = "/Users/daniel/Games/hxi-workspace"
spec = importlib.util.spec_from_file_location("bench", f"{WORK}/bench.py")
b = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b)

RETURN, DOWN = 36, 125


def say(msg):
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def draws(n=3):
    rows = b.read_fps_csv(b.FPSCSV)[-n:]
    return [r["draws"] for r in rows] or [0]


def fps_now(n=3):
    rows = b.read_fps_csv(b.FPSCSV)[-n:]
    return round(statistics.median([r["fps"] for r in rows]), 2) if rows else 0


def advance_to(target, label, tries=12, settle=6):
    """Press Return until the scene gets at least `target` draws."""
    for i in range(tries):
        cur = max(draws())
        say(f"{label}: draws={cur:.0f} fps={fps_now()} (press {i + 1}/{tries})")
        if cur >= target:
            return True
        b.press(RETURN, after=1.0)
        time.sleep(settle)
    return max(draws()) >= target


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tag", required=True)
    ap.add_argument("--sample", type=int, default=45)
    ap.add_argument("--zone-wait", type=int, default=60)
    ap.add_argument("--character", type=int, default=0)
    ap.add_argument("--no-logout", action="store_true",
                    help="leave the character in the world (only for a local server)")
    args = ap.parse_args()

    if b.game_window() is None:
        sys.exit("no game window -- launch the client first")
    say(f"window: {b.window_debug()}")
    if not b.ensure_focus():
        sys.exit("cannot focus the game")

    # Rules of Conduct -> title -> character select. Character select is the first heavy scene.
    if not advance_to(1200, "to character select"):
        say(f"WARNING: never reached a heavy scene; draws={max(draws()):.0f}")
    b.shot(args.tag, 7)

    for _ in range(args.character):
        b.press(DOWN, after=0.6)

    say("selecting character")
    b.press(RETURN, after=1.5)
    time.sleep(4)
    b.press(RETURN, after=1.5)

    # Wait for the zone to actually load rather than sleeping a fixed interval: the draw count
    # collapses during the load screen and comes back when the world is up.
    deadline = time.time() + args.zone_wait + 120
    while time.time() < deadline:
        time.sleep(5)
        d = max(draws())
        if d > 1200:
            say(f"in world: draws={d:.0f} fps={fps_now()}")
            break
        say(f"loading: draws={d:.0f}")
    time.sleep(8)
    b.shot(args.tag, 8)

    mark = len(b.read_fps_csv(b.FPSCSV))
    say(f"sampling {args.sample}s")
    time.sleep(args.sample)
    b.shot(args.tag, 9)
    rows = b.read_fps_csv(b.FPSCSV)[mark:]

    def med(k):
        return round(statistics.median([r[k] for r in rows]), 2) if rows else None

    fps = [r["fps"] for r in rows]
    res = dict(tag=args.tag, scene="in-world", samples=len(fps),
               fps_median=med("fps"),
               fps_min=round(min(fps), 2) if fps else None,
               fps_max=round(max(fps), 2) if fps else None,
               draws=med("draws"), passes=med("passes"), barriers=med("barriers"),
               submits=med("submits"), cschunks=med("cschunks"))
    say("RESULT " + json.dumps(res))

    # Save the numbers before logging out: a character left online is the one real risk here, so
    # the logout must not be skippable, but the result must not be lost if logout misbehaves.
    json.dump(res, open(f"{b.RESULTS}/{args.tag}.json", "w"), indent=1)
    if os.path.exists(b.FPSCSV):
        import shutil
        shutil.copyfile(b.FPSCSV, f"{b.RESULTS}/{args.tag}.fps.csv")

    if not args.no_logout:
        say("logging out with /shutdown")
        wspec = importlib.util.spec_from_file_location("inworld", f"{WORK}/inworld.py")
        iw = importlib.util.module_from_spec(wspec)
        wspec.loader.exec_module(iw)
        say(f"logged_out={iw.shutdown(args.tag)}")


if __name__ == "__main__":
    main()
