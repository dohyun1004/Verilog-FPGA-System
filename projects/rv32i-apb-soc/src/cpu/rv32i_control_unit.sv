`timescale 1ns / 1ps

import rv32i_pkg::*;

module rv32i_control_unit (
    input  logic       clk,
    input  logic       rst_n,
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
	input  logic       READY,
    output logic       pc_en,
    output logic       ir_en,
    output logic       rf_we,
    output logic       branch,
    output logic       jal,
    output logic       jalr,
    output logic       alusrc,
    output logic [3:0] alu_control,
    output logic [2:0] wbsrc,
    output logic [2:0] itype,
    output logic       wreq,
	output logic	   rreq
);

    typedef enum logic [2:0] {
        FETCH, DECODE, EXECUTE, MEM, WB
    } state_e;

    state_e c_state, n_state;
    opcode_e opcode_dbg;
    assign opcode_dbg = opcode_e'(opcode);

    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) c_state <= FETCH;
        else     c_state <= n_state;
    end

    always_comb begin
        n_state = FETCH;
        case (c_state)
            FETCH:  n_state = DECODE;
            DECODE: n_state = EXECUTE;
            EXECUTE: begin
                if (opcode == OP_STYPE || opcode == OP_ILTYPE)
                    n_state = MEM;
            end
            MEM: begin
                if (!READY) n_state = MEM;
                else if (opcode == OP_ILTYPE) n_state = WB;
                else n_state = FETCH;
            end
            WB:      n_state = FETCH;
            default: n_state = FETCH;
        endcase
    end

    always_comb begin
        pc_en    = 1'b0;
        ir_en    = 1'b0;
        rf_we    = 1'b0;
        branch   = 1'b0;
        jal      = 1'b0;
        jalr     = 1'b0;
        wbsrc    = 3'b000;
        itype    = 3'b000;
        //dwe      = 1'b0;
		wreq = 1'b0;
		rreq = 1'b0;
        case (c_state)
            FETCH: ir_en = 1'b1;  // IR <= ROM[PC]
            DECODE: begin
                // Read operands and extend the immediate.
            end
            EXECUTE: begin
                pc_en = 1'b1;  // PC <= next PC
                case (opcode)
                    OP_RTYPE: begin
                        rf_we    = 1'b1;
                    end
                    OP_ITYPE: begin
                        rf_we  = 1'b1;
                    end
                    OP_STYPE, OP_ILTYPE: begin
                        // Calculate the byte address before MEM.
                        itype    = funct3;
                    end
                    OP_BTYPE: begin
                        branch   = 1'b1;
                    end
                    OP_ULTYPE: begin
                        rf_we = 1'b1;
                        wbsrc = 3'b010;
                    end
                    OP_UATYPE: begin
                        rf_we = 1'b1;
                        wbsrc = 3'b011;
                    end
                    OP_JTYPE: begin
                        rf_we = 1'b1;
                        jal   = 1'b1;
                        wbsrc = 3'b100;
                    end
                    OP_JLTYPE: begin
                        rf_we = 1'b1;
                        jalr  = 1'b1;
                        wbsrc = 3'b100;
                    end
                    default: begin end
                endcase
            end
            MEM: begin
                // Keep the effective address valid until the transfer completes.
                itype  = funct3;
                if (!READY) begin
                    if (opcode == OP_STYPE) wreq = 1'b1;
                    else rreq = 1'b1;
                end
            end
            WB: begin
                // Only loads reach WB.
                rf_we = 1'b1;
                wbsrc = 3'b001;
                itype = funct3;
            end
            default: begin end
        endcase
    end

    // ALU control is decoded in DECODE and held until the instruction ends
    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            alusrc      <= 1'b0;
            alu_control <= ADD;
        end else if (c_state == DECODE) begin
            alusrc      <= (opcode == OP_ITYPE || opcode == OP_STYPE || opcode == OP_ILTYPE);
            alu_control <= ADD;
            case (opcode)
                OP_RTYPE: alu_control <= {funct7[5], funct3};
                OP_ITYPE: alu_control <= {(funct3 == 3'b101) & funct7[5], funct3};
                OP_BTYPE: alu_control <= {1'b0, funct3};
                default: ;
            endcase
        end
    end

endmodule
