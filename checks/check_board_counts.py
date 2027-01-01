import collections
import csv
import os
import pathlib
import subprocess
import sys

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
BUILD = pathlib.Path(os.environ.get("BUILD", ROOT / "build"))
EXE = BUILD / "board_counts"
F, DEAD, GATE = 10**8, 256, 10
GATES = max(30, int(sys.argv[1])) if len(sys.argv) > 1 else 100
MUST_BE_IDENTICAL = {80, 10000, 50000, 65535}


def seconds(t):
    t = int(t)
    return t // 10000 * 3600 + t // 100 % 100 * 60 + t % 100


def board():
    gates = collections.defaultdict(dict)
    with open(ROOT / "data/readings.csv", newline="") as f:
        for r in csv.DictReader(f):
            if r["status"] in ("ok", "start_not_seen"):
                name = r["gate_in_run"] or r["gate_end_approx"]
                gates[int(r["switch_rate_in_photo"]), name][r["quantity"]] = int(r["value"])
    return gates


def model(rates):
    subprocess.run([os.environ.get("CC", "cc"), "-O3", "-o", EXE,
                    ROOT / "checks/board_counts.c", "-lpthread"], check=True)
    out = subprocess.run([EXE, "0", str(GATES - 1), str(os.cpu_count()), *map(str, rates)],
                         capture_output=True, text=True, check=True).stdout
    table = {}
    for line in out.splitlines():
        gate, rate, e, p, lost = map(int, line.split())
        table[gate, rate] = dict(E=e, P=p, L=lost)
    return table


def find(ref, rate, name, values, start):
    def same(gate):
        return all(ref[gate, rate][q] == v for q, v in values.items())
    if name[0] not in "AB":
        return 1 + round((seconds(name) - start) / GATE)
    gate = int(name[1:]) - 1
    return next((g for g in (gate, *range(GATES)) if same(g)), None)


def main():
    BUILD.mkdir(parents=True, exist_ok=True)
    gates = board()
    ref = model(sorted({rate for rate, _ in gates}))
    start = min(seconds(name) for _, name in gates if name[0] not in "AB")
    total = equal = 0
    ok = True
    for (rate, name), values in gates.items():
        gate = find(ref, rate, name, values, start)
        bad = [q for q, v in values.items() if gate is None or ref[gate, rate][q] != v]
        total += len(values)
        equal += len(values) - len(bad)
        ok = ok and not (bad and rate in MUST_BE_IDENTICAL)
        print(f"{rate:6d} counts/s, gate {'?' if gate is None else gate:>2}: "
              + ", ".join(f"{q} {v}" for q, v in values.items())
              + (f"; not equal to the model: {' '.join(bad)}" if bad else ""))
    print(f"board counts: {equal} of {total} readings identical to the model")

    rate = max(MUST_BE_IDENTICAL)
    x = rate * DEAD / F
    pulses = rate * GATE / (1 + x)
    expected = pulses * x
    sigma = np.sqrt(expected + x**2 * rate * GATE / (1 + x)**3) / np.sqrt(GATES)
    lost = np.mean([ref[g, rate]["L"] for g in range(GATES)])
    ok = ok and abs(lost - expected) < 4 * sigma
    print(f"lost events of the model, mean of {GATES} gates at {rate} counts/s: {lost:.0f} "
          f"(expected {expected:.0f} +- {sigma:.0f} for a dead time of {DEAD} clocks)")
    print("board counts: " + ("ALL TESTS PASSED" if ok else "FAILED"))
    return ok


if __name__ == "__main__":
    sys.exit(0 if main() else 1)
