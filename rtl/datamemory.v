`timescale 1ns/1ps
// Data memory: 64 words, combinational read, clocked write.
// Supports LB/LH/LW/LBU/LHU and SB/SH/SW via funct3; sub-word
// accesses use the low byte/halfword of the addressed word.
// NOTE: the byte address is used directly as the word index
// (no >>2), so addresses are effectively word numbers 0-63 and
// wrap modulo 64 (index masked to 6 bits). Two locations are preloaded for the
// demo program: D_Memory[15]=65, D_Memory[17]=56.
module datamemory(
    input clk,
    input rst,
    input MemRead,
    input MemWrite,
    input [2:0] funct3,
    input [31:0] address,
    input [31:0] write_data,
    output reg [31:0] read_data
);
    reg [31:0] D_Memory [63:0];
    // Mask to array bounds: word-index behaviour kept, OOB wraps
    // instead of reading/writing X.
    wire [5:0] idx = address[5:0];
    integer k;

    initial begin
        for (k = 0; k < 64; k = k + 1)
            D_Memory[k] = 32'b0;
        D_Memory[15] = 65;
        D_Memory[17] = 56;
    end

    // combinational read, with byte/halfword extraction
    always @* begin
        if (!MemRead) begin
            read_data = 32'b0;
        end else begin
            case (funct3)
                3'b000:  read_data = {{24{D_Memory[idx][7]}},  D_Memory[idx][7:0]};   // LB
                3'b001:  read_data = {{16{D_Memory[idx][15]}}, D_Memory[idx][15:0]};  // LH
                3'b010:  read_data = D_Memory[idx];                                        // LW
                3'b100:  read_data = {24'b0, D_Memory[idx][7:0]};                          // LBU
                3'b101:  read_data = {16'b0, D_Memory[idx][15:0]};                         // LHU
                default: read_data = D_Memory[idx];
            endcase
        end
    end

    // single clocked write block
    always @(posedge clk) begin
        if (MemWrite) begin
            case (funct3)
                3'b000:  D_Memory[idx][7:0]  <= write_data[7:0];    // SB
                3'b001:  D_Memory[idx][15:0] <= write_data[15:0];   // SH
                3'b010:  D_Memory[idx]       <= write_data;         // SW
                default: D_Memory[idx]       <= write_data;
            endcase
        end
    end
endmodule
