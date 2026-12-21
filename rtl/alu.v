// 32-bit ALU, RISC-V style. FIXED 2026-11-29: added SLTU (1001),
// which the original was missing (it silently returned ADD).
//   0000 ADD   0001 SUB   0010 AND   0011 OR    0100 XOR
//   0101 SLL   0110 SRL   0111 SRA   1000 SLT   1001 SLTU
module alu(
    input  [31:0] A,
    input  [31:0] B,
    input  [3:0]  ALUcontrol_In,
    output reg [31:0] Result,
    output reg Zero
);
    always @* begin
        case (ALUcontrol_In)
            4'b0000: Result = A + B;                          // ADD
            4'b0001: Result = A - B;                          // SUB
            4'b0010: Result = A & B;                          // AND
            4'b0011: Result = A | B;                          // OR
            4'b0100: Result = A ^ B;                          // XOR
            4'b0101: Result = A << B[4:0];                    // SLL
            4'b0110: Result = A >> B[4:0];                    // SRL
            4'b0111: Result = $signed(A) >>> B[4:0];          // SRA
            4'b1000: Result = ($signed(A) < $signed(B)) ? 32'b1 : 32'b0; // SLT
            4'b1001: Result = (A < B) ? 32'b1 : 32'b0;        // SLTU
            default: Result = 32'b0;
        endcase
        Zero = (Result == 32'b0) ? 1'b1 : 1'b0;
    end
endmodule
