# 32-bit Single-Cycle RISC-V Processor in Verilog

Miniproject (ECD334): a complete single-cycle 32-bit RISC-V CPU written in Verilog — PC, instruction memory, register file, control unit, ALU control, ALU, immediate generator, data memory, and branch logic. Every instruction completes in one clock cycle.

![Block diagram](images/block-diagram.png)

## Team

- Sreenandan B
- **Siddharth P.S**
- Hrishikesh C R
- Richard S Joseph
- Vishak J

Model Engineering College, Thrikkakara. Tools: Verilog, Xilinx Vivado 2022.2, Spartan-7 (xc7s50csga324-1).

## Design

- 32 × 32-bit register file, x0 hardwired to 0
- ALU: ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU + zero flag
- Instruction support across R/I/S/B/U/J formats, including branches, JAL and JALR
- Sign-extending immediate generator, separate instruction and data memories
- One module per file in `rtl/` (14 files): `topmodule.v` is the top

## Verified results

- Self-checking testbench (`tb/tb_fixed.v`): **all checks PASS**, including after a reset pulse — e.g. x13=105, x1=116, x11=180 (JALR return address), dmem[20]=30
- Vivado synthesis (Spartan-7): **953 Slice LUTs (2.92%)**, 32 registers, 0 BRAM, 0 DSP

![Simulation waveform](images/waveform-full-timeline-0-1016ns.png)

## Status — honest scope

**Completed miniproject. Verified by simulation and synthesis; not board-validated.** Single-cycle design — no pipeline, no cache. The RTL here includes a post-review bug-fix pass (program loading, reset behaviour, branch/JALR control) verified by the testbench above.

## Repository layout

- `rtl/` — 14 Verilog modules
- `tb/` — self-checking testbench with PASS/FAIL checks
- `docs/` — team presentation (PDF)
- `images/` — block diagram and simulation waveform

## Run the simulation (Icarus Verilog)

```bash
iverilog -o tb_cpu.vvp rtl/*.v tb/tb_fixed.v
vvp tb_cpu.vvp
# expected: ALL CHECKS PASSED
```
