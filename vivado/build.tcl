set TOP twin_top
if {[llength $argv] > 0} { set TOP [lindex $argv 0] }
if {$TOP ni {twin_top twin_top_display}} { error "use twin_top or twin_top_display" }

set here [file normalize [file dirname [info script]]]
set root [file normalize "$here/.."]
set out  "$here/out/$TOP"
file mkdir $out

create_project -in_memory -part xc7a100tcsg324-1
set_property target_language VHDL [current_project]
set_param general.maxThreads 4

read_vhdl -vhdl2008 [glob "$root/rtl/*.vhd"]
read_xdc "$root/constraints/$TOP.xdc"

synth_design -top $TOP -part xc7a100tcsg324-1
opt_design
place_design
phys_opt_design
route_design

report_utilization    -file "$out/utilization.txt"
report_utilization    -hierarchical -file "$out/utilization_blocks.txt"
report_timing_summary -max_paths 1 -file "$out/timing.txt"
report_drc            -file "$out/drc.txt"
write_bitstream -force "$out/$TOP.bit"
puts "Results in $out"
