`timescale 1ns/1ps
// Main control unit: decodes the opcode into datapath control
// signals. ALUOp encoding (see alucontrol.v): 00 = ADD (address /
// jump / U-type), 01 = SUB (branch compare), 10 = R-type,
// 11 = I-type ALU. I-type gets its own ALUOp because its
// funct7 field is really imm[11:5] and must not be decoded.
module controlunit(
    input  [6:0] opcode,
    output reg RegWrite,
    output reg MemRead,
    output reg MemWrite,
    output reg MemToReg,
    output reg ALUSrc,
    output reg Branch,
    output reg Jump,
    output reg [1:0] ALUOp
);
    always @* begin
        // defaults: do nothing
        RegWrite = 1'b0; MemRead  = 1'b0; MemWrite = 1'b0;
        MemToReg = 1'b0; ALUSrc   = 1'b0; Branch   = 1'b0;
        Jump     = 1'b0; ALUOp    = 2'b00;

        case (opcode)
            7'b0110011: begin               // R-type
                RegWrite = 1'b1; ALUOp = 2'b10;
            end
            7'b0010011: begin               // I-type ALU
                RegWrite = 1'b1; ALUSrc = 1'b1; ALUOp = 2'b11;
            end
            7'b0000011: begin               // Load
                RegWrite = 1'b1; ALUSrc = 1'b1; MemToReg = 1'b1;
                MemRead = 1'b1; ALUOp = 2'b00;
            end
            7'b0100011: begin               // Store
                ALUSrc = 1'b1; MemWrite = 1'b1; ALUOp = 2'b00;
            end
            7'b1100011: begin               // Branch
                Branch = 1'b1; ALUOp = 2'b01;
            end
            7'b1101111: begin               // JAL
                RegWrite = 1'b1; Jump = 1'b1; ALUOp = 2'b00;
            end
            7'b1100111: begin               // JALR
                RegWrite = 1'b1; Jump = 1'b1; ALUSrc = 1'b1;
                ALUOp = 2'b00;
            end
            7'b0110111: begin               // LUI
                RegWrite = 1'b1; ALUSrc = 1'b1; ALUOp = 2'b00;
            end
            7'b0010111: begin               // AUIPC
                RegWrite = 1'b1; ALUSrc = 1'b1; ALUOp = 2'b00;
            end
            default: begin end
        endcase
    end
endmodule
