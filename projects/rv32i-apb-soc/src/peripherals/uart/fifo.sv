`timescale 1ns / 1ps

module fifo #(
    parameter DEPTH = 4
) (
    input  logic       clk,
    input  logic       rst,
    input  logic       push,
    input  logic       pop,
    input  logic [7:0] push_data,
    output logic [7:0] pop_data,
    output logic       full,
    output logic       empty
);
    logic [$clog2(DEPTH)-1:0] waddr, raddr;

    ram #(
        .DEPTH(DEPTH)
    ) U_RAM (
        .*,
        .waddr(waddr),
        .raddr(raddr),
        .we   ((~full && push))
    );

    control_unit #(
        .A_BIT_WIDTH($clog2(DEPTH))
    ) U_CONTROL_UNIT (
        .*,
        .wptr(waddr),
        .rptr(raddr)
    );

endmodule

module control_unit #(
    parameter A_BIT_WIDTH = 2
) (
    input  logic                   clk,
    input  logic                   rst,
    input  logic                   push,
    input  logic                   pop,
    output logic [A_BIT_WIDTH-1:0] wptr,
    output logic [A_BIT_WIDTH-1:0] rptr,
    output logic                   full,
    output logic                   empty
);

    logic [A_BIT_WIDTH-1:0] wptr_reg, wptr_next;
    logic [A_BIT_WIDTH-1:0] rptr_reg, rptr_next;
    logic full_reg, full_next;
    logic empty_reg, empty_next;

    assign wptr  = wptr_reg;
    assign rptr  = rptr_reg;
    assign full  = full_reg;
    assign empty = empty_reg;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            wptr_reg  <= 0;
            rptr_reg  <= 0;
            full_reg  <= 1'b0;
            empty_reg <= 1'b1;
        end else begin
            wptr_reg  <= wptr_next;
            rptr_reg  <= rptr_next;
            full_reg  <= full_next;
            empty_reg <= empty_next;
        end
    end

    always_comb begin
        wptr_next  = wptr_reg;
        rptr_next  = rptr_reg;
        full_next  = full_reg;
        empty_next = empty_reg;
        case ({
            push, pop
        })
            2'b10: begin  // push only
                if (!full_reg) begin
                    empty_next = 1'b0;
                    wptr_next  = wptr_reg + 1;
                    if (wptr_next == rptr_reg) begin
                        full_next = 1'b1;
                    end
                end
            end
            2'b01: begin  // pop only
                if (!empty_reg) begin
                    full_next = 1'b0;
                    rptr_next = rptr_reg + 1;
                    if (rptr_next == wptr_reg) begin
                        empty_next = 1'b1;
                    end
                end
            end
            2'b11: begin  // push & pop
                if (full_reg) begin
                    rptr_next = rptr_reg + 1;
                    full_next = 1'b0;
                end else if (empty_reg) begin
                    wptr_next  = wptr_reg + 1;
                    empty_next = 1'b0;
                end else begin
                    rptr_next = rptr_reg + 1;
                    wptr_next = wptr_reg + 1;
                end
            end
        endcase
    end

endmodule

module ram #(
    parameter DEPTH = 4
) (
    input  logic                     clk,
    input  logic [$clog2(DEPTH)-1:0] waddr,
    input  logic [$clog2(DEPTH)-1:0] raddr,
    input  logic [              7:0] push_data,
    input  logic                     we,
    output logic [              7:0] pop_data
);

    logic [7:0] memory[0:DEPTH-1];

    always_ff @(posedge clk) begin
        if (we) begin
            memory[waddr] <= push_data;
        end
    end

    assign pop_data = memory[raddr];

endmodule
