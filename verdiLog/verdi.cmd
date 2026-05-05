simSetSimulator "-vcssv" -exec "build/sim-rundir/simv" -args
debImport "-dbdir" "build/sim-rundir/simv.daidir"
debLoadSimResult \
           /home/tmp/eecs151-aga/asic-project-sp26-random-access-memories/asm_output/addi.fsdb
wvCreateWindow
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcHBSelect "rocketTestHarness.mem" -win $_nTrace1
srcSetScope "rocketTestHarness.mem" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.mem" -win $_nTrace1
verdiSetActWin -dock widgetDock_<Inst._Tree>
srcHBSelect "rocketTestHarness.mem" -win $_nTrace1
srcSetScope "rocketTestHarness.mem" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.mem" -win $_nTrace1
srcHBSelect "rocketTestHarness.mem" -win $_nTrace1
srcHBSelect "rocketTestHarness.dut" -win $_nTrace1
srcSetScope "rocketTestHarness.dut" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.dut" -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "clk" -line 6 -pos 1 -win $_nTrace1
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
debExit
