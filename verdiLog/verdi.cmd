simSetSimulator "-vcssv" -exec "build/sim-rundir/simv" -args
debImport "-dbdir" "build/sim-rundir/simv.daidir"
debLoadSimResult \
           /home/tmp/eecs151-aga/asic-project-sp26-random-access-memories/asm_output/sh.fsdb
wvCreateWindow
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcDeselectAll -win $_nTrace1
srcSelect -signal "clk" -line 15 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcHBSelect "rocketTestHarness.dut" -win $_nTrace1
srcSetScope "rocketTestHarness.dut" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.dut" -win $_nTrace1
verdiSetActWin -dock widgetDock_<Inst._Tree>
srcHBSelect "rocketTestHarness.dut.cpu" -win $_nTrace1
srcSetScope "rocketTestHarness.dut.cpu" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.cpu" -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "fe_pc" -line 25 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcDeselectAll -win $_nTrace1
srcSelect -signal "dx_pc" -line 29 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "mw_pc" -line 52 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "dx_inst" -line 30 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "mw_inst" -line 53 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcHBSelect "rocketTestHarness.dut.mem" -win $_nTrace1
verdiSetActWin -dock widgetDock_<Inst._Tree>
srcHBSelect "rocketTestHarness.dut.mem" -win $_nTrace1
srcSetScope "rocketTestHarness.dut.mem" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.mem" -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.mem.dcache" -win $_nTrace1
srcSetScope "rocketTestHarness.dut.mem.dcache" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.mem.dcache" -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "sram0_dout" -line 57 -pos 1 -win $_nTrace1
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "sram1_dout" -line 57 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "sram2_dout" -line 57 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "sram3_dout" -line 57 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
uniFindSearchString -widget MTB_SOURCE_TAB_1 -pattern "req_data_reg" -next
srcDeselectAll -win $_nTrace1
srcSelect -signal "req_data_reg" -line 65 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
uniFindSearchString -widget MTB_SOURCE_TAB_1 -pattern "mask" -next
srcDeselectAll -win $_nTrace1
srcSelect -signal "data_wmask" -line 108 -pos 1 -win $_nTrace1
wvSearchNext -win $_nWave2
wvSearchNext -win $_nWave2
verdiSetActWin -win $_nWave2
wvSearchNext -win $_nWave2
wvSearchNext -win $_nWave2
wvSearchNext -win $_nWave2
wvSearchNext -win $_nWave2
wvSearchNext -win $_nWave2
wvZoomAll -win $_nWave2
wvSetCursor -win $_nWave2 1352905.628998 -snap {("G1" 3)}
wvSetCursor -win $_nWave2 1085938.294243 -snap {("G1" 1)}
wvSetCursor -win $_nWave2 1040374.157783 -snap {("G1" 1)}
wvSetCursor -win $_nWave2 1028822.686567 -snap {("G1" 1)}
wvSetCursor -win $_nWave2 1033314.925373 -snap {("G1" 1)}
wvSetCursor -win $_nWave2 1035240.170576 -snap {("G1" 1)}
wvSetCursor -win $_nWave2 1048716.886994 -snap {("G1" 2)}
srcDeselectAll -win $_nTrace1
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
uniFindSearchString -widget MTB_SOURCE_TAB_1 -pattern "state" -next
srcDeselectAll -win $_nTrace1
srcSelect -signal "state" -line 161 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
uniFindSearchString -widget MTB_SOURCE_TAB_1 -pattern "mem_req_data_bits" -next
srcDeselectAll -win $_nTrace1
srcSelect -signal "mem_req_data_bits" -line 231 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
wvSelectSignal -win $_nWave2 {( "G1" 8 )} 
wvSelectSignal -win $_nWave2 {( "G1" 11 )} 
verdiSetActWin -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "mem_req_addr" -line 228 -pos 1 -win $_nTrace1
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "sram_addr" -line 142 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
wvSetCursor -win $_nWave2 868385.586354 -snap {("G2" 0)}
verdiSetActWin -win $_nWave2
tfgGenerate -incr -ref "rocketTestHarness.dut.mem.dcache.sram_addr\[7:0\]#970000#T" -startWithStmt -schFG
tfgNodeTraceActTrans -win $_tFlowView3 -folder "group_0#T" "rocketTestHarness.dut.mem.dcache.sram_addr\[7:0\]" -stopLevel 10
verdiSetActWin -win $_tFlowView_3
tfgCloseViewer -win $_tFlowView3
verdiSetActWin -win $_nWave2
wvSetCursor -win $_nWave2 658533.859275 -snap {("G1" 5)}
wvSetCursor -win $_nWave2 582165.799574 -snap {("G1" 6)}
wvSetCursor -win $_nWave2 528258.933902 -snap {("G1" 7)}
wvSetCursor -win $_nWave2 630938.678038 -snap {("G1" 9)}
wvSetCursor -win $_nWave2 609760.980810 -snap {("G1" 12)}
wvSetCursor -win $_nWave2 519916.204691 -snap {("G1" 13)}
