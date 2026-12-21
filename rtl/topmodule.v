// Top module: single-cycle RV32I CPU. REWRITTEN 2026-11-29:
// - Next-PC logic is now one priority block instead of only
//   "Branch & Zero": JALR -> (rs1 + imm) & ~1, JAL -> PC + J-imm,
//   taken branch -> PC + B-imm, otherwise PC + 4. The old pcmux
//   (pcmux.v) is no longer instantiated.
// - Branch decision now uses funct3 (BEQ/BNE/BLT/BGE/BLTU/BGEU),
//   not just Zero. The ALU runs SUB for branches (control fix),
//   so Zero means rs1 == rs2.
// - Writeback is now one block: JAL/JALR write PC+4, LUI writes the
//   immediate, AUIPC writes PC+imm, LW writes memory data, the rest
//   write the ALU result. The old mux2to1datamemory is no longer
//   instantiated (both mux files are kept in the folder, unused).
// - Data memory now receives funct3, so LB/LH/SB/SH work.
// Debug outputs added 2026-11-29: the original top had only clk/rst
// ports, so Vivado synthesis optimised the whole CPU away (0 LUTs,
// 0 registers). These outputs expose the datapath, so synthesis
// keeps the logic and report_utilization shows real numbers. They
// do not change CPU behaviour; tb_fixed still passes 17/17 + 13/13.
module topmodule(
    input clk, rst,
    output [31:0] o_pc,    // current PC
    output [31:0] o_instr, // current instruction
    output [31:0] o_alu,   // ALU result
    output [31:0] o_wb,    // writeback data (goes to rd)
    output [31:0] o_mem,   // data-memory read data
    output [31:0] o_reg1   // rs1 register value
);

assign o_pc    = pc_out_wire;
assign o_instr = decode_wire;
assign o_alu   = WB_wire;
assign o_wb    = WB_data_wire;
assign o_mem   = read_data_wire;
assign o_reg1  = read_data1;

wire [31:0] pc_out_wire, pc_next_wire, decode_wire, read_data1, regtomux,
            WB_wire, branch_target, immgen_wire, muxtoAlu, read_data_wire;
reg  [31:0] pc_wire, WB_data_wire;
wire RegWrite, ALUSrc, MemRead, MemWrite, MemToReg, Branch, Jump, Zero;
wire [1:0] ALUOp_wire;
wire [3:0] ALUcontrol_wire;
wire [2:0] funct3 = decode_wire[14:12];
wire [6:0] opcode = decode_wire[6:0];

// Program Counter
programcounter PC(.clk(clk), .rst(rst), .pc_in(pc_wire), .pc_out(pc_out_wire));
// PC Adder
pcadder PC_Adder(.pc_in(pc_out_wire), .pc_next(pc_next_wire));
// Instruction Memory
instructionmemory Instr_Mem(.rst(rst), .clk(clk), .read_address(pc_out_wire),
                            .instruction_out(decode_wire));
// Register File
registerfile Reg_File(.rst(rst), .clk(clk), .RegWrite(RegWrite),
                      .Rs1(decode_wire[19:15]), .Rs2(decode_wire[24:20]),
                      .Rd(decode_wire[11:7]), .Write_data(WB_data_wire),
                      .read_data1(read_data1), .read_data2(regtomux));
// Control Unit
controlunit Control_Unit(.opcode(opcode), .RegWrite(RegWrite),
                         .MemRead(MemRead), .MemWrite(MemWrite),
                         .MemToReg(MemToReg), .ALUSrc(ALUSrc),
                         .Branch(Branch), .Jump(Jump), .ALUOp(ALUOp_wire));
// ALU Control
alucontrol ALU_Control(.funct3(funct3), .funct7(decode_wire[31:25]),
                       .ALUOp(ALUOp_wire), .ALUcontrol_Out(ALUcontrol_wire));
// ALU
alu ALU(.A(read_data1), .B(muxtoAlu), .ALUcontrol_In(ALUcontrol_wire),
        .Result(WB_wire), .Zero(Zero));
// Immediate Generator
immediategenerator Imm_Gen(.instruction(decode_wire), .imm_out(immgen_wire));
// ALU Mux
mux2to1 Imm_Mux(.input0(regtomux), .input1(immgen_wire), .select(ALUSrc),
                .out(muxtoAlu));
// Data Memory
datamemory Data_Mem(.clk(clk), .rst(rst), .MemRead(MemRead),
                    .MemWrite(MemWrite), .funct3(funct3), .address(WB_wire),
                    .write_data(regtomux), .read_data(read_data_wire));
// Branch Adder (PC + B-imm, also used as the JAL target: PC + J-imm)
branchadder Branch_Adder(.PC(pc_out_wire), .offset(immgen_wire),
                         .branch_target(branch_target));

// Branch decision from funct3 (ALU ran SUB, so Zero = rs1 == rs2)
wire signed [31:0] rs1_s = read_data1;
wire signed [31:0] rs2_s = regtomux;
reg branch_taken;
always @* begin
    case (funct3)
        3'b000:  branch_taken = Zero;                  // BEQ
        3'b001:  branch_taken = ~Zero;                 // BNE
        3'b100:  branch_taken = (rs1_s < rs2_s);       // BLT
        3'b101:  branch_taken = ~(rs1_s < rs2_s);      // BGE
        3'b110:  branch_taken = (read_data1 < regtomux);  // BLTU
        3'b111:  branch_taken = ~(read_data1 < regtomux); // BGEU
        default: branch_taken = 1'b0;
    endcase
end

// Next PC: JALR > JAL > taken branch > PC+4
always @* begin
    if (Jump && (opcode == 7'b1100111))                // JALR
        pc_wire = (read_data1 + immgen_wire) & 32'hFFFFFFFE;
    else if (Jump)                                     // JAL
        pc_wire = branch_target;
    else if (Branch && branch_taken)
        pc_wire = branch_target;
    else
        pc_wire = pc_next_wire;
end

// Writeback: JAL/JALR -> PC+4, LUI -> imm, AUIPC -> PC+imm,
// LW -> memory data, everything else -> ALU result
always @* begin
    if (Jump)
        WB_data_wire = pc_next_wire;
    else if (opcode == 7'b0110111)                     // LUI
        WB_data_wire = immgen_wire;
    else if (opcode == 7'b0010111)                     // AUIPC
        WB_data_wire = pc_out_wire + immgen_wire;
    else if (MemToReg)
        WB_data_wire = read_data_wire;
    else
        WB_data_wire = WB_wire;
end
endmodule
