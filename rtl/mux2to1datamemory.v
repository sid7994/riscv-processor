`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.03.2026 12:02:34
// Design Name: 
// Module Name: mux2to1datamemory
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


module mux2to1datamemory(
 input [31:0] input0,  
    input [31:0] input1,  
    input select,         
    output [31:0] out     
);
    assign out = (select) ? input1 : input0; 

endmodule
