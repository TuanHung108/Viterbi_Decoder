VSIM ?= vsim

.PHONY: all test coverage

all: test

test:
	$(VSIM) -c -do questa_sim/run_questa.do

coverage:
	$(VSIM) -coverage -c -do questa_sim/run_cov.do
