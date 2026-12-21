`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.03.2026 12:02:59
// Design Name: 
// Module Name: branchadder
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module branchadder(
input [31:0] PC,                    
    input [31:0] offset,                 
    output reg [31:0] branch_target     
);
    always @(*) begin
        branch_target <= PC + (offset );  
    end
endmodule
