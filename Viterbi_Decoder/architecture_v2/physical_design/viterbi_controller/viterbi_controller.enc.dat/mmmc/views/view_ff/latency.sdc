set_clock_latency -source -early -min -rise  -0.021475 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -min -fall  -0.021175 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -rise  -0.021475 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -fall  -0.021175 [get_ports {clk}] -clock clk 
