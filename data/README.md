# Board measurements

Recorded in December 2026 on a Nexys A7-100T with `twin_top_display`.

| File | Content |
|---|---|
| `readings.csv` | the 88 display readings, one row for each photo |
| `display_photos/` | the photos of the display from which the readings were taken |
| `ila_man_trig.csv` | logic analyzer record of one pulse started with the push button |
| `ila_trig.csv` | logic analyzer record of a pulse train at 50 000 counts/s |

## Display readings

The first character on the display is the quantity: `E` events, `P` pulses, `L` lost events.
The number is the count in the last gate of 10 s. The board appears rotated in the photos.

| Column | Meaning |
|---|---|
| `file` | photo in `display_photos/` |
| `photo_time`, `gate_end_approx` | local time (hhmmss) of the photo and of the end of the gate, where known |
| `switch_rate_in_photo` | rate set on the switches, in counts/s |
| `quantity`, `value` | reading |
| `status` | see below |
| `expected`, `sigma`, `difference_sigma` | expected count with the dead time of 2.56 µs, its statistical uncertainty, and the difference in units of this uncertainty |
| `gate_in_run` | name of the gate; photos with the same name show the same gate |

| Status | Meaning |
|---|---|
| `ok` | the rate was constant during the gate |
| `start_not_seen` | the start of the gate is not on a photo; the rate is taken as constant |
| `mixed` | the switches were changed during the gate; not used |
| `before_first_gate` | no gate was complete yet; not used |
| `partly_visible` | the number cannot be read completely; not used |

`checks/dead_time.py` calculates the mean values and the dead time from this table.
`checks/check_board_counts.py` compares the readings with the bit-exact model, gate by gate after
the reset. All readings at 80, 10 000, 50 000 and 65 535 counts/s are identical to the model. The
rate of 256 counts/s was set with a single switch, which later showed a faulty contact.

The measurements were made with an earlier build that had another display driver (750 LUTs, margin
0.82 ns). The published build uses 751 LUTs and has a margin of 1.01 ns. All other blocks are
identical.

The photos were reduced in size and their metadata was removed. The numbers were not changed.

## Logic analyzer records

16 384 samples at 100 MHz for each record, 1024 of them before the trigger. The columns are the
12-bit output `pulse_out` and the signals `trig`, `event`, `man_trig` and `trig_lost`.
`checks/compare_ila.py` compares them with the model.
