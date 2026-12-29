`timescale 1ns / 1ps

module apb_data_mem (
    input  logic        PCLK,
    input  logic [ 2:0] itype,
    // APB COMPLETER
    input logic [23:0] PADDR,
    input logic PSEL,
    input logic PENABLE,
    input logic PWRITE,
    input logic [31:0] PWDATA,
    output logic PREADY,
    output logic [31:0] PRDATA
);

    logic [7:0] data_ram[0:255];

    assign PREADY = (PSEL&PENABLE);

    always_ff @(posedge PCLK) begin
        if (PREADY&PWRITE) begin
            case (itype)
                3'b010: begin
                    data_ram[PADDR[7:0]]      <= PWDATA[7:0];
                    data_ram[PADDR[7:0]+8'd1] <= PWDATA[15:8];
                    data_ram[PADDR[7:0]+8'd2] <= PWDATA[23:16];
                    data_ram[PADDR[7:0]+8'd3] <= PWDATA[31:24];
                end
                3'b001: begin
                    data_ram[PADDR[7:0]]      <= PWDATA[7:0];
                    data_ram[PADDR[7:0]+8'd1] <= PWDATA[15:8];
                end
                3'b000: begin
                    data_ram[PADDR[7:0]] <= PWDATA[7:0];
                end
            endcase
        end
    end

    always_comb begin
        PRDATA = 32'h0;
        case (itype)
            3'b000:
            PRDATA = {
                {24{data_ram[PADDR[7:0]][7]}},
                data_ram[PADDR[7:0]]
            };
            3'b001:
            PRDATA = {
                {16{data_ram[PADDR[7:0]+1][7]}},
                data_ram[PADDR[7:0]+1],
                data_ram[PADDR[7:0]]
            };
            3'b010:
            PRDATA = {
                data_ram[PADDR[7:0]+3],
                data_ram[PADDR[7:0]+2],
                data_ram[PADDR[7:0]+1],
                data_ram[PADDR[7:0]]
            };
            3'b100: PRDATA = {24'd0, data_ram[PADDR[7:0]]};
            3'b101: PRDATA = {
                16'd0,
                data_ram[PADDR[7:0]+1],
                data_ram[PADDR[7:0]]
            };
        endcase
    end

endmodule
