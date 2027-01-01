create_debug_core u_ila_0 ila
set_property C_DATA_DEPTH          16384 [get_debug_cores u_ila_0]
set_property C_INPUT_PIPE_STAGES   0     [get_debug_cores u_ila_0]
set_property C_TRIGIN_EN           false [get_debug_cores u_ila_0]
set_property C_TRIGOUT_EN          false [get_debug_cores u_ila_0]
set_property C_ADV_TRIGGER         false [get_debug_cores u_ila_0]
set_property ALL_PROBE_SAME_MU     true  [get_debug_cores u_ila_0]
set_property ALL_PROBE_SAME_MU_CNT 1     [get_debug_cores u_ila_0]
set_property C_EN_STRG_QUAL        false [get_debug_cores u_ila_0]

set_property port_width 1 [get_debug_ports u_ila_0/clk]
connect_debug_port u_ila_0/clk [get_nets [list CLK100MHZ_IBUF_BUFG]]

set_property port_width 12 [get_debug_ports u_ila_0/probe0]
connect_debug_port u_ila_0/probe0 [get_nets [list {u_pulse/pulse_out[0]} {u_pulse/pulse_out[1]} {u_pulse/pulse_out[2]} {u_pulse/pulse_out[3]} {u_pulse/pulse_out[4]} {u_pulse/pulse_out[5]} {u_pulse/pulse_out[6]} {u_pulse/pulse_out[7]} {u_pulse/pulse_out[8]} {u_pulse/pulse_out[9]} {u_pulse/pulse_out[10]} {u_pulse/pulse_out[11]}]]

create_debug_port u_ila_0 probe
set_property port_width 1 [get_debug_ports u_ila_0/probe1]
connect_debug_port u_ila_0/probe1 [get_nets [list trig]]

create_debug_port u_ila_0 probe
set_property port_width 1 [get_debug_ports u_ila_0/probe2]
connect_debug_port u_ila_0/probe2 [get_nets [list event]]

create_debug_port u_ila_0 probe
set_property port_width 1 [get_debug_ports u_ila_0/probe3]
connect_debug_port u_ila_0/probe3 [get_nets [list man_trig]]

create_debug_port u_ila_0 probe
set_property port_width 1 [get_debug_ports u_ila_0/probe4]
connect_debug_port u_ila_0/probe4 [get_nets [list trig_lost]]
