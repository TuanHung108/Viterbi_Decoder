source [file join [file dirname [file normalize [info script]]] config.tcl]

set ODIR [mkd $PROJ/$TOP]
set RDIR [mkd $ODIR/reports]
setMultiCpuUsage -localCpu 4

set blockLefs {}
set EXTRA_SS {}; set EXTRA_TT {}; set EXTRA_FF {}
foreach b $BLOCKS {
    set p $PROJ/$b
    lappend blockLefs $p/$b.lef
    lappend EXTRA_SS  $p/${b}_ss.lib
    lappend EXTRA_TT  $p/${b}_tt.lib
    lappend EXTRA_FF  $p/${b}_ff.lib
}

set MMMC_SDC        $SDC_DIR/constraints.sdc
set init_lef_file   [concat [list $TLEF $CELLLEF $PHYLEF] $blockLefs]
set init_verilog    $ODIR/$TOP.v
set init_top_cell   $TOP
set init_pwr_net    VDD
set init_gnd_net    VSS
set init_mmmc_file  $SCRIPT_DIR/mmmc.tcl
init_design

globalNetConnect VDD -type pgpin -pin VDD -all -override
globalNetConnect VSS -type pgpin -pin VSS -all -override
globalNetConnect VDD -type tiehi -all -override
globalNetConnect VSS -type tielo -all -override

proc snap {v g} { return [expr {ceil($v / $g) * $g}] }

foreach b $BLOCKS {
    set lc [dbGet -p head.libCells.name $b]
    set W($b) [dbGet $lc.size_x]
    set H($b) [dbGet $lc.size_y]
}

set row1W [expr {$W(frame_survivor_bank) + $TOP_CHAN_ROW1 + $W(traceback_unit)}]
set row1H [expr {max($H(frame_survivor_bank), $H(traceback_unit))}]

set row2W [expr {$W(viterbi_controller) + $TOP_CHAN_X + $W(add_compare_select_unit) + $TOP_CHAN_X + $W(path_metric_bank)}]
set row2H [expr {max($H(viterbi_controller), max($H(add_compare_select_unit), $H(path_metric_bank)))}]

set coreW [snap [expr {max($row1W, $row2W) + 2.0 * $TOP_PAD_X}] 0.46]
set coreH [expr {18 * $ROW_H}]

puts "INFO: viterbi 5-macro top core = $coreW x $coreH um (row1=${row1W}x${row1H}, row2=${row2W}x${row2H})"
floorPlan -site $SITE -s $coreW $coreH $TOP_MARGIN_X $TOP_MARGIN_Y $TOP_MARGIN_X $TOP_MARGIN_Y

set yRow2 $TOP_MARGIN_Y
set xPm   [snap [expr {$TOP_MARGIN_X + $TOP_PAD_X}] 0.46]
set remRow2 [expr {$coreW - 2.0 * $TOP_PAD_X - $W(path_metric_bank) - $W(add_compare_select_unit) - $W(viterbi_controller)}]
set gapRow2 [expr {floor(($remRow2 / 2.0 + 1e-6) / 0.46) * 0.46}]
set xAcs    [expr {round(($xPm + $W(path_metric_bank) + $gapRow2) / 0.46) * 0.46}]
set xCtrl [expr {round(($TOP_MARGIN_X + $coreW - $TOP_PAD_X - $W(viterbi_controller)) / 0.46) * 0.46}]

placeInstance u_metric_bank $xPm   $yRow2 MY -fixed
placeInstance u_acs         $xAcs  $yRow2 MY -fixed
placeInstance u_controller  $xCtrl $yRow2 R0 -fixed

set yRow1 [expr {$TOP_MARGIN_Y + $coreH - $row1H - 0.10}]
set xFsb  $xPm
set xTbu  [expr {round(($TOP_MARGIN_X + $coreW - $TOP_PAD_X - $W(traceback_unit)) / 0.46) * 0.46}]

placeInstance u_frame_survivor_bank $xFsb $yRow1 MY -fixed
placeInstance u_traceback           $xTbu $yRow1 MY -fixed

