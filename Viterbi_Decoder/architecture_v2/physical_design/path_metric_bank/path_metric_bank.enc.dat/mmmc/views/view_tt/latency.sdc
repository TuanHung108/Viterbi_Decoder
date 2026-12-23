set_clock_latency -source -early -min -rise  -0.03312 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -min -fall  -0.0318199 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -rise  -0.03477 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -fall  -0.03267 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -rise  -0.03312 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -fall  -0.0318199 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -rise  -0.03477 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -fall  -0.03267 [get_ports {clk}] -clock clk 
