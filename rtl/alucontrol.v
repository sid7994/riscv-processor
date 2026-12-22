`timescale 1ns/1ps
// ALU control: maps ALUOp + funct3/funct7 to the ALU operation.
//   ALUOp = 00: ADD (load/store address, JAL/JALR/LUI/AUIPC)
//   ALUOp = 01: SUB (branches; Zero then means rs1 == rs2)
//   ALUOp = 10: R-type, decoded from funct3, funct7 selects SUB/SRA
//   ALUOp = 11: I-type ALU, decoded from funct3 only. Bits [31:25]
//               of an I-type instruction are imm[11:5], NOT funct7,
//               so they must be ignored except for the shift
//               instructions, where imm[10] (funct7 bit 5) selects
//               SRAI over SRLI. (Decoding I-type like R-type made
//               andi/ori/xori/slti with imm[11:5] != 0 fall through
//               to ADD, and addi with imm=1024 decode as SUB.)
module alucontrol(
    input  [2:0] funct3,
    input  [6:0] funct7,
    input  [1:0] ALUOp,
    output reg [3:0] ALUcontrol_Out
);
    always @* begin
        case (ALUOp)
            2'b00: ALUcontrol_Out = 4'b0000;   // ADD
            2'b01: ALUcontrol_Out = 4'b0001;   // SUB (branch compare)
            2'b10: begin                       // R-type
                case (funct3)
                    3'b000:  ALUcontrol_Out = funct7[5] ? 4'b0001 : 4'b0000; // SUB/ADD
                    3'b001:  ALUcontrol_Out = 4'b0101;   // SLL
                    3'b010:  ALUcontrol_Out = 4'b1000;   // SLT
                    3'b011:  ALUcontrol_Out = 4'b1001;   // SLTU
                    3'b100:  ALUcontrol_Out = 4'b0100;   // XOR
                    3'b101:  ALUcontrol_Out = funct7[5] ? 4'b0111 : 4'b0110; // SRA/SRL
                    3'b110:  ALUcontrol_Out = 4'b0011;   // OR
                    3'b111:  ALUcontrol_Out = 4'b0010;   // AND
                    default: ALUcontrol_Out = 4'b0000;
                endcase
            end
            2'b11: begin                       // I-type ALU (immediate)
                case (funct3)
                    3'b000:  ALUcontrol_Out = 4'b0000;   // ADDI
                    3'b001:  ALUcontrol_Out = 4'b0101;   // SLLI
                    3'b010:  ALUcontrol_Out = 4'b1000;   // SLTI
                    3'b011:  ALUcontrol_Out = 4'b1001;   // SLTIU
                    3'b100:  ALUcontrol_Out = 4'b0100;   // XORI
                    3'b101:  ALUcontrol_Out = funct7[5] ? 4'b0111 : 4'b0110; // SRAI/SRLI
                    3'b110:  ALUcontrol_Out = 4'b0011;   // ORI
                    3'b111:  ALUcontrol_Out = 4'b0010;   // ANDI
                    default: ALUcontrol_Out = 4'b0000;
                endcase
            end
            default: ALUcontrol_Out = 4'b0000;
        endcase
    end
endmodule
