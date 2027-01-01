import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
TP = ROOT
BUILD = pathlib.Path(os.environ.get("BUILD", TP / "build"))
BUILD.mkdir(exist_ok=True)
sys.path.insert(0, str(TP / "checks"))
from check_iir import model
from compare_ila import rom_values

GHDL = os.environ.get("GHDL", "ghdl")
OPTS = ["--std=08"]
T1, T2, T3, T4 = 5, 100, 1500, 1900

srcs = [ROOT / "rtl/pulse_shape_generator.vhd", TP / "rtl/addr_generator.vhd",
        TP / "rtl/iir_pulse_gen.vhd", TP / "rtl/pulse_generator.vhd",
        TP / "tb/tb_pulse_generator.vhd"]
subprocess.check_call([GHDL, "-a", *OPTS, *map(str, srcs)], cwd=BUILD)
subprocess.check_call([GHDL, "-e", *OPTS, "tb_pulse_generator"], cwd=BUILD)
subprocess.check_call([GHDL, "-r", *OPTS, "tb_pulse_generator"], cwd=BUILD,
                      stdout=subprocess.DEVNULL)

rom = [int(h, 16) for h in re.findall(r'x"([0-9A-Fa-f]{3})"',
                                      (ROOT / "rtl/pulse_shape_generator.vhd").read_text())]
rows = [l.replace("'", "").split() for l in (BUILD / "pg_out.txt").read_text().splitlines()]
y = [int(r[1]) for r in rows]
lost = [int(r[0]) for r in rows if r[2] == "1"]

print("\n--- pulse_generator ---")
ref = rom_values()
rom_bad = sum(a != b for a, b in zip(rom, ref)) + abs(len(rom) - len(ref))
print(f"0. ROM contents against the pulse equation: {rom_bad} mismatches in {len(rom)} values")
ok_rom = all(y[T1 + 2 + k] == rom[k] for k in range(256))
tail = model(rom[255], T3 - (T1 + 258), 7, 9, 1)
ok_tail = all(y[T1 + 258 + j] == tail[j] for j in range(T3 - (T1 + 258)))
print(f"1. first pulse: ROM samples 0..255 at T+2..T+257: {ok_rom}; "
      f"tail = IIR model from sample 255: {ok_tail}")
print(f"   around the handoff: {y[T1 + 252:T1 + 262]} (ROM 250..255 = {rom[250:256]})")
print(f"2. trig_lost at clocks {lost} (trigger during readout at {T2})")
same = all(y[T3 + i] == y[T1 + i] for i in range(T4 - T3))
print(f"3. pulse at T3 (after recovery) identical to first pulse: {same}")
ok_re = all(y[T4 + 2 + k] == rom[k] for k in range(256))
print(f"4. restart during the tail at T4: tail {y[T4 - 2:T4 + 2]}, "
      f"then ROM 0..255 at T4+2..: {ok_re}; first values {y[T4 + 2:T4 + 6]}")
assert rom_bad == 0 and ok_rom and ok_tail and same and ok_re and lost == [T2], "check_pulse_generator failed"
