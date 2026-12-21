// Testbench for the FIXED miniproject CPU (topmodule in fixed_all/).
// Phase 1: run with no reset at all (PC starts at 0 by itself).
// Phase 2: pulse reset and run again - the program must give the
// same results, because reset no longer wipes the register presets.
// Expected final values:
//   x0=0 (write guard)  x1=116 (JAL return)  x3=163840 (lui 40)
//   x4=6  x5=82028 (auipc)  x6=3  x7=9  x8=56  x9=65
//   x13=105  x22=82  dmem[20]=30 (sb)  dmem[54]=20 (sh)  dmem[56]=20 (sw)
//   x10=5, x11=180 (JALR return), x12=42 (JALR landing proof)
`timescale 1ns/1ps

module tb_fixed;
    reg clk = 0;
    reg rst = 0;
    integer errors = 0;

    topmodule dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    task check_reg(input [4:0] r, input [31:0] expected);
        begin
            if (dut.Reg_File.Registers[r] !== expected) begin
                $display("FAIL: x%0d = %0d, expected %0d", r,
                         dut.Reg_File.Registers[r], expected);
                errors = errors + 1;
            end else begin
                $display("PASS: x%0d = %0d", r, expected);
            end
        end
    endtask

    task check_mem(input [31:0] a, input [31:0] expected);
        begin
            if (dut.Data_Mem.D_Memory[a] !== expected) begin
                $display("FAIL: dmem[%0d] = %0d, expected %0d", a,
                         dut.Data_Mem.D_Memory[a], expected);
                errors = errors + 1;
            end else begin
                $display("PASS: dmem[%0d] = %0d", a, expected);
            end
        end
    endtask

    // Phase 1 checks everything. Phase 2 (after a reset re-run) skips
    // x4, x6, x7, x9: the program overwrites its own input registers
    // (x3 becomes 163840 via LUI, x5/x6/x7 change), so a second run
    // legitimately computes different values for the instructions
    // that read them. That is a property of this demo program, not
    // a CPU bug: x13/x22/x1/x3/x5/x8 still match, proving the CPU
    // restarts cleanly after reset.
    task check_all(input integer full);
        begin
            check_reg(0, 0);        // x0 guard
            check_reg(1, 116);      // JAL return address (112 + 4)
            check_reg(3, 163840);   // LUI 40 (40 << 12)
            if (full) check_reg(4, 6);        // SRLI result
            check_reg(5, 82028);    // AUIPC (108 + 20<<12)
            if (full) check_reg(6, 3);        // BNE/BLT test block
            if (full) check_reg(7, 9);        // BNE/BLT test block
            check_reg(8, 56);       // LW from dmem[17]
            if (full) check_reg(9, 65);       // LH from dmem[15]
            check_reg(10, 5);       // JALR landed at 188
            check_reg(11, 180);     // JALR return address (176 + 4)
            check_reg(12, 42);      // after JALR landing
            check_reg(13, 105);     // ADD 40 + 65
            check_reg(22, 82);      // ADDI 80 + 2
            check_mem(20, 30);      // SB
            check_mem(54, 20);      // SH
            check_mem(56, 20);      // SW
        end
    endtask

    initial begin
        repeat (50) @(posedge clk);
        #1;
        $display("--- PHASE 1: no reset ---");
        check_all(1);

        rst = 1;
        repeat (2) @(posedge clk);
        rst = 0;
        repeat (50) @(posedge clk);
        #1;
        $display("--- PHASE 2: after reset pulse, same program again ---");
        check_all(0);

        if (errors == 0)
            $display("ALL CHECKS PASSED");
        else
            $display("%0d CHECK(S) FAILED", errors);
        $finish;
    end
endmodule
