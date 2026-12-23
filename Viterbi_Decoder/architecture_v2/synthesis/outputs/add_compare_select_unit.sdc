# ####################################################################

#  Created by Genus(TM) Synthesis Solution 23.17-s085_1 on Sun Dec 20 15:46:17 CST 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design add_compare_select_unit

create_clock -name "clk" -period 5.0 -waveform {0.0 2.5} 
set_load -pin_load 0.01 [get_ports {o_pm_min[1]}]
set_load -pin_load 0.01 [get_ports {o_pm_min[0]}]
set_load -pin_load 0.01 [get_ports o_dec]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_count[2]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_count[1]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_count[0]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_phase[1]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_phase[0]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_pair[1]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_pair[0]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_pm_a[1]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_pm_a[0]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_pm_b[1]}]
set_input_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {i_pm_b[0]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {o_pm_min[1]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {o_pm_min[0]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports o_dec]
set_max_transition 1.0 [current_design]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_count[2]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_count[1]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_count[0]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_phase[1]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_phase[0]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_pair[1]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_pair[0]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_pm_a[1]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_pm_a[0]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_pm_b[1]}]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports {i_pm_b[0]}]
set_wire_load_mode "enclosed"
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFRX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFRX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSRX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSRX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFX4]
