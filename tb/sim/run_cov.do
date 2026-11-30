# Chạy trong tb/sim/: vsim -coverage -c -do run_cov.do
vlib work
file mkdir coverage
vlog -sv -cover sbcef -f filelist.f
vlog -sv ../extractor_unit/tb_extractor_unit.sv ../branch_metric_unit/tb_branch_metric_unit.sv ../add_compare_select_unit/tb_add_compare_select_unit.sv ../survivor_memory_unit/tb_survivor_memory_unit.sv ../traceback_unit/tb_traceback_unit.sv ../viterbi_top/tb_viterbi_top_files.sv ../viterbi_top/tb_viterbi_top_f3e2.sv ../viterbi_top/tb_viterbi_top_directed.sv ../viterbi_top/tb_viterbi_top_exhaustive.sv

vsim -coverage -c -voptargs=+acc work.tb_extractor_unit
onfinish stop
run -all
coverage save coverage/tb_extractor_unit.ucdb

vsim -coverage -c -voptargs=+acc work.tb_branch_metric_unit
onfinish stop
run -all
coverage save coverage/tb_branch_metric_unit.ucdb

vsim -coverage -c -voptargs=+acc work.tb_add_compare_select_unit
onfinish stop
run -all
coverage save coverage/tb_add_compare_select_unit.ucdb

vsim -coverage -c -voptargs=+acc work.tb_survivor_memory_unit
onfinish stop
run -all
coverage save coverage/tb_survivor_memory_unit.ucdb

vsim -coverage -c -voptargs=+acc work.tb_traceback_unit
onfinish stop
run -all
coverage save coverage/tb_traceback_unit.ucdb

vsim -coverage -c -voptargs=+acc work.tb_viterbi_top_files +INPUT=../input.txt +OUTPUT=../output.txt
onfinish stop
run -all
coverage save coverage/tb_viterbi_top_files.ucdb

vsim -coverage -c -voptargs=+acc work.tb_viterbi_top_f3e2
onfinish stop
run -all
coverage save coverage/tb_viterbi_top_f3e2.ucdb

vsim -coverage -c -voptargs=+acc work.tb_viterbi_top_directed
onfinish stop
run -all
coverage save coverage/tb_viterbi_top_directed.ucdb

vsim -coverage -c -voptargs=+acc work.tb_viterbi_top_exhaustive
onfinish stop
run -all
coverage save coverage/tb_viterbi_top_exhaustive.ucdb

vcover merge -out coverage/merged.ucdb coverage/tb_extractor_unit.ucdb coverage/tb_branch_metric_unit.ucdb coverage/tb_add_compare_select_unit.ucdb coverage/tb_survivor_memory_unit.ucdb coverage/tb_traceback_unit.ucdb coverage/tb_viterbi_top_files.ucdb coverage/tb_viterbi_top_f3e2.ucdb coverage/tb_viterbi_top_directed.ucdb coverage/tb_viterbi_top_exhaustive.ucdb
vcover report -details -output coverage/report.txt coverage/merged.ucdb
quit -f
