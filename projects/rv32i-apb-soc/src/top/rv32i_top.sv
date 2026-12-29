`timescale 1ns / 1ps

module rv32i_top (
    input clk,
    input rst,

	input [7:0] GPI,
    output [7:0] GPO,
    inout  [7:0] GPIO,

    // USB-UART
    input  RX,
    output TX,

    // FND
    output [3:0] fnd_com,
    output [7:0] fnd_font
);
    logic rst_n;
    assign rst_n = ~rst;
    logic [31:0] instr, instr_addr;
    //logic dwe;
    logic [2:0] itype;
    logic [31:0] addr;
    logic [31:0] wdata;
    logic [31:0] rdata;

    logic [31:0] PADDR;
    logic [5:0] PSELx;
    logic PENABLE;
    logic PWRITE;
    logic [31:0] PWDATA;
    logic [5:0] PREADY;
    logic [31:0] PRDATA0, PRDATA1, PRDATA2, PRDATA3, PRDATA4, PRDATA5;

    logic wreq;
    logic rreq;
    logic READY;

    instruction_mem U_INSTR_ROM (
        .instr_addr(instr_addr),
        .instr(instr)
    );

    rv32i_cpu U_RV32I_CPU (
        .clk(clk),
        .rst_n(rst_n),
        .instr(instr),
        .instr_addr(instr_addr),
        .*
    );

    apb_requester U_APB_REQ (
        .*,
        .PCLK(clk),
        .PRESETn(rst_n),
        .PRDATA0(PRDATA0),
        .PRDATA1(PRDATA1),
        .PRDATA2(PRDATA2),
        .PRDATA3(PRDATA3),
        .PRDATA4(PRDATA4),
        .PRDATA5(PRDATA5)

    );

    apb_data_mem U_APB_DATA_MEM (
        .PCLK  (clk),
        .itype (itype),
        .PSEL  (PSELx[0]),
        .PREADY(PREADY[0]),
        .PADDR (PADDR[23:0]),
        .PRDATA(PRDATA0),
        .*
    );
    apb_gpo U_GPO (
        .PCLK(clk),
        .PRESETn(rst_n),
        .PSEL(PSELx[1]),
        .PREADY(PREADY[1]),
        .PRDATA(PRDATA1),
        .*
    );

    apb_gpi U_GPI (
        .PCLK(clk),
        .PRESETn(rst_n),
        .PSEL(PSELx[2]),
        .PREADY(PREADY[2]),
        .PRDATA(PRDATA2),
        .*
    );

    apb_gpio U_GPIO (
        .PCLK(clk),
        .PRESETn(rst_n),
        .PSEL(PSELx[3]),
        .PREADY(PREADY[3]),
        .PRDATA(PRDATA3),
        .*
    );

    apb_fnd U_FND (
        .PCLK(clk),
        .PRESETn(rst_n),
        .PSEL(PSELx[4]),
        .PREADY(PREADY[4]),
        .PRDATA(PRDATA4),
        .*
    );

    apb_uart #(
        .FIFO_DEPTH(16)
    ) U_UART (
        .PCLK(clk),
        .PRESETn(rst_n),
        .PSEL(PSELx[5]),
        .PREADY(PREADY[5]),
        .PRDATA(PRDATA5),
        .*
    );
endmodule
