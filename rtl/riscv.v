// Program counter. FIXED 2026-11-29: the PC now starts at 0 from an
// initial block, so the CPU starts even without a reset pulse
// (before this fix the PC was x until the first reset).
module programcounter(
    input clk,
    input rst,
    input [31:0] pc_in,
    output reg [31:0] pc_out
);
    initial pc_out = 32'b0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pc_out <= 32'b0;
        end else begin
            pc_out <= pc_in;
        end
    end
endmodule
