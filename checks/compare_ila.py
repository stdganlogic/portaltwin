import contextlib
import csv
import io
import pathlib
import runpy
import sys

TP = pathlib.Path(__file__).resolve().parents[1]
B, F, K1, K2, S2 = 800, 12, 7, 9, 1

def rom_values():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    plt.show = lambda *a, **k: None
    with contextlib.redirect_stdout(io.StringIO()):
        ns = runpy.run_path(str(TP / "base/gen_pulse_rom.py"), run_name="rom")
    plt.close("all")
    return ns["values"]

def model(n_total, rom):
    def step(x):
        c1 = (x + (1 << (K1 - 1))) >> K1
        c2 = (x + (1 << (K2 - 1))) >> K2
        return x - c1 - c2 if S2 >= 0 else x - c1 + c2

    def out(z):
        return min(max(((z + (1 << (F - 1))) >> F) + B, 0), 4095)

    y = list(rom[:n_total])
    z = (rom[-1] - B) << F
    while len(y) < n_total:
        z = step(z)
        y.append(out(z))
    return y

def read_capture(path):
    with open(path, newline="") as f:
        rows = list(csv.reader(f))
    head = [h.strip() for h in rows[0]]
    body = rows[1:]
    radix = ["UNSIGNED"] * len(head)
    if body and body[0][0].strip().lower().startswith("radix"):
        radix = [r.strip().split()[-1].upper() for r in body[0]]
        body = body[1:]

    def conv(v, rdx):
        v = v.strip()
        if rdx == "HEX":
            return int(v, 16)
        if rdx == "BINARY":
            return int(v, 2)
        return int(v)

    cols = {}
    for j, h in enumerate(head):
        base = h.split("[")[0]
        base = base.split("/")[-1]
        try:
            cols[base] = [conv(r[j], radix[j]) for r in body]
        except ValueError:
            pass
    return cols

def main(path):
    c = read_capture(path)
    for name in ("pulse_out", "trig", "trig_lost"):
        if name not in c:
            sys.exit(f"column {name} not found; columns: {sorted(c)}")
    y, trig, lost = c["pulse_out"], c["trig"], c["trig_lost"]
    n = len(y)
    acc = [t for t in range(n) if trig[t] == 1 and lost[t] == 0]
    if not acc:
        sys.exit("no accepted trigger in the capture")
    rom = rom_values()
    ref = model(n, rom)

    total, bad, first_bad = 0, 0, []
    for i, t in enumerate(acc):
        end = acc[i + 1] + 2 if i + 1 < len(acc) else n
        seg = range(t + 2, min(end, n))
        for s in seg:
            total += 1
            if y[s] != ref[s - t - 2]:
                bad += 1
                if len(first_bad) < 10:
                    first_bad.append((s, y[s], ref[s - t - 2]))
    lost_n = sum(1 for t in range(n) if trig[t] == 1 and lost[t] == 1)
    print(f"capture: {n} samples, {len(acc)} accepted triggers, {lost_n} lost")
    print(f"compared {total} samples after accepted triggers: {bad} mismatches")
    for s, got, exp in first_bad:
        print(f"  sample {s}: board {got}, model {exp}")
    pre = acc[0]
    if pre > 2 and all(v == B for v in y[:pre + 2]):
        print(f"before the first trigger the output is at the baseline {B} "
              f"({pre + 2} samples)")

    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        t0 = acc[0]
        tt = [(s - t0) / 100.0 for s in range(n)]
        fig, ax = plt.subplots(figsize=(6, 3))
        ax.plot(tt, y, color="k", lw=0.8, label="FPGA (ILA)")
        for i, t in enumerate(acc):
            end = acc[i + 1] + 2 if i + 1 < len(acc) else n
            xs = [(s - t0) / 100.0 for s in range(t + 2, min(end, n))]
            ax.plot(xs, ref[:len(xs)], color="r", lw=0.6, ls="--",
                    label="model" if i == 0 else None)
        ax.set_xlabel("time after the first trigger (us)")
        ax.set_ylabel("pulse_out (12-bit code)")
        ax.legend(frameon=False)
        fig.tight_layout()
        png = pathlib.Path(path).with_suffix(".png")
        fig.savefig(png, dpi=150)
        print(f"figure: {png}")
    except ImportError:
        pass
    return 0 if bad == 0 else 1

if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python3 compare_ila.py <capture.csv>")
    sys.exit(main(sys.argv[1]))
