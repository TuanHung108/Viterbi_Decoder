set_units -time ns -capacitance pF
create_clock -name clk -period 5.0
set_max_transition 1.0 [current_design]
set_load 0.01 [all_outputs]
set_driving_cell -lib_cell BUFX2 -pin Y [all_inputs]
set_input_delay  1.50 -clock clk [all_inputs]
set_output_delay 1.50 -clock clk [all_outputs]
