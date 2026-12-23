set_clock_latency -source -early -min -rise  -0.0680545 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -min -fall  -0.0595544 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -rise  -0.0705 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -fall  -0.0613999 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -rise  -0.0680545 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -fall  -0.0595544 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -rise  -0.0705 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -fall  -0.0613999 [get_ports {clk}] -clock clk 
