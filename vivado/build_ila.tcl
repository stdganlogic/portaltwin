set here [file normalize [file dirname [info script]]]
set root [file normalize "$here/.."]
set out  "$here/out/ila"
file mkdir $out

create_project -in_memory -part xc7a100tcsg324-1
set_property target_language VHDL [current_project]
set_param general.maxThreads 4

read_vhdl -vhdl2008 [glob "$root/rtl/*.vhd"]
read_xdc "$root/constraints/twin_top_display.xdc"
read_xdc "$here/ila/ila_mark.xdc"
synth_design -top twin_top_display -part xc7a100tcsg324-1

read_xdc "$here/ila/ila_core.xdc"
opt_design
place_design
route_design

report_utilization    -file "$out/utilization.txt"
report_timing_summary -max_paths 1 -file "$out/timing.txt"
write_bitstream    -force "$out/twin_top_display_ila.bit"
write_debug_probes -force "$out/twin_top_display_ila.ltx"
puts "Results in $out"
