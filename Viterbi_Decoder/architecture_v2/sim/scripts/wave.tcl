# Ghi tín hiệu testbench và các cấp bên dưới vào cơ sở dữ liệu SHM.
database -open waves -into $::env(VITERBI_WAVE_DB) -default
probe -create $::env(VITERBI_TB_TOP) -depth all -all -database waves
run
exit
