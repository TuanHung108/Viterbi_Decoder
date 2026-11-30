# Chạy trong tb/sim/:   vsim -c -do run_questa.do
vlib work
vlog -sv -f filelist.f
vlog -sv ../extractor_unit/tb_extractor_unit.sv ../branch_metric_unit/tb_branch_metric_unit.sv ../add_compare_select_unit/tb_add_compare_select_unit.sv ../survivor_memory_unit/tb_survivor_memory_unit.sv ../traceback_unit/tb_traceback_unit.sv ../viterbi_top/tb_viterbi_top_files.sv ../viterbi_top/tb_viterbi_top_f3e2.sv ../viterbi_top/tb_viterbi_top_directed.sv ../viterbi_top/tb_viterbi_top_exhaustive.sv

# Test riêng từng module con với frame F3E2.
vsim -c -voptargs=+acc work.tb_extractor_unit
onfinish stop
run -all
vsim -c -voptargs=+acc work.tb_branch_metric_unit
onfinish stop
run -all
vsim -c -voptargs=+acc work.tb_add_compare_select_unit
onfinish stop
run -all
vsim -c -voptargs=+acc work.tb_survivor_memory_unit
onfinish stop
run -all
vsim -c -voptargs=+acc work.tb_traceback_unit
onfinish stop
run -all

# So sánh dữ liệu trong input.txt/output.txt.
vsim -c -voptargs=+acc work.tb_viterbi_top_files +INPUT=../input.txt +OUTPUT=../output.txt
onfinish stop
run -all

# Kiểm tra top với riêng frame F3E2.
vsim -c -voptargs=+acc work.tb_viterbi_top_f3e2
onfinish stop
run -all

# Directed tests for reset, timing, message patterns and busy input.
vsim -c -voptargs=+acc work.tb_viterbi_top_directed
onfinish stop
run -all

# Vét cạn toàn bộ 65536 frame qua top.
vsim -c -voptargs=+acc work.tb_viterbi_top_exhaustive
onfinish stop
run -all
quit -f
