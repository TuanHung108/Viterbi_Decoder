set_clock_latency -source -early -min -rise  -0.162825 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -min -fall  -0.17405 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -rise  -0.165375 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -fall  -0.1765 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -rise  -0.162825 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -fall  -0.17405 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -rise  -0.165375 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -fall  -0.1765 [get_ports {clk}] -clock clk 
