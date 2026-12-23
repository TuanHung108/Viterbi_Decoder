set SCRIPT_DIR [file dirname [file normalize [info script]]]
set PROJECT_DIR [file dirname [file dirname $SCRIPT_DIR]]
set PROJ [file normalize $::env(PD_MACRO_PROJ)]
set PDK $PROJECT_DIR
if {[info exists ::env(VITERBI_PDK)] && $::env(VITERBI_PDK) ne ""} {
    set PDK [file normalize $::env(VITERBI_PDK)]
}
set LIB_SS  $PDK/lib/sky130_ss_1.62_125_nldm.lib
set LIB_TT  $PDK/lib/sky130_tt_1.8_25_nldm.lib
set LIB_FF  $PDK/lib/sky130_ff_1.98_0_nldm.lib
set TLEF    $PDK/lef/sky130_scl_9T.tlef
set CELLLEF $PDK/lef/sky130_scl_9T.lef
set PHYLEF  $PDK/lef/sky130_scl_9T_phyCells.lef
set QRC     $PDK/qrc/qrcTechFile_RCgen

set BLOCKS {viterbi_controller frame_survivor_bank path_metric_bank add_compare_select_unit traceback_unit}
set TOP    viterbi_top

set SDC_DIR $PROJECT_DIR/constraints

set SITE          CoreSite
set ROW_H         4.14
set UTIL_BLOCK    0.94
set RING_W        0.35
set RING_S        0.30
set CORE_MARGIN_X 1.38
set CORE_MARGIN_Y 1.38

set TOP_CHAN_X    1.84
set TOP_CHAN_ROW1 0.92
set TOP_PAD_X     0.00
set TOP_MARGIN_X  3.68
set TOP_MARGIN_Y  1.84

set FILLERS {FILL_DECAP16 FILL_DECAP8 FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1}
set CTS_BUF {CLKBUFX2 CLKBUFX4 CLKBUFX8}
set CTS_INV {CLKINVX1 CLKINVX2 CLKINVX4 CLKINVX8}
set DONT_USE {FILL* ANTENNA TIEHI TIELO DLY* SDFF*}

proc mkd {p} { file mkdir $p; return $p }
