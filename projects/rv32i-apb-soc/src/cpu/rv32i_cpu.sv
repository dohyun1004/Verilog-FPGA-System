`timescale 1ns / 1ps

module rv32i_cpu (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] instr,
    output logic [31:0] instr_addr,
    // output logic        dwe,

    // APB BUS SIGNAL
    input logic [31:0] rdata,
    output logic [31:0] wdata,
    output logic [31:0] addr,
    output logic [2:0] itype,
    input logic READY,
    output logic wreq,
    output logic rreq

);

    logic pc_en, ir_en, rf_we;
    logic [3:0] alu_control;
    logic alusrc;
    logic [2:0] wbsrc;
    logic branch, jal, jalr;

    // instruction register : holds the instruction from DECODE to the end
    logic [31:0] ir;

    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) ir <= 32'd0;
        else if (ir_en) ir <= instr;
    end

    rv32i_control_unit U_RV32I_CONTROL_UNIT (
        .*,
        .clk     (clk),
        .rst_n   (rst_n),
        .pc_en   (pc_en),
        .opcode  (ir[6:0]),
        .funct3  (ir[14:12]),
        .funct7  (ir[31:25]),
        .rf_we   (rf_we),
        .branch  (branch),
        .jal     (jal),
        .jalr    (jalr),
        .alusrc  (alusrc),
        .wbsrc   (wbsrc),
        .alu_control(alu_control),      // alu control
        .itype   (itype)
    );

    rv32i_datapath U_RV32I_DATAPATH (
        .*,
        .clk     (clk),
        .rst_n   (rst_n),
        .instr   (ir),
        .pc_en   (pc_en),
        .rf_we   (rf_we),
        .branch  (branch),
        .jal     (jal),
        .jalr    (jalr),
        .alusrc  (alusrc),
        .alu_control(alu_control),
        .wbsrc   (wbsrc),
        .pc      (instr_addr)
    );

endmodule
