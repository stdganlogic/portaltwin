import collections
import csv
import pathlib
import numpy as np

TAU, GATE = 2.57e-6, 10.0
rows = csv.DictReader(open(pathlib.Path(__file__).resolve().parents[1] / "data/readings.csv", newline=""))
gates = collections.defaultdict(dict)
for r in rows:
    if r["status"] in ("ok", "start_not_seen"):
        key = (int(r["switch_rate_in_photo"]), r["gate_in_run"] or r["gate_end_approx"])
        q, v = r["quantity"], int(r["value"])
        assert gates[key].get(q, v) == v, (key, q)
        gates[key][q] = v
full = [k for k, g in gates.items() if len(g) == 3]
balanced = all(gates[k]["E"] == gates[k]["P"] + gates[k]["L"] for k in full)
print("complete gates", len(full), "E=P+L in all:", balanced)
assert full and balanced
rng = np.random.default_rng(1)
for rate in sorted({k[0] for k in gates}):
    g = [v for k, v in gates.items() if k[0] == rate]
    x = rate * TAU
    exp = dict(E=rate * GATE, P=rate * GATE / (1 + x), L=rate * GATE * x / (1 + x))
    out = []
    for q in "EPL":
        v = [d[q] for d in g if q in d]
        out.append(f"{q} {np.mean(v):.1f} ({len(v)} gates, exp {exp[q]:.1f})" if v else f"{q} -")
    ep = [d for d in g if "E" in d and "P" in d]
    if ep and rate >= 10000:
        E, P, n = sum(d["E"] for d in ep), sum(d["P"] for d in ep), len(ep)
        tau = (E - P) / P * GATE * n / E
        p = rng.normal(exp["P"] * n, np.sqrt(exp["E"] * n / (1 + x) ** 3), 200000)
        lost = rng.poisson(p * x)
        sim = lost / p * GATE * n / (p + lost)
        assert abs(tau - TAU) < 3 * np.std(sim), (rate, tau)
        out.append(f"tau {tau*1e6:.3f} +- {np.std(sim)*1e6:.3f} us (sim mean {np.mean(sim)*1e6:.3f})")
    print(rate, "; ".join(out))
