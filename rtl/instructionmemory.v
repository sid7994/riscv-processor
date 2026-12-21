// Instruction memory. REWRITTEN 2026-11-29:
// - the program is now loaded in an initial block instead of on
//   every clock edge, so it exists from t=0 (before, the first fetch
//   read an empty memory and the PC went x). Reset no longer clears it.
// - memory enlarged to 256 entries so the post-JAL test code at
//   addresses 132-168 fits.
// - FIXED encodings: I_Mem[48] "xori" was really ORI (funct3 110 -> 100);
//   I_Mem[64] "srai" was really SRLI (funct7 0000000 -> 0100000);
//   I_Mem[108] auipc immediate was 5, not 20; I_Mem[112] jal encoding
//   was garbled (rebuilt for offset 20).
// - I_Mem[0] is now "addi x0, x0, 99": a write to x0 must be ignored.
// - beq at 96 now jumps +8 to the lui at 104; the U/J instructions
//   are uncommented, and a BNE/BLT test block follows the JAL at 132.
module instructionmemory
(rst, clk, read_address, instruction_out);

input rst, clk;
input [31:0] read_address;
output [31:0] instruction_out;
reg [31:0] I_Mem [255:0];
integer k;
assign instruction_out = I_Mem[read_address];

initial begin
    for (k = 0; k < 256; k = k + 1)
        I_Mem[k] = 32'b0;
    // R-type
    I_Mem[0]   = 32'b000001100011_00000_000_00000_0010011; // addi x0, x0, 99 (x0 guard test)
    I_Mem[4]   = 32'b0000000_11001_10000_000_01101_0110011; // add x13, x16, x25
    I_Mem[8]   = 32'b0100000_00011_01000_000_00101_0110011; // sub x5, x8, x3
    I_Mem[12]  = 32'b0000000_00011_00010_111_00001_0110011; // and x1, x2, x3
    I_Mem[16]  = 32'b0000000_00101_00011_110_00100_0110011; // or x4, x3, x5
    I_Mem[20]  = 32'b0000000_00101_00011_100_00100_0110011; // xor x4, x3, x5
    I_Mem[24]  = 32'b0000000_00101_00011_001_00100_0110011; // sll x4, x3, x5
    I_Mem[28]  = 32'b0000000_00101_00011_101_00100_0110011; // srl x4, x3, x5
    I_Mem[32]  = 32'b0100000_00010_00011_101_00101_0110011; // sra x5, x3, x2
    I_Mem[36]  = 32'b0000000_00010_00011_010_00101_0110011; // slt x5, x3, x2
    // I-type
    I_Mem[40]  = 32'b000000000010_10101_000_10110_0010011;  // addi x22, x21, 2
    I_Mem[44]  = 32'b000000000011_01000_110_01001_0010011;  // ori x9, x8, 3
    I_Mem[48]  = 32'b000000000100_01010_100_01001_0010011;  // xori x9, x10, 4
    I_Mem[52]  = 32'b000000000101_00010_111_00001_0010011;  // andi x1, x2, 5
    I_Mem[56]  = 32'b000000000110_00011_001_00100_0010011;  // slli x4, x3, 6
    I_Mem[60]  = 32'b000000000001_00011_101_00100_0010011;  // srli x4, x3, 1
    I_Mem[64]  = 32'b010000001000_00011_101_00101_0010011;  // srai x5, x3, 8
    I_Mem[68]  = 32'b000000001001_00011_010_00101_0010011;  // slti x5, x3, 9
    // L-type
    I_Mem[72]  = 32'b000000000101_00011_000_01001_0000011;  // lb x9, 5(x3)
    I_Mem[76]  = 32'b000000000011_00011_001_01001_0000011;  // lh x9, 3(x3)
    I_Mem[80]  = 32'b000000001111_00010_010_01000_0000011;  // lw x8, 15(x2)
    // S-type
    I_Mem[84]  = 32'b0000000_01111_00011_000_01000_0100011; // sb x15, 8(x3)
    I_Mem[88]  = 32'b0000000_01110_00110_001_01010_0100011; // sh x14, 10(x6)
    I_Mem[92]  = 32'b0000000_01110_00110_010_01100_0100011; // sw x14, 12(x6)
    // B-type
    I_Mem[96]  = 32'b0_000000_01001_01001_000_0100_0_1100011; // beq x9, x9, 8 -> 104
    I_Mem[100] = 32'b0_000000_01001_01001_001_0111_0_1100011; // bne x9, x9, 14 (skipped)
    // U-type
    I_Mem[104] = 32'b00000000000000101000_00011_0110111;    // lui x3, 40
    I_Mem[108] = 32'b00000000000000010100_00101_0010111;    // auipc x5, 20
    // J-type
    I_Mem[112] = 32'b0_0000001010_0_00000000_00001_1101111;  // jal x1, 20 -> 132
    // post-JAL test block: BNE and BLT
    I_Mem[132] = 32'b000000000001_00000_000_00110_0010011;  // addi x6, x0, 1
    I_Mem[136] = 32'b000000000010_00000_000_00111_0010011;  // addi x7, x0, 2
    I_Mem[140] = 32'b0_000000_00111_00110_001_0100_0_1100011; // bne x6, x7, 8 -> 148
    I_Mem[144] = 32'b000001100011_00000_000_00110_0010011;  // addi x6, x0, 99 (skipped)
    I_Mem[148] = 32'b000000000111_00000_000_00110_0010011;  // addi x6, x0, 7
    I_Mem[152] = 32'b0_000000_00111_00110_100_0100_0_1100011; // blt x6, x7, 8 -> 160 (not taken)
    I_Mem[156] = 32'b000000001001_00000_000_00111_0010011;  // addi x7, x0, 9
    I_Mem[160] = 32'b0_000000_00111_00110_100_0100_0_1100011; // blt x6, x7, 8 -> 168 (taken)
    I_Mem[164] = 32'b000001100011_00000_000_00110_0010011;  // addi x6, x0, 99 (skipped)
    I_Mem[168] = 32'b000000000011_00000_000_00110_0010011;  // addi x6, x0, 3
    // JALR test: put the target address in x10, jump to it, and
    // check the return address in x11 and the landing value in x10
    I_Mem[172] = 32'b000010111100_00000_000_01010_0010011;  // addi x10, x0, 188
    I_Mem[176] = 32'b000000000000_01010_000_01011_1100111;  // jalr x11, 0(x10) -> 188, x11 = 180
    I_Mem[180] = 32'b000001100011_00000_000_01010_0010011;  // addi x10, x0, 99 (skipped)
    I_Mem[184] = 32'b000001100011_00000_000_01010_0010011;  // addi x10, x0, 99 (skipped)
    I_Mem[188] = 32'b000000000101_00000_000_01010_0010011;  // addi x10, x0, 5
    I_Mem[192] = 32'b000000101010_00000_000_01100_0010011;  // addi x12, x0, 42
end

endmodule
