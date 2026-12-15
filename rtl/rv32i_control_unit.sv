`timescale 1ns / 1ps
module rv32i_control_unit
    import rv32i_pkg::*;
(
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
    output logic       rf_we,        // register file write enable
    output logic       branch,       // B-type control to DataPath
    output logic       jal,          // JAL (jump and link)
    output logic       jalr,         // JALR(jump and Link Register)
    output logic       alusrc,       // control to alu source2 mux 
    output logic [3:0] alu_control,  // alu control
    output logic [2:0] wbsrc,        // to wb mux at datapath
    output logic [2:0] itype,        // data memory command for Stype, Ltype
    output logic       dwe           // data memory write enable
);

`ifdef SIGNAL_DEBUG
    opcode_e opcode_dbg;
    rtype_e  rtype_dbg;
    stype_e  stype_dbg;
    iltype_e iltype_dbg;
    btype_e  btype_dbg;
    assign opcode_dbg = opcode_e'(opcode);
    assign rtype_dbg  = rtype_e'(alu_control);
    assign stype_dbg  = stype_e'(funct3);
    assign iltype_dbg = iltype_e'(funct3);
    assign btype_dbg  = btype_e'(funct3);
`endif

    always_comb begin
        rf_we       = 1'b0;
        branch      = 1'b0;
        jal         = 1'b0;
        jalr        = 1'b0;
        alusrc      = 1'b0;
        alu_control = 4'b0_000;  // default : funct7[5],funct3 : ADD
        wbsrc       = 3'b000;
        itype       = 3'b000;
        dwe         = 1'b0;
        case (opcode)
            OP_RTYPE: begin  // R-type
                rf_we       = 1'b1;
                branch      = 1'b0;
                alusrc      = 1'b0;
                jal         = 1'b0;
                jalr        = 1'b0;
                alu_control = {funct7[5], funct3};
                wbsrc       = 3'b000;
                itype       = 3'b000;
                dwe         = 1'b0;  // rtype
            end
            OP_STYPE: begin  // S-type
                rf_we       = 1'b0;
                branch      = 1'b0;
                jal         = 1'b0;
                jalr        = 1'b0;
                alusrc      = 1'b1;
                alu_control = ADD;
                wbsrc       = 3'b000;
                itype       = funct3;  // SB, SH, SW
                dwe         = 1'b1;  // Store type
            end
            OP_ILTYPE: begin  // IL-type
                rf_we       = 1'b1;
                branch      = 1'b0;
                jal         = 1'b0;
                jalr        = 1'b0;
                alusrc      = 1'b1;
                alu_control = ADD;
                wbsrc       = 3'b001;
                itype       = funct3;  // LB, LBU, LH, LHU, LW
                dwe         = 1'b0;  // Load type
            end
            OP_ITYPE: begin  // I-type
                rf_we       = 1'b1;
                branch      = 1'b0;
                jal         = 1'b0;
                jalr        = 1'b0;
                alusrc      = 1'b1; //select imm ext
                if(funct3 != 3'b101) alu_control = {1'b0, funct3};
                else alu_control = {funct7[5], funct3};   // SRA
                wbsrc       = 3'b000;
                itype       = funct3;  // i type
                dwe         = 1'b0;    
            end
            OP_BTYPE: begin  // B-type
                rf_we       = 1'b0;
                branch      = 1'b1;         // b -type : true
                jal         = 1'b0;
                jalr        = 1'b0;
                alusrc      = 1'b0; 
                alu_control = {1'b0, funct3};
                wbsrc       = 3'b000;
                itype       = 3'b000;  
                dwe         = 1'b0;    
            end
            OP_ULTYPE, OP_UATYPE: begin  // B-type
                 rf_we       = 1'b1;
                 branch      = 1'b0;
                 jal         = 1'b0;
                 jalr        = 1'b0;
                 alusrc      = 1'b0; 
                 alu_control = ADD;
                 if(opcode == OP_ULTYPE)
                   wbsrc     = 3'b010;
                 else 
                 wbsrc       = 3'b011;
                 itype       = 3'b000;
                 dwe         = 1'b0;   
             end
            OP_JTYPE, OP_JLTYPE: begin  // B-type
                 rf_we       = 1'b1;
                 branch      = 1'b0;
                 jal         = 1'b1;
                 if(opcode == OP_JLTYPE) jalr  = 1'b1;                 
                 else                    jalr  = 1'b0;
                 alusrc      = 1'b0;                  
                 alu_control = ADD;                  
                 wbsrc       = 3'b100;  // JAL ,JALR :rd : pc + 4
                 itype       = 3'b000;
                 dwe         = 1'b0;
              end
        endcase
    end

endmodule

