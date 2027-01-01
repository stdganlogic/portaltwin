import pathlib
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "checks"))
from compare_ila import model, read_capture, rom_values

rom = rom_values()

def load(name):
    c = read_capture(ROOT / "data" / name)
    y = c["pulse_out"]
    pairs = list(zip(c["trig"], c["trig_lost"]))
    acc = [i for i, (t, l) in enumerate(pairs) if t and not l]
    lost = [i for i, (t, l) in enumerate(pairs) if l]
    ref = model(len(y), rom)
    m = [800] * len(y)
    for t in acc:
        for s in range(t + 2, len(y)):
            m[s] = ref[s - t - 2]
    assert m == y, "the capture differs from the model"
    return y, m, acc, lost

plt.rcParams.update({"font.size": 10, "axes.spines.top": False, "axes.spines.right": False})
fig, (a1, a2) = plt.subplots(1, 2, figsize=(10, 3.4))

y, m, acc, _ = load("ila_man_trig.csv")
t0 = acc[0]
r = range(t0 - 50, t0 + 1000)
a1.plot([(s - t0) / 100 for s in r], [m[s] for s in r], color="0.6", lw=1.6, label="model")
r = list(range(t0 - 50, t0 + 220, 6)) + list(range(t0 + 220, t0 + 1000, 25))
a1.plot([(s - t0) / 100 for s in r], [y[s] for s in r], "o", ms=3.5, mfc="none",
        mec="#0a5ea8", mew=0.9, label="board (not all samples drawn)")
a1.set_xlabel("time after the trigger (µs)")
a1.set_ylabel("output (12-bit code)")
a1.set_title("One pulse, started with the push button", fontsize=10)
a1.legend(frameon=False)

y, m, acc, lost = load("ila_trig.csv")
t0 = acc[0]
a2.plot([(s - t0) / 100 for s in range(len(y))], y, color="#0a5ea8", lw=0.9)
a2.plot([(t - t0) / 100 for t in acc], [3950] * len(acc), "v", ms=5, color="k", label="accepted trigger")
a2.plot([(t - t0) / 100 for t in lost], [4400] * len(lost), "x", ms=6, color="#b03010", mew=1.4,
        label="lost trigger")
a2.set_ylim(0, 5600)
a2.set_xlabel("time after the first trigger (µs)")
a2.set_title("Random pulses at 50 000 counts/s", fontsize=10)
a2.legend(frameon=False, ncol=2, loc="upper center")

fig.tight_layout()
fig.savefig(ROOT / "docs/board_vs_model.png", dpi=150)
