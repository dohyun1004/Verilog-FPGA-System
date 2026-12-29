`timescale 1ns / 1ps

module baud_tick_gen #(
    parameter BAUD_RATE = 9600,
    parameter SAMPLING_RATE = 16
) (
    input  logic clk,
    input  logic rst,
    output logic b_tick
);
    localparam COUNT = 100_000_000 / (BAUD_RATE * SAMPLING_RATE);
    logic [$clog2(COUNT)-1:0] tick_count_reg;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            tick_count_reg <= 0;
            b_tick <= 1'b0;
        end else begin
            tick_count_reg <= tick_count_reg + 1;
            b_tick <= 1'b0;
            if (tick_count_reg == COUNT - 1) begin
                tick_count_reg <= 0;
                b_tick <= 1'b1;
            end
        end
    end

endmodule
