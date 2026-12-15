`timescale 1ns/1ps
// New observation harness; not supplied in the original ZIP.
// Not a self-checking ISA testbench.
module tb_rv32i;
    logic clk = 1'b0;
    logic rst = 1'b1;
    integer cycles = 500;
    rv32i_top dut (.clk(clk), .rst(rst));
    always #5 clk = ~clk;

    initial begin
        if ($value$plusargs("CYCLES=%d", cycles)) begin end
        $dumpfile("sim/rv32i.vcd");
        $dumpvars(0, tb_rv32i);
        repeat (3) @(negedge clk);
        rst = 1'b0;
        repeat (cycles) begin
            @(negedge clk);
            $display("t=%0t pc=%08h instr=%08h dwe=%b addr=%08h data=%08h",
                     $time, dut.instr_addr, dut.instr,
                     dut.dwe, dut.daddr, dut.dwdata);
        end
        $display("Observation ended after %0d cycles; no PASS verdict.", cycles);
        $finish;
    end
endmodule
