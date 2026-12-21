// Data memory. REWRITTEN 2026-11-29:
// - was driven by TWO always blocks (a race in simulation and a
//   multiple-driver problem for synthesis). Now a single write block.
// - the old block that forced D_Memory[17]=56 and D_Memory[15]=65 on
//   EVERY clock is gone; those values now live in an initial block,
//   so a store to address 15 or 17 is no longer overwritten.
// - LB/LH/LBU/LHU and SB/SH are now actually implemented (funct3
//   input added); before, every load/store moved a full word.
// NOTE: like the original, the byte address is used directly as the
// word index, so the demo program's addresses (15, 17, 20, 54, 56)
// keep working unchanged.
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
                3'b000:  read_data = {{24{D_Memory[address][7]}},  D_Memory[address][7:0]};   // LB
                3'b001:  read_data = {{16{D_Memory[address][15]}}, D_Memory[address][15:0]};  // LH
                3'b010:  read_data = D_Memory[address];                                        // LW
                3'b100:  read_data = {24'b0, D_Memory[address][7:0]};                          // LBU
                3'b101:  read_data = {16'b0, D_Memory[address][15:0]};                         // LHU
                default: read_data = D_Memory[address];
            endcase
        end
    end

    // single clocked write block
    always @(posedge clk) begin
        if (MemWrite) begin
            case (funct3)
                3'b000:  D_Memory[address][7:0]  <= write_data[7:0];    // SB
                3'b001:  D_Memory[address][15:0] <= write_data[15:0];   // SH
                3'b010:  D_Memory[address]       <= write_data;         // SW
                default: D_Memory[address]       <= write_data;
            endcase
        end
    end
endmodule
