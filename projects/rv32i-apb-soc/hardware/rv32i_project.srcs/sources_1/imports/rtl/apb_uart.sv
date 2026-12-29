`timescale 1ns / 1ps

// APB UART (8N1, LSB first)
//   0x00 STATUS  (RO) : [3] rx_full, [2] rx_empty, [1] tx_full, [0] tx_empty
//   0x04 TX_DATA (RW) : write -> push to TX FIFO (dropped if tx_full)
//   0x08 RX_DATA (RO) : read  -> pop from RX FIFO (0 if rx_empty)
module apb_uart #(
    parameter BAUD_RATE  = 9600,  // PCLK = 100 MHz
    parameter FIFO_DEPTH = 4      // power of 2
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
    // UART
    input  logic        RX,
    output logic        TX
);
    logic rst;
    assign rst = ~PRESETn;

    logic b_tick;
    // APB COMPLETER <-> TX FIFO
    logic tx_push, tx_full, tx_empty;
    logic [7:0] tx_push_data;
    // TX FIFO <-> UART_TX
    logic tx_busy;
    logic [7:0] tx_pop_data;
    // APB COMPLETER <-> RX FIFO
    logic rx_pop, rx_full, rx_empty;
    logic [7:0] rx_pop_data;
    // UART_RX -> RX FIFO
    logic rx_done;
    logic [7:0] rx_data;
    logic rx_sync1, rx_sync2;

    // RX input synchronizer
    always_ff @(posedge PCLK, negedge PRESETn) begin
        if (!PRESETn) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
        end else begin
            rx_sync1 <= RX;
            rx_sync2 <= rx_sync1;
        end
    end

    apb_uart_completer U_COMPLETER (.*);

    baud_tick_gen #(
        .BAUD_RATE(BAUD_RATE)
    ) U_BAUD_TICK_GEN (
        .clk   (PCLK),
        .rst   (rst),
        .b_tick(b_tick)
    );

    fifo #(
        .DEPTH(FIFO_DEPTH)
    ) U_TX_FIFO (
        .clk      (PCLK),
        .rst      (rst),
        .push     (tx_push),
        .pop      (~tx_busy),
        .push_data(tx_push_data),
        .pop_data (tx_pop_data),
        .full     (tx_full),
        .empty    (tx_empty)
    );

    uart_tx U_UART_TX (
        .clk     (PCLK),
        .rst     (rst),
        .tx_start(~tx_empty),
        .tx_data (tx_pop_data),
        .b_tick  (b_tick),
        .tx      (TX),
        .tx_busy (tx_busy)
    );

    fifo #(
        .DEPTH(FIFO_DEPTH)
    ) U_RX_FIFO (
        .clk      (PCLK),
        .rst      (rst),
        .push     (rx_done),
        .pop      (rx_pop),
        .push_data(rx_data),
        .pop_data (rx_pop_data),
        .full     (rx_full),
        .empty    (rx_empty)
    );

    uart_rx U_UART_RX (
        .clk    (PCLK),
        .rst    (rst),
        .rx     (rx_sync2),
        .b_tick (b_tick),
        .rx_data(rx_data),
        .rx_done(rx_done)
    );

endmodule

module apb_uart_completer (
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic [31:0] PADDR,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [31:0] PWDATA,
    output logic        PREADY,
    output logic [31:0] PRDATA,
    // TX FIFO
    output logic        tx_push,
    output logic [ 7:0] tx_push_data,
    input  logic        tx_full,
    input  logic        tx_empty,
    // RX FIFO
    output logic        rx_pop,
    input  logic [ 7:0] rx_pop_data,
    input  logic        rx_full,
    input  logic        rx_empty
);
    localparam logic [7:0] ADDR_STATUS  = 8'h00;
    localparam logic [7:0] ADDR_TX_DATA = 8'h04;
    localparam logic [7:0] ADDR_RX_DATA = 8'h08;

    logic [7:0] TX_DATA;

    assign PREADY = PSEL && PENABLE;

    // TX_DATA is registered, then pushed one clock after the APB write.
    // The push finishes before the next APB access, so STATUS is never stale.
    always_ff @(posedge PCLK, negedge PRESETn) begin
        if (!PRESETn) begin
            TX_DATA <= 8'd0;
            tx_push <= 1'b0;
        end else begin
            tx_push <= 1'b0;
            if (PREADY && PWRITE && (PADDR[7:0] == ADDR_TX_DATA)) begin
                TX_DATA <= PWDATA[7:0];
                tx_push <= 1'b1;
            end
        end
    end

    assign tx_push_data = TX_DATA;

    // RX_DATA is the RX FIFO head. Reading it removes the byte.
    assign rx_pop = PREADY && !PWRITE && (PADDR[7:0] == ADDR_RX_DATA);

    always_comb begin
        case (PADDR[7:0])
            ADDR_STATUS:  PRDATA = {28'd0, rx_full, rx_empty, tx_full, tx_empty};
            ADDR_TX_DATA: PRDATA = {24'd0, TX_DATA};
            ADDR_RX_DATA: PRDATA = rx_empty ? 32'd0 : {24'd0, rx_pop_data};
            default:      PRDATA = 32'd0;
        endcase
    end

endmodule
