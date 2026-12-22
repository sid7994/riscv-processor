`timescale 1ns/1ps
// Register file: 32 x 32-bit, combinational reads, clocked
// write. x0 is hardwired to 0 (writes ignored, reads return 0).
// Registers are preloaded with demo values in an initial block
// and reset does not clear them (rst kept for interface
// compatibility; reset only restarts the PC).
module registerfile
(clk, rst, RegWrite, Rs1, Rs2, Rd, Write_data, read_data1, read_data2);
input clk, rst, RegWrite;
input [4:0] Rs1, Rs2, Rd;
input [31:0] Write_data;
output [31:0] read_data1, read_data2;

reg [31:0] Registers [31:0];

initial begin
    Registers[0]  = 0;
    Registers[1]  = 3;
    Registers[2]  = 2;
    Registers[3]  = 12;
    Registers[4]  = 20;
    Registers[5]  = 3;
    Registers[6]  = 44;
    Registers[7]  = 4;
    Registers[8]  = 2;
    Registers[9]  = 1;
    Registers[10] = 23;
    Registers[11] = 4;
    Registers[12] = 90;
    Registers[13] = 10;
    Registers[14] = 20;
    Registers[15] = 30;
    Registers[16] = 40;
    Registers[17] = 50;
    Registers[18] = 60;
    Registers[19] = 70;
    Registers[20] = 80;
    Registers[21] = 80;
    Registers[22] = 90;
    Registers[23] = 70;
    Registers[24] = 60;
    Registers[25] = 65;
    Registers[26] = 4;
    Registers[27] = 32;
    Registers[28] = 12;
    Registers[29] = 34;
    Registers[30] = 5;
    Registers[31] = 10;
end

always @(posedge clk) begin
    if (RegWrite && (Rd != 5'b0))
        Registers[Rd] <= Write_data;
end

assign read_data1 = (Rs1 == 5'b0) ? 32'b0 : Registers[Rs1];
assign read_data2 = (Rs2 == 5'b0) ? 32'b0 : Registers[Rs2];
endmodule
