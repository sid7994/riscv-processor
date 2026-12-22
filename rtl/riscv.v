`timescale 1ns/1ps
// Program counter: starts at 0 (initial block), synchronous
// load of pc_in, asynchronous reset to 0.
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
