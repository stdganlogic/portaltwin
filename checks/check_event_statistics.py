import itertools
import os
import pathlib
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from scipy import stats

ROOT = pathlib.Path(__file__).resolve().parents[1]
BUILD = pathlib.Path(os.environ.get("BUILD", ROOT / "build"))
EXE = BUILD / "event_statistics"
M, F, N = 2**32 - 1, 10**8, 10**10
RATES = (400, 3000, 10000, 65535)
PART, WINDOW = 4 * 10**9, 256
REC = np.dtype([("n", "<u8"), ("u", "<u4")])


def threshold(r):
    return M - (-((-r * M) // F))


def seeds():
    yield 123456789, 362436069, 521288629, 88675123
    g = np.random.default_rng(2027)
    for _ in range(7):
        yield tuple(int(k) for k in g.integers(1, 2**32, 4))


def run(gen, n, seed):
    out = subprocess.run([EXE, gen, str(n), str(threshold(max(RATES))), *map(str, seed)],
                         capture_output=True, check=True).stdout
    return np.frombuffer(out, REC)


def tests(ev, r, n):
    T = threshold(r)
    p = (M - T) / 2**32
    t = ev["n"][ev["u"] > T].astype(np.int64)
    res = {"count": 2 * stats.norm.sf(abs(len(t) - n * p) / np.sqrt(n * p * (1 - p)))}
    d = np.diff(t)
    lp = np.log1p(-p)
    edges = np.unique(np.ceil(np.log1p(-np.arange(1, 50) / 50) / lp).astype(np.int64))
    cdf = np.concatenate(([0], -np.expm1(edges * lp), [1]))
    obs = np.bincount(np.searchsorted(edges, d, side="left"), minlength=len(edges) + 1)
    res["interval"] = stats.chisquare(obs, np.diff(cdf) * len(d)).pvalue
    v = -np.expm1(d * lp) - 0.5
    v = v - v.mean()
    for k in range(1, 6):
        rho = (v[:-k] @ v[k:]) / (v @ v)
        res[f"lag {k}"] = 2 * stats.norm.sf(abs(rho) * np.sqrt(len(v) - k))
    win = int(20 / p)
    k = n // win
    c = np.bincount(t[t < k * win] // win, minlength=k)
    disp = c.var(ddof=1) / (win * p * (1 - p))
    sd = np.sqrt(2 / (k - 1) + 1 / (k * 20))
    res["disp"] = 2 * stats.norm.sf(abs(disp - 1) / sd)
    return res, len(t), disp, int((d == 1).sum()), len(d) * p


def coincidences(a, b, w):
    return int((np.searchsorted(b, a + w, side="right")
                - np.searchsorted(b, a - np.minimum(a, w), side="left")).sum())


def pair_tests(times, p):
    z = []
    for w in (0, WINDOW):
        m = 2 * w + 1
        mean = PART * m * p**2
        sigma = np.sqrt(PART * (m * (p**2 - p**4) + 2 * m * (m - 1) * (p**3 - p**4)))
        z.append([(coincidences(a, b, w) - mean) / sigma
                  for a, b in itertools.combinations(times, 2)])
    return np.array(z)


def main():
    BUILD.mkdir(parents=True, exist_ok=True)
    subprocess.run([os.environ.get("CC", "cc"), "-O3", "-o", EXE, ROOT / "checks/event_statistics.c"], check=True)
    allp = []
    def job(s):
        ev = run("xs", N, s)
        early = ev["n"][ev["n"] < PART].astype(np.uint32)
        return [tests(ev, r, N) for r in RATES], early
    with ThreadPoolExecutor(4) as ex:
        out, times = zip(*ex.map(job, seeds()))
    for j, r in enumerate(RATES):
        rows = [o[j] for o in out]
        print(f"\nxorshift128, {r} counts/s: {sum(x[1] for x in rows)} events, expected "
              f"{8 * N * (M - threshold(r)) / 2**32:.0f}; variance/mean "
              f"{np.mean([x[2] for x in rows]):.4f}; intervals of 1 clock "
              f"{sum(x[3] for x in rows)}, expected {sum(x[4] for x in rows):.1f}")
        for name in rows[0][0]:
            ps = [x[0][name] for x in rows]
            allp += ps
            print(f"  {name:9s} p = " + " ".join(f"{q:.3f}" for q in ps))
    allp = np.array(allp)
    print(f"\n{len(allp)} p-values: smallest {allp.min():.2g}, limit for 1 % in all tests "
          f"together {0.01 / len(allp):.2g}; below 0.05: {(allp < 0.05).sum()} "
          f"(expected {0.05 * len(allp):.0f})")
    limit = 0.01 / len(allp)
    ok = allp.min() > limit
    z = pair_tests(times, (M - threshold(max(RATES))) / 2**32)
    pair_limit = stats.norm.isf(0.005 / z.size)
    print(f"{z.shape[1]} pairs of seed sets, {max(RATES)} counts/s, {PART / F:.0f} s: coincidences in the "
          f"same clock differ by at most {abs(z[0]).max():.1f} sigma, within {WINDOW} clocks by at most "
          f"{abs(z[1]).max():.1f} sigma, limit {pair_limit:.1f}")
    ok = ok and abs(z).max() < pair_limit
    n = 10**9
    ev = run("lfsr", n, (0x00FA00AB, 0, 0, 0))
    for r in (3000, 65535):
        res, k, disp, ones, e1 = tests(ev, r, n)
        print(f"first-version LFSR, {r} counts/s: variance/mean {disp:.2f}, intervals of "
              f"1 clock {ones}, expected {e1:.1f}; p interval {res['interval']:.1g}, "
              f"p disp {res['disp']:.1g}")
        ok = ok and res["interval"] < limit and res["disp"] < limit
    print("event statistics: " + ("ALL TESTS PASSED" if ok else "FAILED"))
    return ok

if __name__ == "__main__":
    sys.exit(0 if main() else 1)
