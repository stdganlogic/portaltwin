# PortalTwin

[![tests](https://github.com/stdganlogic/portaltwin/actions/workflows/tests.yml/badge.svg)](https://github.com/stdganlogic/portaltwin/actions/workflows/tests.yml)

An FPGA design that produces the signal of a radiation portal monitor detector in digital form,
with random events at a programmed count rate. New electronics for portal monitors can be tested
with a known signal, without a radioactive source. PortalTwin is an emulator of the detector
signal, the signal-generation part of a digital twin of a radiation portal monitor.

This repository contains the VHDL code, the testbenches and the board data of the design.

![Block diagram](docs/block_diagram.png)

## Results

The output recorded on a Nexys A7-100T board is identical to the bit-exact model in all
15 358 samples after the first trigger, in both records:

![Board output and model](docs/board_vs_model.png)

| | |
|---|---|
| Clock | 100 MHz, one output sample every 10 ns |
| Resources on the Artix-7 100T | 476 LUTs (0.75 %), 428 flip-flops, one 18 kbit block RAM, no DSP blocks |
| Count rates checked on the board | 80 to 65 535 counts/s |
| Dead time | 256 clock cycles = 2.56 µs; measured on the board 2.56 to 2.58 µs |
| Repeatability | the same sequence starts again after every reset (checked in simulation and on the board) |
| Portability | VHDL-2008 with the IEEE libraries only, no vendor IP cores |

![Display of the board](docs/board_display.jpg)

*Display of the board at 50 000 counts/s: 442 351 pulses in 10 s. The expected value,
with the dead time, is 443 262.*

## Quick start

Requirements: [GHDL](https://github.com/ghdl/ghdl) 4.1 or later, Python 3, numpy, scipy, matplotlib and a C compiler.
On Ubuntu 24.04:

```sh
sudo apt install ghdl ghdl-mcode gcc python3-numpy python3-scipy python3-matplotlib
sh run_all.sh
```

The script runs all simulations and compares the board records with the model. It takes
2 to 5 minutes and ends with

```
all parts finished without a failure
```

If a part fails, the script lists it and returns a non-zero exit code. Set `GHDL` and `PYTHON`
to use other programs.

To build the bitstreams with Vivado (tested with 2025.2, results in `vivado/out/`):

```sh
vivado -mode batch -source vivado/build.tcl
vivado -mode batch -source vivado/build.tcl -tclargs twin_top_display
```

On the board, set the count rate in binary on SW15..SW0, or press BTNC for a single pulse.
All controls, ports and parameters are described in [docs/design.md](docs/design.md).

## Where to find the results

| Result | Files |
|---|---|
| Rate control: 641 cases, and 302 values at 100 and 125 MHz | `tb/tb_radiation_control.vhd`, `tb/tb_rate_formula.vhd` |
| Rate control against the first version | `tb/tb_rate_versions.vhd` |
| Rate control, changes of the rate at any time | `tb/tb_rate_update.vhd` |
| Random generator and event source | `checks/check_event_source.py` |
| Statistical test of the events (bit-exact model): number, intervals, correlation and variance, 8 seed sets, 100 s each; coincidences between the seed sets | `checks/check_event_statistics.py`, `checks/event_statistics.c` |
| Event source against the first version (LFSR) | `tb/tb_event_sources.vhd` |
| Address generator and dead time | `tb/tb_addr_generator.vhd`, `tb/tb_dead_time.vhd` |
| Pulse equation, ROM contents, shifts of the tail | `base/gen_pulse_rom.py` |
| Tail and complete pulse against the model | `checks/check_iir.py`, `checks/check_pulse_generator.py` |
| Push-button trigger | `tb/tb_one_pulser.vhd` |
| Complete design, 50 000 counts/s for 10 ms | `tb/tb_twin_top.vhd` |
| Same sequence after a reset | `tb/tb_repeat.vhd` |
| Resources and timing of the complete design | `vivado/reports/` |
| Count rates and dead time on the board | `data/readings.csv`, `data/display_photos/`, `checks/dead_time.py` |
| Board counts against the model, gate by gate | `data/readings.csv`, `checks/check_board_counts.py`, `checks/board_counts.c` |
| Board output against the model | `data/ila_*.csv`, `checks/compare_ila.py` |

Not included: the other blocks of the first version of the design, and the separate builds of
the single blocks.

## Folders

| Folder | Content |
|---|---|
| `rtl/` | the design: `twin_top` is the twin, `twin_top_display` adds a rate meter and the display |
| `constraints/` | pins of the Nexys A7-100T, one file for each top level |
| `tb/`, `checks/` | testbenches and comparisons with the models |
| `base/` | script for the ROM contents and the shifts of the tail |
| `data/` | board measurements: display readings, the 88 photos they were read from, logic analyzer records; see [data/README.md](data/README.md) |
| `vivado/` | build scripts, reports, bitstreams, and the logic analyzer build |
| `rtl_first_version/` | rate control, event source (LFSR) and address generator of the first version, used only for comparison in three testbenches |

## Citation and licence

Please cite this repository; see [CITATION.cff](CITATION.cff).
The code is available under the [Apache License 2.0](LICENSE).

The work was supported by the International Atomic Energy Agency through the Coordinated Research
Projects J02014 and J02015.
