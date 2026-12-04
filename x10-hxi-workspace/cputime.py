#!/usr/bin/env python3
"""Settle the compute-vs-wait question in-world with per-thread CPU time.

`top` reports an instantaneous percentage, which is not trustworthy for a Rosetta process that
may be parked on a mach semaphore or running on an efficiency core. Actual CPU *time* consumed
over a known wall-clock window is not ambiguous: if the game thread burned N seconds of CPU in
a 20-second window, it was running for N seconds. That is the number this takes.

    ./cputime.py --window 20

Logs a character in, samples `ps -M` twice, diffs the per-thread UTIME+STIME, prints CPU seconds
per thread alongside the frame rate over the same window, then logs out with /shutdown.
"""
import argparse, importlib.util, json, os, re, shutil, statistics, subprocess, sys, time

WORK = "/Users/daniel/Games/hxi-workspace"
spec = importlib.util.spec_from_file_location("bench", f"{WORK}/bench.py")
b = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b)

KEY = {'/': 44, 's': 1, 'h': 4, 'u': 32, 't': 17, 'd': 2, 'o': 31, 'w': 13, 'n': 45}
RETURN, DOWN, ESC = 36, 125, 53


def hhmmss(s):
    """ps prints thread times as M:SS.ss or H:MM:SS.ss."""
    parts = s.split(":")
    try:
        if len(parts) == 2:
            return int(parts[0]) * 60 + float(parts[1])
        if len(parts) == 3:
            return int(parts[0]) * 3600 + int(parts[1]) * 60 + float(parts[2])
    except ValueError:
        pass
    return None


def thread_times(pid):
    """[(stime, utime)] per thread, in seconds. ps -M lists the process then one row per thread."""
    out = subprocess.run(["ps", "-M", "-p", str(pid)], capture_output=True, text=True).stdout
    rows = []
    for line in out.splitlines()[1:]:
        m = re.search(r"(\d+:[\d:.]+)\s+(\d+:[\d:.]+)", line)
        if not m:
            continue
        st, ut = hhmmss(m.group(1)), hhmmss(m.group(2))
        if st is not None and ut is not None:
            rows.append((st, ut))
    return rows


def total_cpu(pid):
    out = subprocess.run(["ps", "-o", "time=", "-p", str(pid)], capture_output=True, text=True).stdout
    return hhmmss(out.strip()) or 0.0


def game_pid():
    out = subprocess.run(["pgrep", "-f", "horizon-loader"], capture_output=True, text=True).stdout
    return int(out.split()[0]) if out.split() else None


def logout():
    for _ in range(4):
        if b.game_window() is None:
            return True
        if not (b.focus_game() or b.focus_game(hide_others=True)):
            time.sleep(2)
            continue
        time.sleep(1)
        b.press(ESC, after=1.0)
        b.press(RETURN, after=1.5)
        for ch in "/shutdown":
            b.press(KEY[ch], hold=0.06, after=0.12)
        time.sleep(0.6)
        b.press(RETURN, after=1.5)
        time.sleep(14)
    return b.game_window() is None


def sample_window(pid, seconds, label):
    """CPU seconds consumed and frames rendered over one wall-clock window."""
    t0 = time.time()
    before, cpu0 = thread_times(pid), total_cpu(pid)
    mark = len(b.read_fps_csv(b.FPSCSV))
    time.sleep(seconds)
    after, cpu1 = thread_times(pid), total_cpu(pid)
    wall = time.time() - t0
    rows = b.read_fps_csv(b.FPSCSV)[mark:]

    per_thread = []
    for i in range(min(len(before), len(after))):
        d = (after[i][0] - before[i][0]) + (after[i][1] - before[i][1])
        if d > 0.01:
            per_thread.append(round(d, 2))
    per_thread.sort(reverse=True)

    proc_cpu = round(cpu1 - cpu0, 2)
    res = dict(
        label=label, wall_s=round(wall, 1),
        process_cpu_s=proc_cpu,
        process_cpu_pct_of_one_core=round(100.0 * proc_cpu / wall, 1),
        busiest_threads_cpu_s=per_thread[:6],
        threads=len(after),
        fps=round(statistics.median(r["fps"] for r in rows), 2) if rows else None,
        draws=round(statistics.median(r["draws"] for r in rows)) if rows else None,
    )
    print("  " + json.dumps(res), flush=True)
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--window", type=int, default=20)
    ap.add_argument("--character", type=int, default=1)
    ap.add_argument("--tag", default="cputime")
    args = ap.parse_args()

    b.kill_all()
    b.write_default_txt("full")
    b.apply_registry({})
    shutil.copyfile(f"{b.BASE}/dxvk.conf.orig", f"{b.GAME}/dxvk.conf")
    if os.path.exists(b.FPSCSV):
        os.remove(b.FPSCSV)

    env = dict(os.environ)
    env.update(b.BASE_ENV)
    subprocess.Popen([b.WINE, r"C:\HorizonXI\Ashita-cli.exe", "horizonxi.ini"],
                     cwd=b.GAME, env=env,
                     stdout=open(f"{b.RESULTS}/{args.tag}.wine.log", "wb"),
                     stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                     start_new_session=True)
    time.sleep(40)

    pid = game_pid()
    print(f"pid={pid}", flush=True)
    if pid is None:
        raise SystemExit("game did not start")

    out = {"tag": args.tag, "samples": []}

    b.focus_game() or b.focus_game(hide_others=True)
    for i in range(6):
        b.press(RETURN, after=1.0)
        time.sleep(11)
        rows = b.read_fps_csv(b.FPSCSV)[-3:]
        if rows and min(r["draws"] for r in rows) > 1200:
            break
        b.focus_game() or b.focus_game(hide_others=True)

    b.shot(args.tag, 1)
    out["samples"].append(sample_window(pid, args.window, "character-select"))

    for _ in range(args.character):
        b.press(DOWN, after=0.6)
    b.press(RETURN, after=1.5)
    time.sleep(4)
    b.press(RETURN, after=1.5)
    time.sleep(50)
    b.shot(args.tag, 2)

    out["samples"].append(sample_window(pid, args.window, "in-world"))
    out["samples"].append(sample_window(pid, args.window, "in-world-2"))

    out["logged_out"] = logout()
    json.dump(out, open(f"{b.RESULTS}/{args.tag}.json", "w"), indent=1)
    if not out["logged_out"]:
        print("WARNING: still logged in", file=sys.stderr)
    print("RESULT " + json.dumps(out))


if __name__ == "__main__":
    main()
