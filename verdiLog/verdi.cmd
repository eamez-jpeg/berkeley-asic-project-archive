simSetSimulator "-vcssv" -exec "build/sim-rundir/simv" -args
debImport "-dbdir" "build/sim-rundir/simv.daidir"
debLoadSimResult \
           /home/tmp/eecs151-aga/asic-project-sp26-random-access-memories/asm_output/lw.fsdb
wvCreateWindow
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcHBSelect "rocketTestHarness.dut" -win $_nTrace1
srcSetScope "rocketTestHarness.dut" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.dut" -win $_nTrace1
verdiSetActWin -dock widgetDock_<Inst._Tree>
srcDeselectAll -win $_nTrace1
srcSelect -signal "mem_req_data_ready" -line 59 -pos 1 -win $_nTrace1
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
s