# ####################################################################

#  Created by Genus(TM) Synthesis Solution 23.17-s085_1 on Sun Dec 20 15:46:55 CST 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design viterbi_controller

create_clock -name "clk" -period 5.0 -waveform {0.0 2.5} [get_ports clk]
set_clock_transition 0.15 [get_clocks clk]
set_load -pin_load 0.01 [get_ports {o_count[2]}]
set_load -pin_load 0.01 [get_ports {o_count[1]}]
set_load -pin_load 0.01 [get_ports {o_count[0]}]
set_load -pin_load 0.01 [get_ports {o_phase[1]}]
set_load -pin_load 0.01 [get_ports {o_phase[0]}]
set_load -pin_load 0.01 [get_ports o_accept]
set_load -pin_load 0.01 [get_ports o_load_pair]
set_load -pin_load 0.01 [get_ports o_update_pm]
set_load -pin_load 0.01 [get_ports o_wr_enable]
set_load -pin_load 0.01 [get_ports o_init_trace]
set_load -pin_load 0.01 [get_ports o_trace_en]
set_load -pin_load 0.01 [get_ports o_output_done]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports rstn]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports i_start_enable]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {o_count[2]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {o_count[1]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {o_count[0]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {o_phase[1]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports {o_phase[0]}]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports o_accept]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports o_load_pair]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports o_update_pm]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports o_wr_enable]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports o_init_trace]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports o_trace_en]
set_output_delay -clock [get_clocks clk] -add_delay 1.5 [get_ports o_output_done]
set_max_transition 1.0 [current_design]
set_driving_cell -lib_cell CLKBUFX8 -library sky130_ss_1.62_125 -pin "Y" [get_ports clk]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports rstn]
set_driving_cell -lib_cell BUFX2 -library sky130_ss_1.62_125 -pin "Y" [get_ports i_start_enable]
set_wire_load_mode "enclosed"
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFRX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFRX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSRX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSRX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFX4]
set_clock_uncertainty -setup 0.15 [get_clocks clk]
set_clock_uncertainty -hold 0.05 [get_clocks clk]
