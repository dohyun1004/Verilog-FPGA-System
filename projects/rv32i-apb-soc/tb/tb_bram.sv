`timescale 1ns / 1ps
// Two copies of CPU + APB, one with apb_data_mem and one with apb_data_mem_bram.
// Both run soc_test.mem and must behave the same on every clock.
module bram_test_soc #(parameter BRAM = 0) (input logic clk, input logic rst_n);
    logic [31:0] instr, instr_addr, addr, wdata, rdata, PADDR, PWDATA, PRDATA0;
    logic [2:0] itype;
    logic [5:0] PSELx, PREADY;
    logic wreq, rreq, READY, PENABLE, PWRITE;

    assign PREADY[5:1] = 5'd0;
    instruction_mem U_ROM (.*);
    rv32i_cpu U_CPU (.*);
    apb_requester U_REQ (.*, .PCLK(clk), .PRESETn(rst_n),
        .PRDATA1(32'd0), .PRDATA2(32'd0), .PRDATA3(32'd0), .PRDATA4(32'd0), .PRDATA5(32'd0));
    generate
        if (BRAM) apb_data_mem_bram U_MEM (.*, .PCLK(clk), .PADDR(PADDR[23:0]), .PSEL(PSELx[0]), .PREADY(PREADY[0]), .PRDATA(PRDATA0));
        else      apb_data_mem      U_MEM (.*, .PCLK(clk), .PADDR(PADDR[23:0]), .PSEL(PSELx[0]), .PREADY(PREADY[0]), .PRDATA(PRDATA0));
    endgenerate
endmodule

module tb_bram;
    logic clk = 0, rst_n = 0;
    always #5 clk = ~clk;

    bram_test_soc #(0) A (.*);
    bram_test_soc #(1) B (.*);

    int clocks = 0, reads = 0, writes = 0, regs = 0, fail = 0;
    always @(negedge clk) if (rst_n) begin
        #4 clocks++;
        if (A.instr_addr !== B.instr_addr || A.U_CPU.U_RV32I_CONTROL_UNIT.c_state !== B.U_CPU.U_RV32I_CONTROL_UNIT.c_state
            || A.READY !== B.READY || A.U_CPU.rf_we !== B.U_CPU.rf_we) fail++;
        if (A.U_CPU.rf_we) begin
            regs++;
            if (A.U_CPU.U_RV32I_DATAPATH.wb_mux !== B.U_CPU.U_RV32I_DATAPATH.wb_mux) fail++;
        end
        if (A.PENABLE && A.READY) begin
            if (A.PWRITE) writes++;
            else begin
                reads++;
                $display("read  %h : %h / %h", A.PADDR, A.rdata, B.rdata);
                if (A.rdata !== B.rdata) fail++;
            end
        end
    end
    initial begin
        #17 rst_n = 1;
        #3500;
        if (reads != 5 || writes != 3) fail++;
        $display("%s : %0d clocks, %0d reads, %0d writes, %0d register writes, %0d mismatches",
            fail ? "FAIL" : "PASS", clocks, reads, writes, regs, fail);
        $finish;
    end
endmodule
