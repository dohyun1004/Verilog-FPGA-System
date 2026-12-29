`timescale 1ns / 1ps

import rv32i_pkg::*;

module rv32i_datapath (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] instr,
    input  logic        pc_en,
    input  logic        rf_we,
    input  logic        branch,
    input  logic        jal,
    input  logic        jalr,
    input  logic        alusrc,
    input  logic [ 3:0] alu_control,
    input  logic [ 2:0] wbsrc,
	output logic [31:0] pc,
	// APB BUS SIGNAL
    input  logic [31:0] rdata,
    output logic [31:0] addr,
    output logic [31:0] wdata
    
);
    logic [31:0] RD1, RD2, alu_result, imm_ext, alusrc_mux, wb_mux;

    logic [31:0] pc_imm, pc_4;
    logic b_taken;

    // instr comes from IR, PC is updated at the end of EXECUTE.
    register_file U_REG_FILE (
        .clk(clk),
        .rf_we(rf_we),
        .RA1(instr[19:15]),
        .RA2(instr[24:20]),
        .WA(instr[11:7]),
        .WD(wb_mux),
        .RD1(RD1),
        .RD2(RD2)
    );

    imm_extends U_IMM_EXT (
        .instr  (instr),
        .imm_ext(imm_ext)
    );

	logic [31:0] decrd1, decrd2, decimm_ext;

    dec_exe_register U_DEC_EXE_REG (
    .clk(clk),
    .rst_n(rst_n),
	.RD1_in(RD1),
    .RD2_in(RD2),
    .imm_in(imm_ext),
    .RD1_out(decrd1),
    .RD2_out(decrd2),
    .imm_out(decimm_ext)
);


    mux_2x1 U_ALUSRC_MUX (
        .sel(alusrc),
        .in0(decrd2),
        .in1(decimm_ext),
        .mux_out(alusrc_mux)
    );

    alu U_ALU (
        .in1       (decrd1),
        .in2       (alusrc_mux),
        .alu_control  (alu_control),
        .b_taken   (b_taken),
        .alu_result(alu_result)
    );

	logic [31:0] exealu, exerd2;
	assign wdata = exerd2;

    assign addr  = exealu;

exe_mem_register U_EXE_MEM_REG(
    .clk(clk),
    .rst_n(rst_n),
    .alu_in(alu_result),
    .RD2_in(decrd2),
    .alu_out(exealu),
    .RD2_out(exerd2)
);

	logic [31:0] memwb;

	mem_wb_register U_MEM_WB_REG (
    .clk(clk),
    .rst_n(rst_n),
    .drdata_in(rdata),
    .drdata_out(memwb)
);


    mux_wb U_WB_MUX (
        .sel    (wbsrc),
        .in0    (alu_result),
        .in1    (memwb),
        .in2    (decimm_ext),
        .in3    (pc_imm),
        .in4    (pc_4),
        .mux_out(wb_mux)
    );


    program_counter U_PC (
        .clk(clk),
        .rst_n(rst_n),
        .enable(pc_en),
        .rd1(decrd1),
        .imm_ext(decimm_ext),
        .b_taken(b_taken),
        .branch(branch),
        .jal(jal),
        .jalr(jalr),
        .pc(pc),
        .pc_imm(pc_imm),
        .pc_4(pc_4)
    );

endmodule

module register_file (
    input  logic        clk,
    input  logic        rf_we,
    input  logic [ 4:0] RA1,
    input  logic [ 4:0] RA2,
    input  logic [ 4:0] WA,
    input  logic [31:0] WD,
    output logic [31:0] RD1,
    output logic [31:0] RD2
);

    logic [31:0] register_file[1:31];


    always @(posedge clk) begin
        if (rf_we && WA) begin
            register_file[WA] <= WD;
        end
    end

    assign RD1 = (!RA1) ? 32'd0 : register_file[RA1];
    assign RD2 = (!RA2) ? 32'd0 : register_file[RA2];

endmodule

module alu (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    input  logic [ 3:0] alu_control,
    output logic        b_taken,
    output logic [31:0] alu_result
);

    always_comb begin
        alu_result = 32'd0;
        case (alu_control)
            ADD: begin
                alu_result = in1 + in2;
            end
            SUB: begin
                alu_result = in1 - in2;
            end
            XOR: begin
                alu_result = in1 ^ in2;
            end
            OR: begin
                alu_result = in1 | in2;
            end
            AND: begin
                alu_result = in1 & in2;
            end
            SLL: begin
                alu_result = in1 << in2[4:0];
            end
            SRL: begin
                alu_result = in1 >> in2[4:0];
            end
            SRA: begin
                alu_result = $signed(in1) >>> in2[4:0];
            end
            SLT: begin
                alu_result = ($signed(in1) < $signed(in2)) ? 1 : 0;
            end
            SLTU: begin
                alu_result = (in1 < in2) ? 1 : 0;
            end
        endcase
    end

    always_comb begin
        b_taken = 1'b0;
        case (alu_control[2:0])
            BEQ:  if (in1 == in2) b_taken = 1'b1;
 else b_taken = 1'b0;
            BNE:  if (in1 != in2) b_taken = 1'b1;
 else b_taken = 1'b0;
            BLT:  if ($signed(in1) < $signed(in2)) b_taken = 1'b1;
 else b_taken = 1'b0;
            BLTU: if (in1 < in2) b_taken = 1'b1;
 else b_taken = 1'b0;
            BGE:  if ($signed(in1) >= $signed(in2)) b_taken = 1'b1;
 else b_taken = 1'b0;
            BGEU: if (in1 >= in2) b_taken = 1'b1;
 else b_taken = 1'b0;

        endcase
    end

endmodule

module imm_extends (
    input  logic [31:0] instr,
    output logic [31:0] imm_ext
);

    always_comb begin
        imm_ext = 32'd0;
        case (instr[6:0])
            OP_STYPE: begin
                imm_ext = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            end
            OP_ITYPE, OP_ILTYPE: begin
                imm_ext = {{20{instr[31]}}, instr[31:20]};
            end
            OP_BTYPE: begin
                imm_ext = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
            end
            OP_ULTYPE, OP_UATYPE: begin
                imm_ext = instr[31:12] << 12;
            end
            OP_JTYPE: begin
                imm_ext = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};
            end
            OP_JLTYPE: begin
                imm_ext = {{20{instr[31]}}, instr[31:20]};
            end
        endcase
    end

endmodule

module mux_2x1 (
    input  logic        sel,
    input  logic [31:0] in0,
    input  logic [31:0] in1,
    output logic [31:0] mux_out
);
    assign mux_out = sel ? in1 : in0;

endmodule

module mux_wb (
    input  logic [ 2:0] sel,
    input  logic [31:0] in0,
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    input  logic [31:0] in3,
    input  logic [31:0] in4,
    output logic [31:0] mux_out
);

    always_comb begin
        mux_out = 32'd0;
        case (sel)
            3'b000: mux_out = in0;
            3'b001: mux_out = in1;
            3'b010: mux_out = in2;
            3'b011: mux_out = in3;
            3'b100: mux_out = in4;
        endcase
    end

endmodule

module program_counter (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        enable,
    input  logic [31:0] rd1,
    input  logic [31:0] imm_ext,
    input  logic        b_taken,
    input  logic        branch,
    input  logic        jal,
    input  logic        jalr,
    output logic [31:0] pc,
    output logic [31:0] pc_imm,
    output logic [31:0] pc_4
);

    logic [31:0] pc_next, pc_jalr;



    pc_alu U_PC_ALU_4 (
        .in1(pc),
        .in2(32'd4),
        .pc_result(pc_4)
    );

    mux_2x1 U_PC_JALR_MUX (
        .sel(jalr),
        .in0(pc),
        .in1(rd1),
        .mux_out(pc_jalr)
    );

    pc_alu U_PC_ALU_IMM (
        .in1(pc_jalr),
        .in2(imm_ext),
        .pc_result(pc_imm)
    );

    mux_2x1 U_PC_SRC_MUX (
        .sel((b_taken && branch) || jal || jalr),
        .in0(pc_4),
        .in1(pc_imm),
        .mux_out(pc_next)
    );

    register_pc U_PC (
        .clk  (clk),
        .rst_n  (rst_n),
        .enable(enable),
        .pc_d (pc_next),
        .pc_q (pc)
    );

endmodule

module register_pc (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        enable,
    input  logic [31:0] pc_d,
    output logic [31:0] pc_q
);

    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            pc_q <= 32'd0;
        end else if (enable) begin
            pc_q <= pc_d;
        end
    end

endmodule

module pc_alu (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    output logic [31:0] pc_result
);

    assign pc_result = in1 + in2;

endmodule

module dec_exe_register (
    input logic clk,
    input logic rst_n,
    input logic [31:0] RD1_in,
    input logic [31:0] RD2_in,
    input logic [31:0] imm_in,
    output logic [31:0] RD1_out,
    output logic [31:0] RD2_out,
    output logic [31:0] imm_out
);

    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            RD1_out <= 32'd0;
			RD2_out <= 32'd0;
			imm_out <= 32'd0;
        end else begin
            RD1_out <= RD1_in;
			RD2_out <= RD2_in;
			imm_out <= imm_in;
        end
    end


endmodule

module exe_mem_register (
    input logic clk,
    input logic rst_n,
    input logic [31:0] alu_in,
    input logic [31:0] RD2_in,
    output logic [31:0] alu_out,
    output logic [31:0] RD2_out
);
	always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            alu_out <= 32'd0;
			RD2_out <= 32'd0;
        end else begin
            alu_out <= alu_in;
			RD2_out <= RD2_in;
        end
    end


endmodule

module mem_wb_register (
    input logic clk,
    input logic rst_n,
    input logic [31:0] drdata_in,
    output logic [31:0] drdata_out
);
	
	always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
			drdata_out <= 32'd0;
        end else begin
            drdata_out <= drdata_in;
        end
    end


endmodule
