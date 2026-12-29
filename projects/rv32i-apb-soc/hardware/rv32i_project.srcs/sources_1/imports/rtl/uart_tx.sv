`timescale 1ns / 1ps

module uart_tx #(
    parameter SAMPLING_RATE = 16
) (
    input  logic       clk,
    input  logic       rst,
    input  logic       b_tick,
    input  logic       tx_start,
    input  logic [7:0] tx_data,
    output logic       tx,
    output logic       tx_busy
);
    typedef enum logic [1:0] {
        IDLE,
        START,
        DATA,
        STOP
    } state_e;

    state_e c_state, n_state;
    logic tx_next, tx_busy_next;
    logic [$clog2(SAMPLING_RATE)-1:0] b_tick_counter, b_tick_counter_next;
    logic [7:0] tx_data_reg, tx_data_reg_next;
    logic [$clog2(8)-1:0] data_bit_counter, data_bit_counter_next;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            c_state          <= IDLE;
            tx               <= 1'b1;
            tx_busy          <= 1'b0;
            b_tick_counter   <= 0;
            tx_data_reg      <= 0;
            data_bit_counter <= 0;
        end else begin
            c_state          <= n_state;
            tx               <= tx_next;
            tx_busy          <= tx_busy_next;
            b_tick_counter   <= b_tick_counter_next;
            tx_data_reg      <= tx_data_reg_next;
            data_bit_counter <= data_bit_counter_next;
        end
    end

    always_comb begin
        n_state = c_state;
        tx_next = tx;
        tx_busy_next = tx_busy;
        b_tick_counter_next = b_tick_counter;
        tx_data_reg_next = tx_data_reg;
        data_bit_counter_next = data_bit_counter;
        case (c_state)
            IDLE: begin
                tx_next = 1'b1;
                tx_busy_next = 1'b0;
                if (tx_start) begin
                    n_state = START;
                    tx_data_reg_next = tx_data;
                end
            end
            START: begin
                tx_next = 1'b0;
                tx_busy_next = 1'b1;
                if (b_tick) begin
                    b_tick_counter_next = b_tick_counter + 1;
                    if (b_tick_counter == SAMPLING_RATE - 1) begin
                        b_tick_counter_next = 0;
                        n_state = DATA;
                    end
                end
            end
            DATA: begin
                tx_next = tx_data_reg[0];
                tx_busy_next = 1'b1;
                if (b_tick) begin
                    b_tick_counter_next = b_tick_counter + 1;
                    if (b_tick_counter == SAMPLING_RATE - 1) begin
                        b_tick_counter_next = 0;
                        tx_data_reg_next = {1'b0, tx_data_reg[7:1]};
                        data_bit_counter_next = data_bit_counter + 1;
                        if (data_bit_counter == 8 - 1) begin
                            n_state = STOP;
                            data_bit_counter_next = 0;
                        end
                    end
                end
            end
            STOP: begin
                tx_next = 1'b1;
                tx_busy_next = 1'b1;
                if (b_tick) begin
                    b_tick_counter_next = b_tick_counter + 1;
                    if (b_tick_counter == SAMPLING_RATE - 1) begin
                        b_tick_counter_next = 0;
                        n_state = IDLE;
                    end
                end
            end
            default: begin
                n_state = IDLE;
            end
        endcase

    end

endmodule
