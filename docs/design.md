# Design description

All blocks use one clock and an asynchronous reset, active high. The VHDL uses only the IEEE
libraries. The complete design is `twin_top`; `twin_top_display` is the same design with a rate
meter and the 7-segment display of the board.

## Signal chain

1. **`radiation_control`** converts the count rate *r* (counts/s) into a threshold
   *T* = (2³² − 1) − ⌈*r* (2³² − 1) / *f*⌉, where *f* is the clock frequency. It uses a sequential
   divider. A new threshold is ready 34 clock cycles after a new rate, or after at most 66 if the
   rate changes during a division.
2. **`presented_radiation`** compares a 32-bit random number *u* with *T* in every clock cycle.
   An event occurs when *u* > *T*. The random numbers come from **`xorshift128`** (Marsaglia, 2003).
3. **`manual_trigger`** gives one trigger for each press of a button. It contains **`debounce`**
   and **`one_pulser`**.
4. **`pulse_generator`** produces one pulse for each accepted trigger:
   - **`addr_generator`** reads the 256 samples of the ROM. A trigger that arrives during the
     readout is ignored and reported on `trig_lost`. The dead time is 256 clock cycles, so two
     pulses are at least 257 clock cycles apart.
   - **`pulse_shape_ROM`** (file `pulse_shape_generator.vhd`) contains the first 2.56 µs of the pulse.
   - **`iir_pulse_gen`** continues the tail after the last ROM sample until the output is
     exactly at the baseline.
5. The upper bits of the output pass through a register to the output pins.

`rate_meter` counts events, pulses and lost events during a gate of 10 s, `bin2bcd` converts the
selected value to decimal digits, and `display_driver` shows it.

## Why the divider was replaced

The first version of the rate control, `rtl_first_version/radiation_control_first.vhd`, computes
the threshold with a combinational multiplication and division. The result is correct, but the
circuit is too slow for the 100 MHz clock. The present version divides sequentially, one quotient
bit in each clock cycle, and gives the same threshold. `tb/tb_rate_versions.vhd` compares both.
Each block implemented alone on the Artix-7 (separate builds, not included here):

| Rate control | LUTs | DSP blocks | Maximum clock | New threshold after |
|---|---|---|---|---|
| First version, combinational | 1211 | 4 | 32 MHz | no clock cycles (combinational) |
| Present version, sequential | 163 | 0 | 158 MHz | 34 clock cycles |

## Why the LFSR was replaced

The first version of the event source, `rtl_first_version/presented_radiation_first.vhd`, compares
the state of a 32-bit linear feedback shift register (LFSR) with the same threshold. The register
shifts by one bit in each clock cycle, so consecutive values are related: after an event, the next
value is again above the threshold with a probability of about one half. The events come in groups
with a mean size of two, and all events of a group after the first fall in the dead time and are
lost. `tb/tb_event_sources.vhd` runs both sources at 100 000 counts/s, each with its own address
generator. The number of events is close to the programmed rate for both, but the number of pulses
is not:

| Source | Events in 20 ms (expected 2000) | Mean group size | Pulses / programmed rate |
|---|---|---|---|
| First version, LFSR | 1988 | 1.97 | 0.44 |
| Present version, xorshift128 | 1930 | 1.00 | 0.78 |

With random events, the dead time of 2.56 µs alone gives 0.80.

## Parameters

| Parameter | Block | Default | Meaning |
|---|---|---|---|
| `FCLK_HZ` | `radiation_control` | 100 000 000 | clock frequency in Hz |
| `SEED_X`, `SEED_Y`, `SEED_Z`, `SEED_W` | `presented_radiation` | from Marsaglia | seeds of the random generator, not all zero |
| `BASELINE` | `iir_pulse_gen` | 800 | baseline of the output, must be equal to the baseline of the ROM |
| `K1`, `K2`, `S2` | `iir_pulse_gen` | 7, 9, +1 | shifts of the tail, computed by `base/gen_pulse_rom.py` |
| `F` | `iir_pulse_gen` | 12 | fraction bits of the tail |
| `DB_CLKS` | `debounce` | 2 000 000 | debounce time in clock cycles (20 ms) |
| `DAC_BITS` | `twin_top` | 10 | number of output bits on the pins |
| `STRETCH_CLKS` | `twin_top` | 10 000 000 | time that an LED stays on (100 ms) |
| `GATE_CLKS` | `rate_meter` | 1 000 000 000 | gate of the rate meter (10 s) |

The count rate is the only parameter that is changed while the twin runs. For another pulse shape,
change the values at the top of `base/gen_pulse_rom.py`, run it, and copy the ROM contents and the
values of `K1`, `K2` and `S2` into the design.

## Controls and outputs on the Nexys A7

| Element | Function |
|---|---|
| SW15..SW0 | count rate in counts/s, binary |
| BTNC | one pulse for each press |
| CPU_RESETN | reset; the random sequence starts again from the seeds |
| BTNU | `twin_top_display`: next value on the display |
| LD0 | threshold ready |
| LD1, LD2, LD3 | event, pulse, lost event |
| Display | `twin_top_display`: `E` events, `P` pulses, `L` lost events in the last gate |
| JA1..JA4, JA7..JA10, JB1, JB2 | output, most significant bit on JA1 (ports `DAC[9]`..`DAC[0]`) |
