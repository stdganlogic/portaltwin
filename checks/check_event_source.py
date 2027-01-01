import os
import pathlib
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parents[1]
BUILD = pathlib.Path(os.environ.get("BUILD", ROOT / "build"))
BUILD.mkdir(exist_ok=True)
GHDL = os.environ.get("GHDL", "ghdl")
OPTS = ["--std=08"]
M32, M = 0xFFFFFFFF, 2**32 - 1
F = 100_000_000
SEEDS = (123456789, 362436069, 521288629, 88675123)

def xorshift(n, seeds=SEEDS):
    x, y, z, w = seeds
    out = []
    for _ in range(n):
        out.append(w)
        t = (x ^ (x << 11)) & M32
        x, y, z = y, z, w
        w = w ^ (w >> 19) ^ t ^ (t >> 8)
    return out

def ghdl(*args, **kw):
    return subprocess.run([GHDL, *args], cwd=BUILD, capture_output=True, text=True, **kw)

def pattern(r, n=50_000_000, dead=256):
    T = M - (-((-r * M) // F))
    x, y, z, w = SEEDS
    high, groups, prev, acc, nxt = 0, 0, False, 0, -1
    for k in range(n):
        ev = w > T
        if ev:
            high += 1
            if not prev:
                groups += 1
            if k >= nxt:
                acc += 1
                nxt = k + dead + 1
        prev = ev
        t = (x ^ (x << 11)) & M32
        x, y, z = y, z, w
        w = w ^ (w >> 19) ^ t ^ (t >> 8)
    exp = r * n / F
    good = abs(high - exp) < 5 * exp ** 0.5
    return good, (f"   {r} counts/s: event clocks {high} (expected {exp:.0f}), "
                  f"mean group size {high / groups:.4f}; pulses accepted {acc} = "
                  f"{acc / exp:.3f} of the programmed rate (dead-time limit "
                  f"1/(1 + r tau) = {1 / (1 + r * dead / F):.3f})")

def rtl_checks():
    ok = []
    srcs = [ROOT / "rtl/xorshift128.vhd", ROOT / "rtl/presented_radiation.vhd",
            ROOT / "tb/tb_xorshift128.vhd", ROOT / "tb/tb_presented_radiation.vhd",
            ROOT / "tb/tb_xorshift_zero.vhd"]
    assert ghdl("-a", *OPTS, *map(str, srcs)).returncode == 0

    ghdl("-e", *OPTS, "tb_xorshift128")
    ghdl("-r", *OPTS, "tb_xorshift128")
    rtl = [int(a) * 65536 + int(b) for a, b in
           (l.split() for l in (BUILD / "xs_out.txt").read_text().splitlines())]
    bad = sum(a != b for a, b in zip(rtl, xorshift(len(rtl))))
    ok.append(bad == 0 and len(rtl) == 100_000 and rtl[1] == 3701687786)
    print(f"1. xorshift128: {bad} mismatches in {len(rtl)} values; second value "
          f"{rtl[1]} (Marsaglia's first output 3701687786)")

    r = 100_000
    T = M - (-((-r * M) // F))
    ghdl("-e", *OPTS, "tb_presented_radiation")
    ghdl("-r", *OPTS, "tb_presented_radiation", "-gN=1000000",
         f"-gT_HI={T >> 16}", f"-gT_LO={T & 0xFFFF}")
    rtl = [int(v) for v in (BUILD / "pr_events.txt").read_text().split()]
    ref = [k + 1 for k, u in enumerate(xorshift(1_000_000)) if u > T and k + 1 < 1_000_000]
    ok.append(rtl == ref and len(rtl) > 0)
    print(f"2. presented_radiation, 10^6 clocks at 10^5 counts/s: RTL {len(rtl)} events, "
          f"model {len(ref)}, identical: {rtl == ref}")

    ghdl("-e", *OPTS, "tb_xorshift_zero")
    res = ghdl("-r", *OPTS, "tb_xorshift_zero", "--stop-time=100ns")
    refused = res.returncode != 0 and "must not all be zero" in res.stdout + res.stderr
    ok.append(refused)
    print(f"3. all-zero seeds: refused = {refused}")
    return ok

if __name__ == "__main__":
    with ProcessPoolExecutor(2) as pool:
        runs = pool.map(pattern, (100_000, 3_000))
        ok = rtl_checks()
        print("4. event pattern, model, 0.5 s:")
        for good, text in runs:
            ok.append(good)
            print(text)
    sys.exit(0 if all(ok) else 1)
