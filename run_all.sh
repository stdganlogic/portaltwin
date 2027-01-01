#!/bin/sh
cd "$(dirname "$0")" || exit 1; P=$(pwd)
export GHDL="${GHDL:-ghdl}"; PY="${PYTHON:-python3}"; export MPLBACKEND=Agg
TBS="tb_radiation_control tb_rate_formula tb_rate_versions tb_rate_update tb_one_pulser tb_addr_generator tb_dead_time tb_event_sources tb_bin2bcd tb_rate_meter tb_twin_top tb_twin_top_display tb_repeat"
mkdir -p build/events build/pulse; rm -f build/failed build/*.log build/work-obj08.cf; cd build || exit 1
"$GHDL" -i --std=08 "$P"/rtl/*.vhd "$P"/rtl_first_version/*.vhd "$P"/tb/*.vhd || exit 1
for t in $TBS; do "$GHDL" -m --std=08 $t > $t.log 2>&1 || { cat $t.log; exit 1; }; done
job() { n=$1; shift; "$@" > "$n.log" 2>&1 || echo "$n" >> failed; }
for t in $TBS; do job $t "$GHDL" -r --std=08 $t & done
for n in 1 2; do job tb_twin_top_display_$n "$GHDL" -r --std=08 tb_twin_top_display -gPRESSES=$n & done
job tb_rate_formula_100MHz "$GHDL" -r --std=08 tb_rate_formula -gFCLK=100000000 &
job check_event_source env BUILD="$P/build/events" "$PY" "$P/checks/check_event_source.py" &
job check_iir_and_pulse_generator env BUILD="$P/build/pulse" "$PY" "$P/checks/check_pulse_generator.py" &
for f in ila_man_trig ila_trig; do
  cp "$P/data/$f.csv" .; job compare_$f "$PY" "$P/checks/compare_ila.py" $f.csv &
done
job dead_time "$PY" "$P/checks/dead_time.py" &
wait
job check_board_counts env BUILD="$P/build" "$PY" "$P/checks/check_board_counts.py"
job check_event_statistics env BUILD="$P/build" "$PY" "$P/checks/check_event_statistics.py"
grep -h "ALL TESTS\|errors\|mismatches\|identical\|differ\|RTL = model\|complete gates\|of the rate" *.log | sed 's/.*report note): //'
if [ -f failed ]; then echo "FAILED:"; cat failed; for n in $(cat failed); do tail -5 "$n.log"; done; exit 1; fi
echo "all parts finished without a failure"
