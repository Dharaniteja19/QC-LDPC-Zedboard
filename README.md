# Optimized Min/Submin check-node unit for QC-LDPC decoding

We designed a pipelined check-node unit and integrated 14 cores into a 648-bit, rate-1/2 QC-LDPC decoder for the ZedBoard. Each unit finds the smallest and second-smallest incoming message magnitudes so it can exclude each destination edge when computing the outgoing message. The design uses a lifting factor of 27 and 8-bit messages.


Start with the [implementation and verification results](result.md) for timing, FPGA resource use, and simulation waveforms.

## Project layout

| Path | Contents |
|---|---|
| [rtl](rtl) | Ten Verilog modules for the check node, pipelined decoder, board wrapper, and demo interface |
| [vivado](vivado) | Tcl scripts for board project creation, processing-system configuration, and implementation |
| [results/fpga](results/fpga) | Six routed implementation reports |
| [results/verification](results/verification) | Check-node, lane, pipeline, and board-interface simulation logs |
| [results/images](results/images) | Block-level and final simulation screenshots |

## Decoder architecture

The FPGA build targets the Zynq-7020 using [zed_soc_top](rtl/zed_soc_top.v). The [board demo](rtl/zed_demo_top.v) supplies test frames and checks decoder outputs. The [pipelined decoder](rtl/ldpc_pipe_core.v) processes check-node messages using the [pipelined CNU](rtl/pipe_cnu.v). The decoder clock is derived from the 100 MHz board oscillator.

## Vivado flow

The [board build script](vivado/build_board.tcl) is the starting point for the original Vivado project. A full rebuild also requires the original board constraints. The reported measurements come from the completed implementation. The board-interface test results come from simulation.

## Related team project

The [team repository](https://github.com/Narendiran2005vb/QC-LDPC-Decoder) documents the SystemVerilog variants and their separate Vivado runs.
