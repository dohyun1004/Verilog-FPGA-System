`timescale 1ns / 1ps

// APB FND (4-digit 7-segment)
//   0x00 CTR (RW) : [4] mode (0: BCD, 1: ASCII), [3:0] en per digit ([0]: rightmost)
//   0x04 ODR (RW) : display data, meaning depends on mode (see fnd_controller)
module apb_fnd #(
    parameter TICK_FREQ = 2000  // digit switching frequency [Hz], PCLK = 100 MHz
) (
    input  logic        PCLK,
    input  logic        PRESETn,
    // APB COMPLETER
    input  logic [31:0] PADDR,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [31:0] PWDATA,
    output logic        PREADY,
    output logic [31:0] PRDATA,
    // FND
    output logic [ 3:0] fnd_com,
    output logic [ 7:0] fnd_font
);
    logic [ 4:0] control;  // {mode, en[3:0]}
    logic [31:0] wdata;

    apb_fnd_completer U_COMPLETER (.*);

    fnd_controller #(
        .TICK_FREQ(TICK_FREQ)
    ) U_FND_CONTROLLER (
        .clk     (PCLK),
        .rst     (~PRESETn),
        .control (control),
        .wdata   (wdata),
        .fnd_com (fnd_com),
        .fnd_font(fnd_font)
    );

endmodule

module apb_fnd_completer (
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic [31:0] PADDR,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [31:0] PWDATA,
    output logic        PREADY,
    output logic [31:0] PRDATA,
    // FND CONTROLLER
    output logic [ 4:0] control,
    output logic [31:0] wdata
);
    localparam logic [7:0] ADDR_CTR = 8'h00;
    localparam logic [7:0] ADDR_ODR = 8'h04;

    logic [ 4:0] CTR;
    logic [31:0] ODR;

    assign PREADY  = PSEL && PENABLE;
    assign control = CTR;
    assign wdata   = ODR;

    always_ff @(posedge PCLK, negedge PRESETn) begin
        if (!PRESETn) begin
            CTR <= 5'd0;  // reset : display off
            ODR <= 32'd0;
        end else if (PREADY && PWRITE) begin
            case (PADDR[7:0])
                ADDR_CTR: CTR <= PWDATA[4:0];
                ADDR_ODR: ODR <= PWDATA;
                default:  ;
            endcase
        end
    end

    always_comb begin
        case (PADDR[7:0])
            ADDR_CTR: PRDATA = {27'd0, CTR};
            ADDR_ODR: PRDATA = ODR;
            default:  PRDATA = 32'd0;
        endcase
    end

endmodule