addHaloToBlock 0.92 0.0 0.92 0.0 -allBlock
cutRow
foreach row [dbGet top.fPlan.rows] {
    set rbox [lindex [dbGet $row.box] 0]
    set rw [expr {[lindex $rbox 2] - [lindex $rbox 0]}]
    if {$rw < 20.0} { cutRow -area $rbox }
}

set xDieHi [expr {2.0 * $TOP_MARGIN_X + $coreW}]
set yDieHi [expr {2.0 * $TOP_MARGIN_Y + $coreH}]

setPinAssignMode -pinEditInBatch true
for {set i 0} {$i < 16} {incr i} {
    set it [dbGet -p top.insts.instTerms.name u_frame_survivor_bank/i_frame_data\[$i\]]
    set py [lindex [dbGet $it.pt_y] 0]
    editPin -fixOverlap 1 -side Left -layer met3 -assign [list 0.0 $py] -pin [list input_data\[$i\]]
}
set yMidClk  [expr {$TOP_MARGIN_Y + 8 * $ROW_H + 1.00}]
set yMidRstn [expr {$TOP_MARGIN_Y + 8 * $ROW_H + 2.38}]
set yMidEn   [expr {$TOP_MARGIN_Y + 8 * $ROW_H + 3.76}]
editPin -fixOverlap 1 -side Left -layer met3 -assign [list 0.0 $yMidClk]  -pin {clk}
editPin -fixOverlap 1 -side Left -layer met3 -assign [list 0.0 $yMidRstn] -pin {rstn}
editPin -fixOverlap 1 -side Left -layer met3 -assign [list 0.0 $yMidEn]   -pin {viterbi_enable}

for {set i 0} {$i < 8} {incr i} {
    set it [dbGet -p top.insts.instTerms.name u_traceback/o_data_out\[$i\]]
    set py [lindex [dbGet $it.pt_y] 0]
    editPin -fixOverlap 1 -side Right -layer met3 -assign [list $xDieHi $py] -pin [list output_data\[$i\]]
}
set itDone [dbGet -p top.insts.instTerms.name u_controller/o_output_done]
set pyDone [lindex [dbGet $itDone.pt_y] 0]
editPin -fixOverlap 1 -side Right -layer met3 -assign [list $xDieHi $pyDone] -pin {output_done}
setPinAssignMode -pinEditInBatch false
legalizePin

addRing -nets {VDD VSS} -type core_rings -follow core \
        -layer {top met3 bottom met3 left met4 right met4} \
        -width {top 0.45 bottom 0.45 left 1.20 right 1.20} \
        -spacing {top 0.35 bottom 0.35 left 0.42 right 0.42} -offset {top 0.35 bottom 0.35 left 0.42 right 0.42}

setAddStripeMode -stacked_via_top_layer met5 -stacked_via_bottom_layer met4 \
                 -skip_via_on_pin {standardcell} \
                 -extend_to_closest_target ring \
                 -allow_jog none
set xVddL [expr {$TOP_MARGIN_X - 0.42 - 1.20}]
set xVddR [expr {$TOP_MARGIN_X + $coreW + 0.42 + 1.20}]
set xVssL [expr {$xVddL - 0.42 - 1.20}]
set xVssR [expr {$xVddR + 0.42 + 1.20}]
# 2 symmetric VDD/VSS met5 pairs over Row 2 (none over middle channel; flush with VDD/VSS rings)
addStripe -nets {VDD} -layer met5 -direction horizontal \
          -width 1.6 -number_of_sets 2 -set_to_set_distance 14.0 -start_from bottom -start_offset 6.5 \
          -area [list $xVddL $TOP_MARGIN_Y $xVddR 33.0]
addStripe -nets {VSS} -layer met5 -direction horizontal \
          -width 1.6 -number_of_sets 2 -set_to_set_distance 14.0 -start_from bottom -start_offset 9.7 \
          -area [list $xVssL $TOP_MARGIN_Y $xVssR 33.0]

# 2 symmetric VDD/VSS met5 pairs over Row 1 (none over middle channel; flush with VDD/VSS rings)
addStripe -nets {VDD} -layer met5 -direction horizontal \
          -width 1.6 -number_of_sets 2 -set_to_set_distance 15.0 -start_from bottom -start_offset 7.0 \
          -area [list $xVddL 41.0 $xVddR [expr {$TOP_MARGIN_Y + $coreH}]]
