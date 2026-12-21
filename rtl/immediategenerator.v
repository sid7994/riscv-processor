// Immediate generator. FIXED 2026-11-29:
// - B-type and J-type immediates were 31 bits (instr[31] was dropped,
//   so branch offsets came out half the intended value and negative
//   offsets broke). Both are now the full 32 bits.
// - JALR (1100111) was missing from the case list, so its immediate
//   came out as 0. It now shares the I-type line.
module immediategenerator(
    input  [31:0] instruction,
    output reg [31:0] imm_out
);
    always @* begin
        case (instruction[6:0])
            7'b0010011,
            7'b0000011,
            7'b1100111: imm_out = {{20{instruction[31]}}, instruction[31:20]}; // I-type (incl. JALR)
            7'b0100011: imm_out = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]}; // S-type
            7'b1100011: imm_out = {{19{instruction[31]}}, instruction[31], instruction[7],
                                   instruction[30:25], instruction[11:8], 1'b0}; // B-type
            7'b0110111,
            7'b0010111: imm_out = {instruction[31:12], 12'b0}; // U-type
            7'b1101111: imm_out = {{12{instruction[31]}}, instruction[19:12],
                                   instruction[20], instruction[30:21], 1'b0}; // J-type
            default:    imm_out = 32'b0;
        endcase
    end
endmodule
