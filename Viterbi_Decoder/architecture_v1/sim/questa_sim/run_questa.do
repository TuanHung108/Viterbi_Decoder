onerror {quit -code 1 -f}
vlib work
file mkdir log
vlog -sv +incdir+../tb -f questa_sim/filelist.f

set tests_file [open "questa_sim/testcases.lst" r]
while {[gets $tests_file line] >= 0} {
  set line [string trim $line]
  if {$line eq ""} {
    continue
  }
  set fields [split $line "|"]
  set case_id [lindex $fields 0]
  set block [lindex $fields 1]
  set testcase [lindex $fields 2]
  file mkdir "log/$block"
  transcript file "log/$block/${testcase}.log"
  vsim -c -voptargs=+acc work.tb_top \
    "+CASE=$case_id" +INPUT=../data/input.txt +OUTPUT=../data/output.txt
  onfinish stop
  run -all
  set test_pass [examine -radix unsigned /tb_top/test_pass]
  if {$test_pass ne "1"} {
    quit -code 1 -f
  }
  quit -sim
}
close $tests_file
quit -f
