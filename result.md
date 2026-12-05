# ZedBoard implementation and simulation results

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


Source evidence: [Vivado implementation reports](results/fpga) and [functional verification logs](results/verification).
