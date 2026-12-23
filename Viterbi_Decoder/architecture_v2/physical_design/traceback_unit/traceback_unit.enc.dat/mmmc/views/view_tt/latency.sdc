set_clock_latency -source -early -min -rise  -0.03005 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -min -fall  -0.0291501 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -rise  -0.0314 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -fall  -0.0299002 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -rise  -0.03005 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min -fall  -0.0291501 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -rise  -0.0314 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -fall  -0.0299002 [get_ports {clk}] -clock clk 
