`timescale 1ns / 1ps
import rv32i_pkg::*;

module rv32i_datapath (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] instr,
    input  logic        rf_we,
    input  logic        branch,
    input  logic        jal,
    input  logic        jalr,
    input  logic        alusrc,
    input  logic [ 3:0] alu_control,
    input  logic [ 2:0] wbsrc,
    input  logic [31:0] drdata,
    output logic [31:0] daddr,
    output logic [31:0] dwdata,
    output logic [31:0] pc
);
    logic [31:0] RD1, RD2;
    logic [31:0] alu_result,imm_ext, alusrc_mux,wb_mux;
    logic [31:0] pc_imm,pc_4;
    logic        b_taken;
  
    // datapath to data memory
    assign daddr = alu_result;
    assign dwdata = RD2;

    register_file U_REG_FILE (
        .clk  (clk),
        .rst  (rst),
        .rf_we(rf_we),         // Register file write enable
        .RA1  (instr[19:15]),  // Register Source1 Address : RS1
        .RA2  (instr[24:20]),  // Register Source2 address : RS2
        .WA   (instr[11:7]),   // Register Destination Address : RD
        .WD   (wb_mux),    // write back data from alu
        .RD1  (RD1),           // output RS1 data
        .RD2  (RD2)            // output RS2 data
    );
    imm_extends U_IMM_EXT (
        .instr  (instr),
        .imm_ext(imm_ext)
    );
    mux_2x1 U_ALUSRC_MUX (
        .sel    (alusrc),
        .in0    (RD2),
        .in1    (imm_ext),
        .mux_out(alusrc_mux)
    );
    alu U_ALU (
        .in1        (RD1),
        .in2        (alusrc_mux),
        .alu_control(alu_control),
        .b_taken    (b_taken),
        .alu_result (alu_result)
    );

    mux_wb U_WB_MUX (
        .sel    (wbsrc),
        .in0    (alu_result),
        .in1    (drdata),
        .in2    (imm_ext),   // LUI
        .in3    (pc_imm),    // AUIPC
	.in4    (pc_4),      // JAL/JALR
        .mux_out(wb_mux)
    );
    program_counter U_PC (
        .clk    (clk),
        .rst    (rst),
        .b_taken(b_taken),  //compare result from ALU
        .branch (branch),   // B-type from control unit
	.jal    (jal),     
	.jalr   (jalr),
        .imm_ext(imm_ext),  // from imm_ext
	.rd1    (RD1),      // from RS1:RD1
        .pc_imm (pc_imm),   // to WB AUIPC, PC + IMM
	.pc_4   (pc_4),     // to WB AUIPC, PC + IMM
        .pc     (pc)        // program counter
        
    );

endmodule

module register_file (
    input  logic        clk,
    input  logic        rst,
    input  logic        rf_we,  // Register file write enable
    input  logic [ 4:0] RA1,    // Register Source1 Address : RS1
    input  logic [ 4:0] RA2,    // Register Source2 address : RS2
    input  logic [ 4:0] WA,     // Register Destination Address : RD
    input  logic [31:0] WD,
    output logic [31:0] RD1,    // output RS1 data
    output logic [31:0] RD2     // output RS2 data
);
    logic [31:0] register_file[1:31];

    // to Initial for testbench
    // init register x1~x31 : write 1~31
    `ifdef SIM_DEBUG // for simulation
        `ifdef VIVADO
            integer i;
            initial begin
                for (i = 1; i < 32; i = i + 1) begin
                    register_file[i] = i;
                end
            end
        `endif
    `endif
    always_ff @(posedge clk) begin
        `ifdef SIM_DEBUG
          `ifdef VCS
            if (rst) begin
                for (int i = 1; i < 32; i++) begin
                    register_file[i] <= i;
                end
            end
            else
        `endif
       `endif
        if (rf_we) begin
            if (WA != 0)
                register_file[WA] <= WD;  // RD
            end
    end

    // output combinational
    assign RD1 = (RA1 == 0) ? 32'd0 : register_file[RA1];  // RS1
    assign RD2 = (RA2 == 0) ? 32'd0 : register_file[RA2];  // RS2
endmodule

module alu (
    input  logic [31:0] in1,   // RS1
    input  logic [31:0] in2,   // RS2
    input  logic [ 3:0] alu_control,
    output logic        b_taken,
    output logic [31:0] alu_result
);

    always_comb begin
        alu_result = 32'd0;
        case (alu_control)
            // funct7[5],funct3
            // 1bit , 3bit
            ADD: begin  // ADD
                alu_result = in1 + in2;
            end
            SUB: begin  // SUB
                alu_result = in1 - in2;
            end
            XOR: begin  // XOR
                alu_result = in1 ^ in2;
            end
            OR: begin  // OR
                alu_result = in1 | in2;
            end
            AND: begin  // AND
                alu_result = in1 & in2;
            end
            SLL: begin  // shift left logical
                alu_result = in1 << in2[4:0];
            end
            SRL: begin  // shift right logical
                alu_result = in1 >> in2[4:0];
            end
            SRA: begin  // shift right arithmatic
                alu_result = $signed(in1) >>> in2[4:0];
            end
            SLT: begin  // set less than
                alu_result = ($signed(in1) < $signed(in2)) ? 1 : 0;
            end
            SLTU: begin  // set less than (unsigned)
                alu_result = (in1 < in2) ? 1 : 0;
            end
        endcase
    end

    always_comb begin
        b_taken = 1'b0;  // 1: true. 0 : false
        case(alu_control[2:0]) // reference funct3
            BEQ: begin // equal
                if(in1 == in2) b_taken = 1'b1;
                else b_taken = 1'b0;
            end
            BNE: begin // not equal
                if(in1 != in2) b_taken = 1'b1;
                else b_taken = 1'b0;
            end
            BLT: begin // signed compare
                if($signed(in1) < $signed(in2)) b_taken = 1'b1;
                else b_taken = 1'b0;
            end
            BLTU: begin // unsigned compare
                if(in1 < in2) b_taken = 1'b1;
                else b_taken = 1'b0;
            end
            BGE: begin // great equal, signed compare
                if($signed(in1) >= $signed(in2)) b_taken = 1'b1;
                else b_taken = 1'b0;
            end
            BGEU: begin //great equal , unsigned compare
                if(in1 >= in2) b_taken = 1'b1;
                else b_taken = 1'b0;
            end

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
            OP_ILTYPE, OP_ITYPE, OP_JLTYPE: begin
                imm_ext = {{20{instr[31]}}, instr[31:20]};
            end
            OP_BTYPE: begin
                           // 20 bit, 1bit, 6bit, 4bit, 1bit
                imm_ext = {{20{instr[31]}},instr[7], instr[30:25], instr[11:8], 1'b0};
	    end
            OP_ULTYPE,OP_UATYPE: begin  // LUI,
                imm_ext = {{instr[31:12]},12'b0};
            end
            OP_JTYPE: begin
                           // 20 bit, 1bit, 6bit, 4bit, 1bit
                imm_ext = {{12{instr[31]}},instr[19:12], instr[20], instr[30:21], 1'b0};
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

assign mux_out = (sel) ? in1 : in0;

endmodule
module mux_wb (
    input  logic [ 2:0]  sel,
    input  logic [31:0] in0,  // ALU result
    input  logic [31:0] in1,  // from data memory
    input  logic [31:0] in2,  // LUI
    input  logic [31:0] in3,  // AUIPC
    input  logic [31:0] in4,
    output logic [31:0] mux_out
);
   
    always_comb begin
        mux_out = 32'd0;
        case(sel)
             3'b000: mux_out = in0;  // ALU result
             3'b001: mux_out = in1;  // Data memory
             3'b010: mux_out = in2;  // LUI
             3'b011: mux_out = in3;  // AUIPC
             3'b100: mux_out = in4; 
        endcase
    end
endmodule


// program counter logic
module program_counter (
    input  logic        clk,
    input  logic        rst,
    input  logic        b_taken,  // compare result from ALU
    input  logic        branch,   // B-type from control unit
    input  logic [31:0] imm_ext,  // from  imm_ext
    input  logic [31:0] rd1,      // from RS1 : RD1
    input  logic        jal,
    input  logic        jalr,
    output logic [31:0] pc_imm,   // to WB AUIPC, PC + IMM
    output logic [31:0] pc_4,     // to WB JAL/JALR
    output logic [31:0] pc
);
    logic [31:0] pc_next, pc_jalr;
    mux_2x1 U_PC_JALR__MUX(
        .sel    (jalr),
        .in0    (pc),
        .in1    (rd1),
        .mux_out(pc_jalr)
    );

    pc_alu U_PC_ALU_IMM (
        .in1      (pc_jalr),
        .in2      (imm_ext),
        .pc_result(pc_imm)
    );
    pc_alu U_PC_ALU_4 (
        .in1      (pc),
        .in2      (32'd4),
        .pc_result(pc_4)
    );
    mux_2x1 U_PC_SRC_MUX(
        .sel    (jal|(b_taken & branch)),
        .in0    (pc_4),
        .in1    (pc_imm),
        .mux_out(pc_next)
    );
    register_pc U_PC (
        .clk (clk),
        .rst (rst),
        .pc_d(pc_next),     // next pc
        .pc_q(pc)           // current pc
    );

endmodule


module register_pc (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] pc_d,  // next pc
    output logic [31:0] pc_q   // current pc
);

    always_ff @(posedge clk, posedge rst) begin
        if (rst) pc_q <= 32'd0;
        else pc_q <= pc_d;
    end
endmodule


module pc_alu (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    output logic [31:0] pc_result
);
    assign pc_result = in1 + in2;
endmodule

