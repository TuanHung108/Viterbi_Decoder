onerror {quit -code 1 -f}
vlib work
file mkdir log
file mkdir coverage/merged
vlog -sv -cover sbcef +incdir+../tb -f questa_sim/filelist.f

set tests_file [open "questa_sim/testcases.lst" r]
set ucdb_files {}
while {[gets $tests_file line] >= 0} {
  set line [string trim $line]
  if {$line eq ""} {
    continue
  }
  set fields [split $line "|"]
  set case_id [lindex $fields 0]
  set block [lindex $fields 1]
  set testcase [lindex $fields 2]
  set log_dir "log/$block"
  set coverage_dir "coverage/$block"
  file mkdir $log_dir
  file mkdir $coverage_dir

  transcript file "$log_dir/${testcase}_coverage.log"
  vsim -coverage -c -voptargs=+acc work.tb_top \
    "+CASE=$case_id" +INPUT=../data/input.txt +OUTPUT=../data/output.txt
  onfinish stop
  run -all
  set test_pass [examine -radix unsigned /tb_top/test_pass]
  if {$test_pass ne "1"} {
    quit -code 1 -f
  }

  set ucdb "$coverage_dir/${testcase}.ucdb"
  coverage save $ucdb
  vcover report -details -output "$coverage_dir/${testcase}.txt" $ucdb
  lappend ucdb_files $ucdb
  quit -sim
}
close $tests_file

set merge_command [list vcover merge -out coverage/merged/merged.ucdb]
foreach ucdb $ucdb_files {
  lappend merge_command $ucdb
}
eval $merge_command
vcover report -details -output coverage/merged/report.txt \
  coverage/merged/merged.ucdb
quit -f
