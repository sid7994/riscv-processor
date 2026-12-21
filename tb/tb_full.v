// tb_full: self-checking testbench covering every instruction this
// CPU implements: R-type add/sub/and/or/xor/sll/srl/sra/slt/sltu,
// I-type addi/andi/ori/xori/slti/sltiu (including negative and
// >31 immediates, where imm[11:5] != 0) and slli/srli/srai,
// lb/lh/lw/lbu/lhu, sb/sh/sw, beq/bne/blt/bge/bltu/bgeu taken and
// not taken, jal, jalr, lui, auipc.
//
// The instruction memory only holds 256 words and the PC byte
// address is used directly as the word index, so one program can
// hold at most 64 instructions. The test therefore runs in phases:
// each phase loads a fresh program into instruction memory via
// hierarchical reference, presets registers/data memory the same
// way, releases reset, runs the program, and checks the results.
// Byte addresses are word indexes in both memories (e.g. lw 4(x1)
// reads index x1+4); the load/store phase checks that behaviour
// as-is. Each check prints PASS/FAIL with expected vs got.
`timescale 1ns/1ps

module tb_full;
    reg clk = 0;
    reg rst = 1;
    integer errors = 0;
    integer checks = 0;
    integer k;

    topmodule dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    task check32(input [8*48-1:0] name, input [31:0] got,
                 input [31:0] expected);
        begin
            checks = checks + 1;
            if (got !== expected) begin
                $display("FAIL: %0s expected=0x%08h got=0x%08h",
                         name, expected, got);
                errors = errors + 1;
            end else begin
                $display("PASS: %0s expected=0x%08h got=0x%08h",
                         name, expected, got);
            end
        end
    endtask

    task clear_all;
        begin
            for (k = 0; k < 256; k = k + 1)
                dut.Instr_Mem.I_Mem[k] = 32'b0;
            for (k = 0; k < 32; k = k + 1)
                dut.Reg_File.Registers[k] = 32'b0;
            for (k = 0; k < 64; k = k + 1)
                dut.Data_Mem.D_Memory[k] = 32'b0;
        end
    endtask

    initial begin

        // ---------- Phase A: R-type ----------
        $display("--- Phase A: R-type ---");
        @(negedge clk); #1;
        clear_all;
        dut.Reg_File.Registers[1] = 32'h00000064;
        dut.Reg_File.Registers[2] = 32'h00000007;
        dut.Reg_File.Registers[3] = 32'hfffffff0;
        dut.Reg_File.Registers[4] = 32'h00000ff0;
        dut.Reg_File.Registers[6] = 32'h00000021;
        dut.Instr_Mem.I_Mem[0] = 32'h00208533; // add  x10, x1, x2
        dut.Instr_Mem.I_Mem[4] = 32'h402085b3; // sub  x11, x1, x2
        dut.Instr_Mem.I_Mem[8] = 32'h00127633; // and  x12, x4, x1
        dut.Instr_Mem.I_Mem[12] = 32'h001266b3; // or   x13, x4, x1
        dut.Instr_Mem.I_Mem[16] = 32'h00124733; // xor  x14, x4, x1
        dut.Instr_Mem.I_Mem[20] = 32'h002097b3; // sll  x15, x1, x2
        dut.Instr_Mem.I_Mem[24] = 32'h0021d833; // srl  x16, x3, x2
        dut.Instr_Mem.I_Mem[28] = 32'h4021d8b3; // sra  x17, x3, x2
        dut.Instr_Mem.I_Mem[32] = 32'h0011a933; // slt  x18, x3, x1
        dut.Instr_Mem.I_Mem[36] = 32'h0030a9b3; // slt  x19, x1, x3
        dut.Instr_Mem.I_Mem[40] = 32'h0011ba33; // sltu x20, x3, x1
        dut.Instr_Mem.I_Mem[44] = 32'h0030bab3; // sltu x21, x1, x3
        dut.Instr_Mem.I_Mem[48] = 32'h00611b33; // sll  x22, x2, x6 (shift 33, uses [4:0])
        dut.Instr_Mem.I_Mem[52] = 32'h00208033; // add  x0, x1, x2 (write must be ignored)
        rst = 0;
        repeat (17) @(posedge clk); #1; rst = 1;
        check32("A add", dut.Reg_File.Registers[10], 32'h0000006b);
        check32("A sub", dut.Reg_File.Registers[11], 32'h0000005d);
        check32("A and", dut.Reg_File.Registers[12], 32'h00000060);
        check32("A or", dut.Reg_File.Registers[13], 32'h00000ff4);
        check32("A xor", dut.Reg_File.Registers[14], 32'h00000f94);
        check32("A sll", dut.Reg_File.Registers[15], 32'h00003200);
        check32("A srl", dut.Reg_File.Registers[16], 32'h01ffffff);
        check32("A sra", dut.Reg_File.Registers[17], 32'hffffffff);
        check32("A slt true", dut.Reg_File.Registers[18], 32'h00000001);
        check32("A slt false", dut.Reg_File.Registers[19], 32'h00000000);
        check32("A sltu false", dut.Reg_File.Registers[20], 32'h00000000);
        check32("A sltu true", dut.Reg_File.Registers[21], 32'h00000001);
        check32("A sll shift>=32 masked", dut.Reg_File.Registers[22], 32'h0000000e);
        check32("A x0 hardwired", dut.Reg_File.Registers[0], 32'h00000000);

        // ---------- Phase B: I-type ALU (negative / >31 immediates) ----------
        $display("--- Phase B: I-type ALU (negative / >31 immediates) ---");
        @(negedge clk); #1;
        clear_all;
        dut.Reg_File.Registers[1] = 32'h00000064;
        dut.Reg_File.Registers[3] = 32'hfffffff0;
        dut.Reg_File.Registers[4] = 32'h00000ff0;
        dut.Instr_Mem.I_Mem[0] = 32'h40008513; // addi x10, x1, 1024
        dut.Instr_Mem.I_Mem[4] = 32'hfff08593; // addi x11, x1, -1
        dut.Instr_Mem.I_Mem[8] = 32'hf9c08613; // addi x12, x1, -100
        dut.Instr_Mem.I_Mem[12] = 32'h7ff00693; // addi x13, x0, 2047
        dut.Instr_Mem.I_Mem[16] = 32'h80000713; // addi x14, x0, -2048
        dut.Instr_Mem.I_Mem[20] = 32'hfff0f793; // andi x15, x1, -1
        dut.Instr_Mem.I_Mem[24] = 32'h7f027813; // andi x16, x4, 2032
        dut.Instr_Mem.I_Mem[28] = 32'h4000f893; // andi x17, x1, 1024
        dut.Instr_Mem.I_Mem[32] = 32'hff00e913; // ori  x18, x1, -16
        dut.Instr_Mem.I_Mem[36] = 32'h4480e993; // ori  x19, x1, 1096
        dut.Instr_Mem.I_Mem[40] = 32'hfff0ca13; // xori x20, x1, -1
        dut.Instr_Mem.I_Mem[44] = 32'h4000ca93; // xori x21, x1, 1024
        dut.Instr_Mem.I_Mem[48] = 32'hff024b13; // xori x22, x4, -16
        dut.Instr_Mem.I_Mem[52] = 32'hfff0ab93; // slti x23, x1, -1
        dut.Instr_Mem.I_Mem[56] = 32'h4000ac13; // slti x24, x1, 1024
        dut.Instr_Mem.I_Mem[60] = 32'hff81ac93; // slti x25, x3, -8
        dut.Instr_Mem.I_Mem[64] = 32'hfff0bd13; // sltiu x26, x1, -1
        dut.Instr_Mem.I_Mem[68] = 32'h4001bd93; // sltiu x27, x3, 1024
        rst = 0;
        repeat (21) @(posedge clk); #1; rst = 1;
        check32("B addi x10", dut.Reg_File.Registers[10], 32'h00000464);
        check32("B addi x11", dut.Reg_File.Registers[11], 32'h00000063);
        check32("B addi x12", dut.Reg_File.Registers[12], 32'h00000000);
        check32("B addi x13", dut.Reg_File.Registers[13], 32'h000007ff);
        check32("B addi x14", dut.Reg_File.Registers[14], 32'hfffff800);
        check32("B andi x15", dut.Reg_File.Registers[15], 32'h00000064);
        check32("B andi x16", dut.Reg_File.Registers[16], 32'h000007f0);
        check32("B andi x17", dut.Reg_File.Registers[17], 32'h00000000);
        check32("B ori x18", dut.Reg_File.Registers[18], 32'hfffffff4);
        check32("B ori x19", dut.Reg_File.Registers[19], 32'h0000046c);
        check32("B xori x20", dut.Reg_File.Registers[20], 32'hffffff9b);
        check32("B xori x21", dut.Reg_File.Registers[21], 32'h00000464);
        check32("B xori x22", dut.Reg_File.Registers[22], 32'hfffff000);
        check32("B slti x23", dut.Reg_File.Registers[23], 32'h00000000);
        check32("B slti x24", dut.Reg_File.Registers[24], 32'h00000001);
        check32("B slti x25", dut.Reg_File.Registers[25], 32'h00000001);
        check32("B sltiu x26", dut.Reg_File.Registers[26], 32'h00000001);
        check32("B sltiu x27", dut.Reg_File.Registers[27], 32'h00000000);

        // ---------- Phase C: shift-immediate ----------
        $display("--- Phase C: shift-immediate ---");
        @(negedge clk); #1;
        clear_all;
        dut.Reg_File.Registers[1] = 32'h80000000;
        dut.Reg_File.Registers[2] = 32'hffffff00;
        dut.Reg_File.Registers[3] = 32'h00000001;
        dut.Reg_File.Registers[4] = 32'h00000100;
        dut.Instr_Mem.I_Mem[0] = 32'h01f19513; // slli x10, x3, 31
        dut.Instr_Mem.I_Mem[4] = 32'h00019593; // slli x11, x3, 0
        dut.Instr_Mem.I_Mem[8] = 32'h0040d613; // srli x12, x1, 4
        dut.Instr_Mem.I_Mem[12] = 32'h00815693; // srli x13, x2, 8
        dut.Instr_Mem.I_Mem[16] = 32'h40415713; // srai x14, x2, 4
        dut.Instr_Mem.I_Mem[20] = 32'h41f0d793; // srai x15, x1, 31
        dut.Instr_Mem.I_Mem[24] = 32'h40425813; // srai x16, x4, 4
        dut.Instr_Mem.I_Mem[28] = 32'h00425893; // srli x17, x4, 4
        rst = 0;
        repeat (11) @(posedge clk); #1; rst = 1;
        check32("C slli x10", dut.Reg_File.Registers[10], 32'h80000000);
        check32("C slli x11", dut.Reg_File.Registers[11], 32'h00000001);
        check32("C srli x12", dut.Reg_File.Registers[12], 32'h08000000);
        check32("C srli x13", dut.Reg_File.Registers[13], 32'h00ffffff);
        check32("C srai x14", dut.Reg_File.Registers[14], 32'hfffffff0);
        check32("C srai x15", dut.Reg_File.Registers[15], 32'hffffffff);
        check32("C srai x16", dut.Reg_File.Registers[16], 32'h00000010);
        check32("C srli x17", dut.Reg_File.Registers[17], 32'h00000010);

        // ---------- Phase D: loads and stores ----------
        $display("--- Phase D: loads and stores ---");
        @(negedge clk); #1;
        clear_all;
        dut.Reg_File.Registers[1] = 32'h00000014;
        dut.Reg_File.Registers[2] = 32'h00000018;
        dut.Reg_File.Registers[3] = 32'haabbccdd;
        dut.Reg_File.Registers[4] = 32'h0000001e;
        dut.Data_Mem.D_Memory[20] = 32'hdeadbeef;
        dut.Data_Mem.D_Memory[23] = 32'h12345678;
        dut.Data_Mem.D_Memory[24] = 32'hcafebabe;
        dut.Data_Mem.D_Memory[31] = 32'h12345678;
        dut.Data_Mem.D_Memory[32] = 32'h12345678;
        dut.Instr_Mem.I_Mem[0] = 32'h0000a503; // lw  x10, 0(x1)
        dut.Instr_Mem.I_Mem[4] = 32'h0040a583; // lw  x11, 4(x1)  ; index 24, byte addr used as word index
        dut.Instr_Mem.I_Mem[8] = 32'h00008603; // lb  x12, 0(x1)
        dut.Instr_Mem.I_Mem[12] = 32'h0000c683; // lbu x13, 0(x1)
        dut.Instr_Mem.I_Mem[16] = 32'h00009703; // lh  x14, 0(x1)
        dut.Instr_Mem.I_Mem[20] = 32'h0000d783; // lhu x15, 0(x1)
        dut.Instr_Mem.I_Mem[24] = 32'h00308803; // lb  x16, 3(x1)  ; index 23 low byte, not byte 3 of word 20
        dut.Instr_Mem.I_Mem[28] = 32'hffc12883; // lw  x17, -4(x2)
        dut.Instr_Mem.I_Mem[32] = 32'h00322023; // sw x3, 0(x4)
        dut.Instr_Mem.I_Mem[36] = 32'h003200a3; // sb x3, 1(x4)  ; index 31 low byte
        dut.Instr_Mem.I_Mem[40] = 32'h00321123; // sh x3, 2(x4)  ; index 32 low half
        dut.Instr_Mem.I_Mem[44] = 32'hfe322e23; // sw x3, -4(x4) ; index 26
        dut.Instr_Mem.I_Mem[48] = 32'h00022903; // lw x18, 0(x4) ; read back stored word
        rst = 0;
        repeat (16) @(posedge clk); #1; rst = 1;
        check32("D lw x10", dut.Reg_File.Registers[10], 32'hdeadbeef);
        check32("D lw x11", dut.Reg_File.Registers[11], 32'hcafebabe);
        check32("D lb x12", dut.Reg_File.Registers[12], 32'hffffffef);
        check32("D lbu x13", dut.Reg_File.Registers[13], 32'h000000ef);
        check32("D lh x14", dut.Reg_File.Registers[14], 32'hffffbeef);
        check32("D lhu x15", dut.Reg_File.Registers[15], 32'h0000beef);
        check32("D lb x16", dut.Reg_File.Registers[16], 32'h00000078);
        check32("D lw x17", dut.Reg_File.Registers[17], 32'hdeadbeef);
        check32("D sw dmem[30]", dut.Data_Mem.D_Memory[30], 32'haabbccdd);
        check32("D sb dmem[31]", dut.Data_Mem.D_Memory[31], 32'h123456dd);
        check32("D sh dmem[32]", dut.Data_Mem.D_Memory[32], 32'h1234ccdd);
        check32("D sw neg-offset dmem[26]", dut.Data_Mem.D_Memory[26], 32'haabbccdd);
        check32("D lw readback x18", dut.Reg_File.Registers[18], 32'haabbccdd);

        // ---------- Phase E: branches (taken / not taken, backward loop) ----------
        $display("--- Phase E: branches (taken / not taken, backward loop) ---");
        @(negedge clk); #1;
        clear_all;
        dut.Reg_File.Registers[1] = 32'h00000005;
        dut.Reg_File.Registers[2] = 32'h00000005;
        dut.Reg_File.Registers[3] = 32'h00000007;
        dut.Reg_File.Registers[4] = 32'hffffffff;
        dut.Reg_File.Registers[5] = 32'h00000001;
        dut.Instr_Mem.I_Mem[0] = 32'h00100513; // addi x10, x0, 1
        dut.Instr_Mem.I_Mem[4] = 32'h00208463; // beq x1, x2, +8 (taken)
        dut.Instr_Mem.I_Mem[8] = 32'h06300513; // addi x10, x0, 99
        dut.Instr_Mem.I_Mem[12] = 32'h00100593; // addi x11, x0, 1
        dut.Instr_Mem.I_Mem[16] = 32'h00308463; // beq x1, x3, +8 (not taken)
        dut.Instr_Mem.I_Mem[20] = 32'h06300593; // addi x11, x0, 99
        dut.Instr_Mem.I_Mem[24] = 32'h00100613; // addi x12, x0, 1
        dut.Instr_Mem.I_Mem[28] = 32'h00309463; // bne x1, x3, +8 (taken)
        dut.Instr_Mem.I_Mem[32] = 32'h06300613; // addi x12, x0, 99
        dut.Instr_Mem.I_Mem[36] = 32'h00100693; // addi x13, x0, 1
        dut.Instr_Mem.I_Mem[40] = 32'h00209463; // bne x1, x2, +8 (not taken)
        dut.Instr_Mem.I_Mem[44] = 32'h06300693; // addi x13, x0, 99
        dut.Instr_Mem.I_Mem[48] = 32'h00100713; // addi x14, x0, 1
        dut.Instr_Mem.I_Mem[52] = 32'h00524463; // blt x4, x5, +8 (taken)
        dut.Instr_Mem.I_Mem[56] = 32'h06300713; // addi x14, x0, 99
        dut.Instr_Mem.I_Mem[60] = 32'h00100793; // addi x15, x0, 1
        dut.Instr_Mem.I_Mem[64] = 32'h0042c463; // blt x5, x4, +8 (not taken)
        dut.Instr_Mem.I_Mem[68] = 32'h06300793; // addi x15, x0, 99
        dut.Instr_Mem.I_Mem[72] = 32'h00100813; // addi x16, x0, 1
        dut.Instr_Mem.I_Mem[76] = 32'h0042d463; // bge x5, x4, +8 (taken)
        dut.Instr_Mem.I_Mem[80] = 32'h06300813; // addi x16, x0, 99
        dut.Instr_Mem.I_Mem[84] = 32'h00100893; // addi x17, x0, 1
        dut.Instr_Mem.I_Mem[88] = 32'h00525463; // bge x4, x5, +8 (not taken)
        dut.Instr_Mem.I_Mem[92] = 32'h06300893; // addi x17, x0, 99
        dut.Instr_Mem.I_Mem[96] = 32'h00100913; // addi x18, x0, 1
        dut.Instr_Mem.I_Mem[100] = 32'h0042e463; // bltu x5, x4, +8 (taken)
        dut.Instr_Mem.I_Mem[104] = 32'h06300913; // addi x18, x0, 99
        dut.Instr_Mem.I_Mem[108] = 32'h00100993; // addi x19, x0, 1
        dut.Instr_Mem.I_Mem[112] = 32'h00526463; // bltu x4, x5, +8 (not taken)
        dut.Instr_Mem.I_Mem[116] = 32'h06300993; // addi x19, x0, 99
        dut.Instr_Mem.I_Mem[120] = 32'h00100a13; // addi x20, x0, 1
        dut.Instr_Mem.I_Mem[124] = 32'h00527463; // bgeu x4, x5, +8 (taken)
        dut.Instr_Mem.I_Mem[128] = 32'h06300a13; // addi x20, x0, 99
        dut.Instr_Mem.I_Mem[132] = 32'h00100a93; // addi x21, x0, 1
        dut.Instr_Mem.I_Mem[136] = 32'h0042f463; // bgeu x5, x4, +8 (not taken)
        dut.Instr_Mem.I_Mem[140] = 32'h06300a93; // addi x21, x0, 99
        dut.Instr_Mem.I_Mem[144] = 32'h00000b13; // addi x22, x0, 0   ; sum
        dut.Instr_Mem.I_Mem[148] = 32'h00500b93; // addi x23, x0, 5   ; i
        dut.Instr_Mem.I_Mem[152] = 32'h017b0b33; // add  x22, x22, x23 ; loop
        dut.Instr_Mem.I_Mem[156] = 32'hfffb8b93; // addi x23, x23, -1
        dut.Instr_Mem.I_Mem[160] = 32'hfe0b9ce3; // bne  x23, x0, loop (negative offset)
        rst = 0;
        repeat (50) @(posedge clk); #1; rst = 1;
        check32("E beq taken x10", dut.Reg_File.Registers[10], 32'h00000001);
        check32("E beq not-taken x11", dut.Reg_File.Registers[11], 32'h00000063);
        check32("E bne taken x12", dut.Reg_File.Registers[12], 32'h00000001);
        check32("E bne not-taken x13", dut.Reg_File.Registers[13], 32'h00000063);
        check32("E blt taken x14", dut.Reg_File.Registers[14], 32'h00000001);
        check32("E blt not-taken x15", dut.Reg_File.Registers[15], 32'h00000063);
        check32("E bge taken x16", dut.Reg_File.Registers[16], 32'h00000001);
        check32("E bge not-taken x17", dut.Reg_File.Registers[17], 32'h00000063);
        check32("E bltu taken x18", dut.Reg_File.Registers[18], 32'h00000001);
        check32("E bltu not-taken x19", dut.Reg_File.Registers[19], 32'h00000063);
        check32("E bgeu taken x20", dut.Reg_File.Registers[20], 32'h00000001);
        check32("E bgeu not-taken x21", dut.Reg_File.Registers[21], 32'h00000063);
        check32("E loop sum x22", dut.Reg_File.Registers[22], 32'h0000000f);
        check32("E loop counter x23", dut.Reg_File.Registers[23], 32'h00000000);

        // ---------- Phase F: LUI / AUIPC / JAL / JALR ----------
        $display("--- Phase F: LUI / AUIPC / JAL / JALR ---");
        @(negedge clk); #1;
        clear_all;
        dut.Reg_File.Registers[11] = 32'h0000004d;
        dut.Instr_Mem.I_Mem[0] = 32'habcde537; // lui   x10, 0xABCDE
        dut.Instr_Mem.I_Mem[4] = 32'h000005b7; // lui   x11, 0
        dut.Instr_Mem.I_Mem[8] = 32'h00001617; // auipc x12, 1
        dut.Instr_Mem.I_Mem[12] = 32'h00000697; // auipc x13, 0
        dut.Instr_Mem.I_Mem[16] = 32'h0080076f; // jal   x14, +8
        dut.Instr_Mem.I_Mem[20] = 32'h06300793; // addi  x15, x0, 99 (skipped)
        dut.Instr_Mem.I_Mem[24] = 32'h00700793; // addi  x15, x0, 7
        dut.Instr_Mem.I_Mem[28] = 32'h02c00813; // addi  x16, x0, 44
        dut.Instr_Mem.I_Mem[32] = 32'h000808e7; // jalr  x17, 0(x16)
        dut.Instr_Mem.I_Mem[36] = 32'h06300913; // addi  x18, x0, 99 (skipped)
        dut.Instr_Mem.I_Mem[40] = 32'h06300913; // addi  x18, x0, 99 (skipped)
        dut.Instr_Mem.I_Mem[44] = 32'h02a00913; // addi  x18, x0, 42
        dut.Instr_Mem.I_Mem[48] = 32'h03d00993; // addi  x19, x0, 61
        dut.Instr_Mem.I_Mem[52] = 32'h00498a67; // jalr  x20, 4(x19) ; (x19+4) odd, bit0 cleared
        dut.Instr_Mem.I_Mem[56] = 32'h06300a93; // addi  x21, x0, 99 (skipped)
        dut.Instr_Mem.I_Mem[60] = 32'h06300a93; // addi  x21, x0, 99 (skipped)
        dut.Instr_Mem.I_Mem[64] = 32'h02b00a93; // addi  x21, x0, 43
        dut.Instr_Mem.I_Mem[68] = 32'h00000b13; // addi  x22, x0, 0   ; count
        dut.Instr_Mem.I_Mem[72] = 32'h001b0b13; // addi  x22, x22, 1 ; loop
        dut.Instr_Mem.I_Mem[76] = 32'hffdb0b93; // addi  x23, x22, -3
        dut.Instr_Mem.I_Mem[80] = 32'h000b8463; // beq   x23, x0, +8 (exit)
        dut.Instr_Mem.I_Mem[84] = 32'hff5ff06f; // jal   x0, loop (negative offset)
        dut.Instr_Mem.I_Mem[88] = 32'h00900c13; // addi  x24, x0, 9
        rst = 0;
        repeat (28) @(posedge clk); #1; rst = 1;
        check32("F lui x10", dut.Reg_File.Registers[10], 32'habcde000);
        check32("F lui zero x11", dut.Reg_File.Registers[11], 32'h00000000);
        check32("F auipc x12", dut.Reg_File.Registers[12], 32'h00001008);
        check32("F auipc zero x13", dut.Reg_File.Registers[13], 32'h0000000c);
        check32("F jal return x14", dut.Reg_File.Registers[14], 32'h00000014);
        check32("F jal landed x15", dut.Reg_File.Registers[15], 32'h00000007);
        check32("F jalr return x17", dut.Reg_File.Registers[17], 32'h00000024);
        check32("F jalr landed x18", dut.Reg_File.Registers[18], 32'h0000002a);
        check32("F jalr offset return x20", dut.Reg_File.Registers[20], 32'h00000038);
        check32("F jalr offset landed x21", dut.Reg_File.Registers[21], 32'h0000002b);
        check32("F jal loop count x22", dut.Reg_File.Registers[22], 32'h00000003);
        check32("F jal loop exit x24", dut.Reg_File.Registers[24], 32'h00000009);

        $display("=== tb_full summary: %0d checks, %0d passed, %0d failed ===",
                 checks, checks - errors, errors);
        if (errors == 0)
            $display("ALL CHECKS PASSED");
        else
            $display("%0d CHECK(S) FAILED", errors);
        $finish;
    end
endmodule
