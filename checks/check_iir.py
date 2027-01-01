import os
import math
import pathlib
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[1]
TP = ROOT
BUILD = pathlib.Path(os.environ.get("BUILD", TP / "build"))
BUILD.mkdir(exist_ok=True)
GHDL = os.environ.get("GHDL", "ghdl")
OPTS = ["--std=08"]
B, F = 800, 12

def model(y0, n, k1, k2, s2):
    def step(x):
        c1 = (x + (1 << (k1 - 1))) >> k1
        c2 = (x + (1 << (k2 - 1))) >> k2 if (k2 > 0 and s2 != 0) else 0
        return x - c1 - c2 if s2 >= 0 else x - c1 + c2

    def out(z):
        return min(max(((z + (1 << (F - 1))) >> F) + B, 0), 4095)

    z = step((y0 - B) << F)
    res = [out(z)]
    for _ in range(n):
        z = step(z)
        res.append(out(z))
    return res

def eq1(n):
    g0 = math.exp(-(10 - 60) ** 2 / (2 * 12 ** 2))
    if n < 10:
        return B
    if n <= 60:
        g = math.exp(-(n - 60) ** 2 / 288)
        return B + 2800 * (g - g0) / (1 - g0)
    if n <= 80:
        return B + 2800 * math.exp(-(n - 60) ** 2 / 288)
    h = math.exp(-(80 - 60) ** 2 / 288)
    x = n - 80
    return B + 2800 * h * (math.exp(-x / 20) - 0.6 * math.exp(-x / 100)) / 0.4

subprocess.check_call([GHDL, "-a", *OPTS, str(TP / "rtl/iir_pulse_gen.vhd"),
                       str(TP / "tb/tb_iir_pulse_gen.vhd")], cwd=BUILD)
subprocess.check_call([GHDL, "-e", *OPTS, "tb_iir_pulse_gen"], cwd=BUILD)

N = 3000
ok = []
cases = [(618, 7, 9, 1), (900, 7, 9, 1), (0, 7, 9, 1), (4095, 7, 9, 1),
         (618, 12, 0, 0)]
for y0, k1, k2, s2 in cases:
    fn = f"iir_{y0}_{k1}_{k2}.txt"
    n = N if k1 < 12 else 60000
    subprocess.check_call([GHDL, "-r", *OPTS, "tb_iir_pulse_gen",
                           f"-gY0={y0}", f"-gN={n}", f"-gK1={k1}",
                           f"-gK2={k2}", f"-gS2={s2}", f"-gFNAME={fn}"],
                          cwd=BUILD, stdout=subprocess.DEVNULL)
    rtl = [int(v) for v in (BUILD / fn).read_text().split()]
    ref = model(y0, n, k1, k2, s2)
    ok.append(rtl == ref)
    t800 = next(i for i in range(len(rtl)) if all(v == B for v in rtl[i:]))
    print(f"start {y0:4d}, K1={k1:2d} K2={k2} S2={s2:+d}: RTL = model: "
          f"{rtl == ref}; first output {rtl[0]}; min {min(rtl)}, "
          f"max {max(rtl)}; exactly 800 from {t800 / 100:.2f} us on")

rtl = [int(v) for v in (BUILD / "iir_618_7_9.txt").read_text().split()]
err = max(abs(rtl[k] - eq1(256 + k)) for k in range(len(rtl)))
ok.append(err < 2)
print(f"tail vs the pulse equation, samples 256..{256 + N}: max difference {err:.2f} counts")
assert all(ok), "check_iir failed"
