set mode "man_trig"
if {[llength $argv] > 0} { set mode [lindex $argv 0] }

set here [file normalize [file dirname [info script]]]
set bit  "$here/out/ila/twin_top_display_ila.bit"
set ltx  "$here/out/ila/twin_top_display_ila.ltx"
set out  "$here/out/ila/capture_${mode}.csv"

foreach f [list $bit $ltx] {
  if {![file exists $f]} { error "$f not found: run build_ila.tcl first" }
}

open_hw_manager
connect_hw_server -allow_non_jtag
open_hw_target
set dev [lindex [get_hw_devices xc7a100t*] 0]
current_hw_device $dev
set_property PROGRAM.FILE     $bit $dev
set_property PROBES.FILE      $ltx $dev
set_property FULL_PROBES.FILE $ltx $dev
program_hw_devices $dev
refresh_hw_device $dev

set ila [lindex [get_hw_ilas -of_objects $dev] 0]
set_property CONTROL.DATA_DEPTH       16384      $ila
set_property CONTROL.TRIGGER_POSITION 1024       $ila
set_property CONTROL.TRIGGER_MODE     BASIC_ONLY $ila
set_property CONTROL.TRIGGER_CONDITION AND       $ila
foreach p [get_hw_probes -of_objects $ila] {
  set_property DISPLAY_RADIX UNSIGNED $p
}
set_property TRIGGER_COMPARE_VALUE eq1'bR [get_hw_probes $mode -of_objects $ila]

run_hw_ila $ila
if {$mode eq "man_trig"} {
  puts "ILA armed: press BTNC on the board."
} else {
  puts "ILA armed: waiting for the next trigger."
}
wait_on_hw_ila $ila
set data [upload_hw_ila_data $ila]
write_hw_ila_data -force -csv_file $out $data
puts "Capture written to $out"
close_hw_target