addStripe -nets {VSS} -layer met5 -direction horizontal \
          -width 1.6 -number_of_sets 2 -set_to_set_distance 15.0 -start_from bottom -start_offset 10.2 \
          -area [list $xVssL 41.0 $xVssR [expr {$TOP_MARGIN_Y + $coreH}]]

sroute -connect {corePin} -nets {VDD VSS} \
       -corePinTarget {ring stripe} -layerChangeRange {met1 met4} -allowLayerChange 1 -allowJogging 0

# Strictly block signal routing inside/outside ALL 4 outer VDD/VSS ring margins
set xCoreLo $TOP_MARGIN_X
set xCoreHi [expr {$TOP_MARGIN_X + $coreW}]
set yCoreLo $TOP_MARGIN_Y
set yCoreHi [expr {$TOP_MARGIN_Y + $coreH}]

createRouteBlk -exceptpgnet -name BLK_TOP_RING   -layer {met1 met2 met3 met4} -box [list 0.0 $yCoreHi $xDieHi $yDieHi]
createRouteBlk -exceptpgnet -name BLK_BOT_RING   -layer {met1 met2 met3 met4} -box [list 0.0 0.0 $xDieHi $yCoreLo]
createRouteBlk -exceptpgnet -name BLK_LEFT_RING  -layer {met1 met2 met4}      -box [list 0.0 0.0 $xCoreLo $yDieHi]
createRouteBlk -exceptpgnet -name BLK_RIGHT_RING -layer {met1 met2 met4}      -box [list $xCoreHi 0.0 $xDieHi $yDieHi]

setOptMode -fixFanoutLoad true -addInstancePrefix TOP_
place_opt_design -out_dir $RDIR/place_opt

set_ccopt_property buffer_cells   $CTS_BUF
set_ccopt_property inverter_cells $CTS_INV
create_ccopt_clock_tree_spec -file $ODIR/ccopt.spec
source $ODIR/ccopt.spec
ccopt_design -outDir $RDIR/cts
optDesign -postCTS -hold -outDir $RDIR/postcts_hold

setNanoRouteMode -routeWithTimingDriven true -routeWithSiDriven true \
                 -drouteFixAntenna true -routeInsertAntennaDiode false -routeAntennaCellName ANTENNA
routeDesign
setAnalysisMode -analysisType onChipVariation -cppr both
optDesign -postRoute -outDir $RDIR/postroute
optDesign -postRoute -hold -outDir $RDIR/postroute_hold

addFiller -cell $FILLERS -prefix TOP_FILL
ecoRoute
verify_drc -report $RDIR/report_drc.rpt -limit 1000
set drcCnt [llength [dbGet top.markers -e]]
if {$drcCnt > 0} {
    setNanoRouteMode -drouteEndIteration 40 -drouteSearchAndRepair true
    ecoRoute -fix_drc
    verify_drc -report $RDIR/report_drc.rpt -limit 1000
}
deleteRouteBlk -all
clearDrc
verify_drc -report $RDIR/report_drc.rpt -limit 1000
verifyConnectivity -type all -report $RDIR/report_connectivity.rpt
verifyProcessAntenna     -report $RDIR/report_antenna.rpt

timeDesign -postRoute       -outDir $RDIR/time_setup -prefix setup
timeDesign -postRoute -hold -outDir $RDIR/time_hold  -prefix hold

report_power -outfile $RDIR/report_power.rpt
report_area  > $RDIR/report_area.rpt
catch { reportGateCount -outfile $RDIR/report_gates.rpt }
report_timing -max_paths 10 > $RDIR/report_timing.rpt
summaryReport -noHtml -outfile $RDIR/summary.rpt

puts "FINAL_MARKER_COUNT = [llength [dbGet top.markers -e]]"
saveDesign $ODIR/$TOP.enc
saveNetlist $ODIR/${TOP}_pnr.v
defOut -floorplan -netlist -routing $ODIR/$TOP.def
streamOut $ODIR/$TOP.gds -units 1000 -mode ALL
puts "==== PNR $TOP DONE ===="
exit
