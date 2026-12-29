`timescale 1ns / 1ps
// CPU + data_memory without APB. READY = 1 : MEM takes one clock
// Every clock is written to w.txt, check_cpu.py compares it with the expected values
module tb_cpu;
    logic clk = 0, rst_n = 0;
    logic [31:0] instr, instr_addr, rdata, wdata, addr;
    logic [2:0] itype;
    logic wreq, rreq, dwe;
    always #5 clk = ~clk;
    instruction_mem U_ROM (.instr_addr(instr_addr), .instr(instr));
    rv32i_cpu U_CPU (.*, .READY(1'b1));
    assign dwe = (U_CPU.U_RV32I_CONTROL_UNIT.c_state == 3'd3) && (U_CPU.ir[6:0] == 7'b0100011);
    data_memory U_RAM (.clk(clk), .dwe(dwe), .itype(itype), .daddr(addr), .dwdata(wdata), .drdata(rdata));
    integer f;
    initial begin f = $fopen("w.txt", "w"); #17 rst_n = 1; #3500;
        $fdisplay(f, "MEM %h %h %h", {U_RAM.data_ram[19],U_RAM.data_ram[18],U_RAM.data_ram[17],U_RAM.data_ram[16]}, {U_RAM.data_ram[21],U_RAM.data_ram[20]}, U_RAM.data_ram[24]);
        $finish; end
    always @(negedge clk) if (rst_n) begin #4;
        $fdisplay(f, "%0d %h %h %b %h %h %h %h %b %h %b %b %b %h %h %h",
            U_CPU.U_RV32I_CONTROL_UNIT.c_state, instr_addr, U_CPU.ir, U_CPU.rf_we, U_CPU.U_RV32I_DATAPATH.wb_mux,
            U_CPU.U_RV32I_DATAPATH.decrd1, U_CPU.U_RV32I_DATAPATH.decrd2, U_CPU.U_RV32I_DATAPATH.decimm_ext, U_CPU.alu_control,
            U_CPU.U_RV32I_DATAPATH.alu_result, U_CPU.U_RV32I_DATAPATH.b_taken, U_CPU.branch, dwe, addr, wdata, rdata);
    end
endmodule
