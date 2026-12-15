
`timescale 1ns / 1ps

module data_mem #(
    parameter DEPTH = 256
) (
    input  logic        clk,
    input  logic        dwe,
    input  logic [ 2:0] itype,
    input  logic [31:0] daddr,
    input  logic [31:0] dwdata,
    output logic [31:0] drdata
);

    logic [7:0] data_ram [0:(DEPTH-1)];

    // Store
    always_ff @(posedge clk) begin
        if (dwe) begin
            case (itype)
                3'b000: begin  // SB
                    data_ram[daddr] <= dwdata[7:0];
                end

                3'b001: begin  // SH
                    data_ram[daddr + 1] <= dwdata[15:8];
                    data_ram[daddr]     <= dwdata[7:0];
                end

                3'b010: begin  // SW
                    data_ram[daddr + 3] <= dwdata[31:24];
                    data_ram[daddr + 2] <= dwdata[23:16];
                    data_ram[daddr + 1] <= dwdata[15:8];
                    data_ram[daddr]     <= dwdata[7:0];
                end
            endcase
        end
    end

    // Load
    always_comb begin
        case (itype)
            3'b000: begin  // LB
                drdata = {{24{data_ram[daddr][7]}}, data_ram[daddr]};
            end

            3'b001: begin  // LH
                drdata = {
                    {16{data_ram[daddr + 1][7]}},
                    data_ram[daddr + 1],
                    data_ram[daddr]
                };
            end

            3'b010: begin  // LW
                drdata = {
                    data_ram[daddr + 3],
                    data_ram[daddr + 2],
                    data_ram[daddr + 1],
                    data_ram[daddr]
                };
            end

            3'b100: begin  // LBU
                drdata = {24'd0, data_ram[daddr]};
            end

            3'b101: begin  // LHU
                drdata = {
                    16'd0,
                    data_ram[daddr + 1],
                    data_ram[daddr]
                };
            end

            default: drdata = 32'd0;
        endcase
    end

endmodule


module data_sram #(
    parameter DEPTH = 256
) (
    input  logic        clk,
    input  logic        dwe,
    input  logic [31:0] daddr,
    input  logic [31:0] dwdata,
    output logic [31:0] drdata
);

    logic [31:0] data_ram [0:(DEPTH-1)];

    always_ff @(posedge clk) begin
        if (dwe) begin
            data_ram[daddr] <= dwdata;
        end
    end

    assign drdata = data_ram[daddr];

endmodule

