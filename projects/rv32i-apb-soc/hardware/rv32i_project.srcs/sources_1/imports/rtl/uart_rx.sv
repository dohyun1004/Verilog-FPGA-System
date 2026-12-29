`timescale 1ns / 1ps

module uart_rx #(
    parameter SAMPLING_RATE = 16
) (
    input  logic       clk,
    input  logic       rst,
    input  logic       rx,
    input  logic       b_tick,
    output logic [7:0] rx_data,
    output logic       rx_done
);
    typedef enum logic [1:0] {
        IDLE,
        START,
        DATA,
        STOP
    } state_e;

    state_e c_state, n_state;
    logic [$clog2(SAMPLING_RATE)-1:0] b_tick_count_reg, b_tick_count_next;
    logic [2:0] bit_count_reg, bit_count_next;
    logic [7:0] rx_data_reg, rx_data_next;
    logic rx_done_reg, rx_done_next;

    assign rx_data = rx_data_reg;
    assign rx_done = rx_done_reg;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            c_state          <= IDLE;
            b_tick_count_reg <= 0;
            bit_count_reg    <= 0;
            rx_data_reg      <= 8'h00;
            rx_done_reg      <= 1'b0;
        end else begin
            c_state          <= n_state;
            b_tick_count_reg <= b_tick_count_next;
            bit_count_reg    <= bit_count_next;
            rx_data_reg      <= rx_data_next;
            rx_done_reg      <= rx_done_next;
        end
    end

    always_comb begin
        n_state           = c_state;
        b_tick_count_next = b_tick_count_reg;
        bit_count_next    = bit_count_reg;
        rx_data_next      = rx_data_reg;
        rx_done_next      = rx_done_reg;
        case (c_state)
            IDLE: begin
                rx_done_next = 1'b0;
                if (b_tick && rx == 0) n_state = START;
            end
            START: begin
                if (b_tick) begin
                    // 시작 비트 가운데(8 tick)에서 한 번 더 확인
                    if (b_tick_count_reg == (SAMPLING_RATE / 2) - 1) begin
                        b_tick_count_next = 0;
                        if (rx == 0) begin
                            n_state        = DATA;
                            bit_count_next = 0;
                            rx_data_next   = 8'h00;
                        end else begin
                            n_state = IDLE;
                        end
                    end else begin
                        b_tick_count_next = b_tick_count_reg + 1;
                    end
                end
            end
            DATA: begin
                if (b_tick) begin
                    // 데이터 비트 가운데(16 tick 간격)에서 샘플링, LSB부터 수신
                    if (b_tick_count_reg == SAMPLING_RATE - 1) begin
                        rx_data_next      = {rx, rx_data_reg[7:1]};
                        b_tick_count_next = 0;
                        if (bit_count_reg == 7) begin
                            n_state = STOP;
                        end else begin
                            bit_count_next = bit_count_reg + 1;
                        end
                    end else begin
                        b_tick_count_next = b_tick_count_reg + 1;
                    end
                end
            end
            STOP: begin
                if (b_tick) begin
                    if (b_tick_count_reg == SAMPLING_RATE - 1) begin
                        n_state           = IDLE;
                        b_tick_count_next = 0;
                        rx_done_next      = rx;  // stop 비트가 1일 때만 수신 완료
                    end else begin
                        b_tick_count_next = b_tick_count_reg + 1;
                    end
                end
            end
        endcase
    end

endmodule
