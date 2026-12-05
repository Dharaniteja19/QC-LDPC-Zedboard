# Optimized Min/Submin check-node unit for QC-LDPC decoding

We designed a pipelined check-node unit and integrated 14 cores into a 648-bit, rate-1/2 QC-LDPC decoder for the ZedBoard. Each unit finds the smallest and second-smallest incoming message magnitudes so it can exclude each destination edge when computing the outgoing message. The design uses a lifting factor of 27 and 8-bit messages.

## FPGA implementation

Vivado targeted the XC7Z020-CLG484-1 with zed_soc_top as the top module. The 100 MHz board oscillator drives a generated decoder clock of 142.857 MHz. The original routed build generated a bitstream with the following results.

| Routed metric | Result |
|---|---:|
| Worst setup slack | +0.172 ns |
| Worst hold slack | +0.023 ns |
| Slice LUTs | 37,126 (69.79%) |
| Slice registers | 27,103 (25.47%) |
| Block RAM tiles | 3 |
| DSPs | 0 |
| DRC violations | 0 |

The complete pipeline matched the reference model on 12 test frames. The board-interface simulation matched on all eight demo frames. Two difficult noisy frames reached the decoder iteration limit.

## Simulation images

![Block-level simulation](results/images/blk_2_sim_final_1.png)

![Final simulation output](results/images/final_sim_op_1.png)

## Repository contents

- [RTL](rtl) contains the Verilog modules.
- [Vivado scripts](vivado) contains the Tcl used in the original project. A board rebuild also requires the original XDC constraints.
- [FPGA reports](results/fpga) contains the routed timing, utilization, power, clock and design checks.
- [Verification logs](results/verification) contains the recorded simulation results.
