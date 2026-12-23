source [file join [file dirname [file normalize [info script]]] config.tcl]

set BLOCK $::env(BLOCK)
set ODIR  [mkd $PROJ/$BLOCK]
set RDIR  [mkd $ODIR/reports]
setMultiCpuUsage -localCpu 4

set MMMC_SDC        $SDC_DIR/$BLOCK.sdc
set init_lef_file   [list $TLEF $CELLLEF $PHYLEF]
set init_verilog    $ODIR/$BLOCK.v
set init_top_cell   $BLOCK
set init_pwr_net    VDD
set init_gnd_net    VSS
set init_mmmc_file  $SCRIPT_DIR/mmmc.tcl
init_design

globalNetConnect VDD -type pgpin -pin VDD -all -override
globalNetConnect VSS -type pgpin -pin VSS -all -override
globalNetConnect VDD -type tiehi -all -override
globalNetConnect VSS -type tielo -all -override

catch { setNanoRouteMode -routeTopRoutingLayer 3 -routeBottomRoutingLayer 1 }
setPlaceMode -place_global_place_io_pins false

proc snap {v g} { return [expr {ceil($v / $g) * $g}] }

set cellArea 0.0
foreach a [dbGet top.insts.area] { if {$a ne "0x0"} { set cellArea [expr {$cellArea + $a}] } }

array set TARGET_ROWS {
    frame_survivor_bank       8
    traceback_unit            8
    viterbi_controller        7
    add_compare_select_unit   7
    path_metric_bank          7
}
set nRows $TARGET_ROWS($BLOCK)
set coreH [expr {$nRows * $ROW_H}]
array set MIN_W {
    frame_survivor_bank       52.44
    traceback_unit            15.64
    viterbi_controller        11.50
    add_compare_select_unit   11.50
    path_metric_bank          11.50
}
set minW  $MIN_W($BLOCK)
set coreW [snap [expr {max($cellArea / $UTIL_BLOCK / $coreH, $minW)}] 0.46]

puts "INFO: $BLOCK  cellArea=$cellArea  core=${coreW}x${coreH} (rows=$nRows)"
floorPlan -site $SITE -s $coreW $coreH $CORE_MARGIN_X $CORE_MARGIN_Y $CORE_MARGIN_X $CORE_MARGIN_Y

setPinAssignMode -pinEditInBatch true
switch $BLOCK {
    frame_survivor_bank {
        set pRight [get_object_name [get_ports {i_frame_data[*]}]]
        set pLeft  {o_rd_data[0] o_rd_data[1] o_rd_data[2] o_rd_data[3]}
        set pBot   [get_object_name [get_ports {clk i_accept i_count[*] i_load_pair i_wr_enable i_phase[*] i_dec o_pair[*]}]]
        editPin -fixOverlap 1 -unit MICRON -side Right  -layer met3 -spreadType center -spacing 1.84 -pin $pRight
        editPin -fixOverlap 1 -unit MICRON -side Left   -layer met3 -spreadType center -spreadDirection clockwise -spacing 2.07 -pin $pLeft
        editPin -fixOverlap 1 -unit MICRON -side Bottom -layer met2 -spreadType center -spacing 1.84 -pin $pBot
    }
    traceback_unit {
        set pLeft  [get_object_name [get_ports {o_data_out[*]}]]
        set pRight {i_rd_data[3] i_rd_data[2] i_rd_data[1] i_rd_data[0]}
        set pBot   [get_object_name [get_ports {clk rstn i_count[*] i_init_trace i_trace_en}]]
        editPin -fixOverlap 1 -unit MICRON -side Left   -layer met3 -spreadType center -spacing 2.07 -pin $pLeft
        editPin -fixOverlap 1 -unit MICRON -side Right  -layer met3 -spreadType center -spreadDirection clockwise -spacing 2.07 -pin $pRight
        editPin -fixOverlap 1 -unit MICRON -side Bottom -layer met2 -spreadType center -spacing 1.84 -pin $pBot
    }
    viterbi_controller {
        set pRight [get_object_name [get_ports {o_output_done}]]
        set pTop   [get_object_name [get_ports {clk rstn i_start_enable o_count[*] o_phase[*] o_accept o_load_pair o_update_pm o_wr_enable o_init_trace o_trace_en}]]
        editPin -fixOverlap 1 -unit MICRON -side Right -layer met3 -spreadType center -spacing 2.07 -pin $pRight
        editPin -fixOverlap 1 -unit MICRON -side Top   -layer met2 -spreadType center -spacing 1.84 -pin $pTop
    }
    add_compare_select_unit {
        set pTop   [get_object_name [get_ports {i_count[*] i_phase[*] i_pair[*] o_dec}]]
        set pRight [get_object_name [get_ports {i_pm_a[*] i_pm_b[*] o_pm_min[*]}]]
        editPin -fixOverlap 1 -unit MICRON -side Top   -layer met2 -spreadType center -spacing 1.38 -pin $pTop
        editPin -fixOverlap 1 -unit MICRON -side Right -layer met3 -spreadType center -spacing 2.07 -pin $pRight
    }
    path_metric_bank {
        set pLeft [get_object_name [get_ports {o_pm_a[*] o_pm_b[*] i_pm_min[*]}]]
        set pTop  [get_object_name [get_ports {clk i_update_pm i_phase[*]}]]
        editPin -fixOverlap 1 -unit MICRON -side Left -layer met3 -spreadType center -spacing 2.07 -pin $pLeft
        editPin -fixOverlap 1 -unit MICRON -side Top  -layer met2 -spreadType center -spacing 1.84 -pin $pTop
    }
}
setPinAssignMode -pinEditInBatch false
legalizePin

