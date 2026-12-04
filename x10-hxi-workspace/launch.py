#!/usr/bin/env python3
"""Launch the client for a profile and attach x87sidecar. Does not drive it.

Split out of inworld.py because launching and driving need different process contexts: the
launch has to detach so the client outlives the launcher, while the driving has to run somewhere
that can actually post keystrokes (a detached process could focus the window but its synthesized
keys never reached the game). So: launch here, then drive with drive_inworld.py.

    python3 -u launch.py --profile profiles/lsb-max-x87-div1.json --boot lsb.ini --tag run1
    python3 -u drive_inworld.py --tag run1 --sample 45
"""
import argparse, importlib.util, json, os, shutil, subprocess, sys, time

WORK = "/Users/daniel/Games/hxi-workspace"
spec = importlib.util.spec_from_file_location("bench", f"{WORK}/bench.py")
b = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b)

iwspec = importlib.util.spec_from_file_location("inworld", f"{WORK}/inworld.py")
iw = importlib.util.module_from_spec(iwspec)
iwspec.loader.exec_module(iw)


def say(msg):
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tag", required=True)
    ap.add_argument("--profile", default=None)
    ap.add_argument("--boot", default="lsb.ini")
    ap.add_argument("--env", action="append", default=[])
    ap.add_argument("--boot-wait", type=int, default=300)
    args = ap.parse_args()

    profile = json.load(open(args.profile)) if args.profile else {}
    profile.setdefault("addons", "full")
    for kv in args.env:
        k, _, v = kv.partition("=")
        profile.setdefault("env", {})[k] = v

    os.makedirs(b.RESULTS, exist_ok=True)
    b.kill_all()
    b.write_default_txt(profile["addons"])
    b.apply_registry(profile.get("registry", {}), args.boot)
    dxvk_conf = profile.get("dxvk_conf")
    if dxvk_conf is None:
        shutil.copyfile(f"{b.BASE}/dxvk.conf.orig", f"{b.GAME}/dxvk.conf")
    else:
        open(f"{b.GAME}/dxvk.conf", "w").write(dxvk_conf)
    if os.path.exists(b.FPSCSV):
        os.remove(b.FPSCSV)

    env = dict(os.environ)
    env.update(b.BASE_ENV)
    env.update(profile.get("env", {}))
    for k, v in list(env.items()):
        if v in (None, ""):
            env.pop(k, None)

    log = open(f"{b.RESULTS}/{args.tag}.wine.log", "wb")
    t0 = time.time()
    argv = [b.WINE, r"C:\HorizonXI\Ashita-cli.exe", args.boot]
    say(f"launching {' '.join(argv)}")
    subprocess.Popen(argv, cwd=b.GAME, env=env, stdout=log, stderr=subprocess.STDOUT,
                     stdin=subprocess.DEVNULL, start_new_session=True)

    attach = env.get("X87_ATTACH", "")
    if attach:
        for _ in range(120):
            time.sleep(1)
            pids = [p for p in iw.game_pids() if iw.loader_pid_is_ready(p)]
            # Ashita-cli must be gone: it and the sidecar both write into horizon-loader's
            # address space, and attaching mid-injection makes Ashita fail with "Failed to write
            # to the remote memory for installation" and the client never renders.
            if pids and not any("ashita" in c for c in iw.client_comms()):
                alog = open(f"{b.RESULTS}/{args.tag}.sidecar.log", "wb")
                subprocess.Popen([attach, "--attach", str(pids[0])],
                                 stdout=alog, stderr=subprocess.STDOUT,
                                 stdin=subprocess.DEVNULL, start_new_session=True)
                say(f"x87sidecar attached to pid {pids[0]}")
                break
        else:
            say("WARNING: no game process appeared to attach to")

    deadline = time.time() + args.boot_wait
    while time.time() < deadline:
        time.sleep(3)
        if b.read_fps_csv(b.FPSCSV):
            say(f"rendering after {round(time.time() - t0)}s")
            return
    say(f"WARNING: no frames after {args.boot_wait}s")
    sys.exit(1)


if __name__ == "__main__":
    main()
