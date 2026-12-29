`timescale 1ns / 1ps

import rv32i_pkg::*;

module data_memory (
    input  logic        clk,
    input  logic        dwe,
    input  logic [ 2:0] itype,
    input  logic [31:0] daddr,
    input  logic [31:0] dwdata,
    output logic [31:0] drdata
);

    logic [7:0] data_ram[0:255];

    always_ff @(posedge clk) begin
        if (dwe) begin
            case (itype)
                SW: begin
                    data_ram[daddr[7:0]]      <= dwdata[7:0];
                    data_ram[daddr[7:0]+8'd1] <= dwdata[15:8];
                    data_ram[daddr[7:0]+8'd2] <= dwdata[23:16];
                    data_ram[daddr[7:0]+8'd3] <= dwdata[31:24];
                end
                SH: begin
                    data_ram[daddr[7:0]]      <= dwdata[7:0];
                    data_ram[daddr[7:0]+8'd1] <= dwdata[15:8];
                end
                SB: begin
                    data_ram[daddr[7:0]] <= dwdata[7:0];
                end
            endcase
        end
    end

    always_comb begin
        drdata = 32'h0;
        case (itype)
            LB:
            drdata = {
                {24{data_ram[daddr][7]}},
                data_ram[daddr]
            };
            LH:
            drdata = {
                {16{data_ram[daddr+1][7]}},
                data_ram[daddr+1],
                data_ram[daddr]
            };
            LW:
            drdata = {
                data_ram[daddr+3],
                data_ram[daddr+2],
                data_ram[daddr+1],
                data_ram[daddr]
            };
            LBU:
            drdata = {
                24'b0,
                data_ram[daddr]
            };
            LHU:
            drdata = {
                16'b0,
                data_ram[daddr+1],
                data_ram[daddr]
            };
        endcase
    end

endmodule
