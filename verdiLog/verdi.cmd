verdiSetActWin -dock widgetDock_<Decl._Tree>
simSetSimulator "-vcssv" -exec "build/sim-rundir/simv" -args
debImport "-dbdir" "build/sim-rundir/simv.daidir"
debLoadSimResult \
           /home/tmp/eecs151-adj/asic-project-sp26-random-access-memories/asm_output/addi.fsdb
wvCreateWindow
verdiWindowResize -win $_Verdi_1 "0" "0" "842" "700"
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcDeselectAll -win $_nTrace1
verdiSetActWin -dock widgetDock_<Inst._Tree>
srcHBSelect "rocketTestHarness.dut" -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.cpu.alu_decoder" -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.cpu.alu" -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.cpu.register_file" -win $_nTrace1
srcHBSelect "rocketTestHarness" -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.cpu" -win $_nTrace1
srcSetScope "rocketTestHarness.dut.cpu" -delim "." -win $_nTrace1
srcHBSelect "rocketTestHarness.dut.cpu" -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_pc" -line 25 -pos 1 -win $_nTrace1
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_pc" -line 25 -pos 1 -win $_nTrace1
srcAction -pos 24 8 2 -win $_nTrace1 -name "fd_pc" -ctrlKey off
verdiSetActWin -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "mw_ld_out" -line 141 -pos 1 -win $_nTrace1
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_pc" -line 25 -pos 1 -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_pc" -line 25 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_inst" -line 26 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_imm" -line 27 -pos 1 -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_imm" -line 27 -pos 1 -win $_nTrace1
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_imm" -line 27 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_data1" -line 28 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "fd_data2" -line 29 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
srcDeselectAll -win $_nTrace1
srcSelect -signal "ex_pc" -line 32 -pos 1 -win $_nTrace1
srcAddSelectedToWave -clipboard -win $_nTrace1
wvDrop -win $_nWave2
wvScrollDown -win $_nWave2 1
verdiSetActWin -win $_nWave2
wvScrollDown -win $_nWave2 1
wvScrollDown -win $_nWave2 0
wvSetCursor -win $_nWave2 129142.433134 -snap {("G1" 3)}
wvSetCursor -win $_nWave2 137551.722252 -snap {("G1" 3)}
wvSetCursor -win $_nWave2 150165.655928 -snap {("G1" 3)}
wvSetCursor -win $_nWave2 173991.975094 -snap {("G1" 3)}