# Outer VDD/VSS ring (met3 top/bottom, met4 left/right) + centered vertical met4 1.20 um stripes
addRing -nets {VDD VSS} -type core_rings -follow core \
        -layer {top met3 bottom met3 left met4 right met4} \
        -width $RING_W -spacing $RING_S -offset 0.18

if {$coreW > 45} {
    set step [expr {$coreW / 4.0}]
    addStripe -nets {VDD VSS} -layer met4 -direction vertical -width 1.20 -spacing 0.50 \
              -number_of_sets 3 -set_to_set_distance $step \
              -start_from left -start_offset [expr {$step - 1.45}]
} else {
    addStripe -nets {VDD VSS} -layer met4 -direction vertical -width 1.20 -spacing 0.50 \
              -number_of_sets 1 -start_from left -start_offset [expr {$coreW / 2.0 - 1.45}]
}
sroute -connect {corePin} -nets {VDD VSS} -corePinTarget {ring stripe} \
       -layerChangeRange {met1 met4} -allowLayerChange 1

setOptMode -fixFanoutLoad true -addInstancePrefix PRE_
catch { setPlaceMode -place_global_ignore_scan true }
catch { setPlaceMode -ignoreScan true }
place_opt_design -out_dir $RDIR/place_opt
catch { addTieHiLo -cell {TIEHI TIELO} -prefix TIE }

if {$BLOCK eq "frame_survivor_bank"} {
    set antLoc [list [expr {$CORE_MARGIN_X + $coreW - 2.30}] [expr {$CORE_MARGIN_Y + 8.28}]]
    if {[catch {addInst -cell ANTENNA -inst ANT_IN13 -loc $antLoc -ori R0 -status placed}]} {
        addInst -physical -cell ANTENNA -inst ANT_IN13 -loc $antLoc -ori R0 -status placed
    }
    attachTerm ANT_IN13 A {i_frame_data[13]}
    refinePlace
}

set hasClk [expr {[llength [get_ports clk -quiet]] > 0}]
if {$hasClk} {
    set_ccopt_property buffer_cells   $CTS_BUF
    set_ccopt_property inverter_cells $CTS_INV
    create_ccopt_clock_tree_spec -file $ODIR/ccopt.spec
    source $ODIR/ccopt.spec
    ccopt_design -outDir $RDIR/cts
    optDesign -postCTS -outDir $RDIR/postcts
    optDesign -postCTS -hold -outDir $RDIR/postcts_hold
}

setNanoRouteMode -routeWithTimingDriven true -routeWithSiDriven true \
                 -drouteFixAntenna true -routeInsertAntennaDiode true -routeAntennaCellName ANTENNA
routeDesign
setAnalysisMode -analysisType onChipVariation -cppr both
optDesign -postRoute -outDir $RDIR/postroute
if {$hasClk} { optDesign -postRoute -hold -outDir $RDIR/postroute_hold }

addFiller -cell $FILLERS -prefix FILL
ecoRoute
verify_drc -report $RDIR/report_drc.rpt -limit 1000
set drcCnt [llength [dbGet top.markers -e]]
if {$drcCnt > 0} {
    setNanoRouteMode -drouteEndIteration 20 -drouteSearchAndRepair true
    ecoRoute -fix_drc
    verify_drc -report $RDIR/report_drc.rpt -limit 1000
}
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

saveDesign $ODIR/$BLOCK.enc
saveNetlist $ODIR/${BLOCK}_pnr.v
defOut -floorplan -netlist -routing $ODIR/$BLOCK.def
write_lef_abstract -specifyTopLayer met4 -PGPinLayers {met3 met4} -stripePin $ODIR/$BLOCK.lef

foreach c {ss tt ff} {
    set_analysis_view -setup [list view_$c] -hold [list view_$c]
    if {[catch { do_extract_model -view view_$c -lib_name ${BLOCK}_$c $ODIR/${BLOCK}_$c.lib }]} {
        do_extract_model -view view_$c $ODIR/${BLOCK}_$c.lib
    }
}
set_analysis_view -setup [list view_tt] -hold [list view_ff view_tt]
streamOut $ODIR/$BLOCK.gds -units 1000 -mode ALL
puts "==== PNR $BLOCK DONE ===="
exit
