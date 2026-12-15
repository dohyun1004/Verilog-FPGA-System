`timescale 1ns / 1ps

module rv32i_top (
    input clk,
    input rst
);

    logic [31:0] instr, instr_addr;
    logic        dwe;
    logic [ 2:0] itype;
    logic [31:0] daddr;
    logic [31:0] dwdata;
    logic [31:0] drdata;

    rv32i_cpu U_RV32I_CPU (.*);
    instruction_mem U_INSTR_ROM (.*);
    data_mem U_DATA_MEM (.*);


endmodule

