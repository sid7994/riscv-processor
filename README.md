# 32-bit Single-Cycle RISC-V Processor in Verilog

Miniproject (ECD334): a single-cycle 32-bit RISC-V CPU written in Verilog — PC, instruction memory, register file, control unit, ALU control, ALU, immediate generator, data memory, and branch logic. Every instruction completes in one clock cycle.

![Block diagram](images/block-diagram.png)

## Team

Team of five, Model Engineering College, Thrikkakara:

- Sreenandan B
- **Siddharth P.S**
- Hrishikesh C R
- Richard S Joseph
- Vishak J

Tools: Verilog, Xilinx Vivado 2022.2, Spartan-7 (xc7s50csga324-1).

## Design

- 32 × 32-bit register file, x0 hardwired to 0
- ALU: ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU + zero flag
- Implemented instructions: R-type add/sub/and/or/xor/sll/srl/sra/slt/sltu; I-type addi/andi/ori/xori/slti/sltiu and slli/srli/srai; lb/lh/lw/lbu/lhu; sb/sh/sw; beq/bne/blt/bge/bltu/bgeu; jal, jalr, lui, auipc
- Sign-extending immediate generator, separate instruction and data memories
- One module per file in `rtl/` (14 files): `topmodule.v` is the top

## Verified results

- Self-checking testbench (`tb/tb_fixed.v`): **all checks PASS** (17 + 13 after a reset pulse) — e.g. x13=105, x1=116, x11=180 (JALR return address), dmem[20]=30
- Full-instruction testbench (`tb/tb_full.v`, added 22 Dec 2026): **79/79 checks PASS**, covering every implemented instruction listed above, including andi/ori/xori/slti/addi with negative and >31 immediates, all six branches taken and not taken, and backward-branch/JAL loops
- Vivado synthesis (Spartan-7): **953 Slice LUTs (2.92%)**, 32 registers, 0 BRAM, 0 DSP — measured on an earlier RTL revision; not re-run after the 22 Dec 2026 decode fix below, so treat the exact count as approximate for the current RTL

![Simulation waveform](images/waveform-full-timeline-0-1016ns.png)

## Status — honest scope

**Completed miniproject. Verified by simulation and synthesis; not board-validated.** Single-cycle design — no pipeline, no cache, no CSR/trap handling, no multiply/divide, no fence/ecall.

The RTL includes post-review bug-fix passes: an earlier one (program loading, reset behaviour, branch/JALR control), and on 22 Dec 2026 a decode fix found by external review — I-type ALU instructions were decoded like R-type, so bits [31:25] (really imm[11:5]) were matched as funct7: andi/ori/xori/slti with a negative or >31 immediate silently performed ADD, and addi with immediate 1024 subtracted. I-type now has its own ALUOp path in `controlunit.v`/`alucontrol.v`, decoded from funct3 only (funct7 is consulted only for R-type sub/sra and the srai/srli distinction). `tb/tb_full.v` was added with that fix and fails 13 checks against the pre-fix RTL.

Known limits of this design:

- **Byte addresses are used directly as word indexes** in both memories (no `>> 2`). Instruction memory has 256 words but the PC is the index, so programs live at byte addresses 0–255 (at most 64 instructions, at indices 0, 4, 8, …). Data memory has 64 words, so load/store addresses must be in 0–63; out-of-range accesses are undefined. A standard RISC-V binary will not run unmodified.
- Sub-word accesses always use the **low byte/halfword** of the addressed word — there are no byte lanes, and no misaligned-access traps.
- The demo program, register presets, and two data-memory values are loaded from `initial` blocks; reset only restarts the PC and does not clear registers or memory.

## Repository layout

- `rtl/` — 14 Verilog modules
- `tb/` — self-checking testbenches with PASS/FAIL checks (`tb_fixed.v` demo program, `tb_full.v` full instruction coverage)
- `docs/` — team presentation (PDF)
- `images/` — block diagram and simulation waveform

Verified in **Vivado 2022.2 xsim** on 22 Dec 2026: `tb_full` 79/79 PASS.

## Run the simulation (Icarus Verilog)

```bash
iverilog -o tb_cpu.vvp rtl/*.v tb/tb_fixed.v
vvp tb_cpu.vvp
# expected: ALL CHECKS PASSED

iverilog -o tb_full.vvp rtl/*.v tb/tb_full.v
vvp tb_full.vvp
# expected: 79 checks, 79 passed, 0 failed / ALL CHECKS PASSED
```
