`timescale 1ns / 1ps

// 4-digit 7-segment controller (common anode, active low)
//   control = {mode, en[3:0]}, en[0] : rightmost digit
//   mode 0 BCD   : wdata[15:0], 4 bits per digit    (0x1234     -> "1234")
//   mode 1 ASCII : wdata[31:0], 1 character per digit (0x31323334 -> "1234")
//                  '0'~'9', 'A'~'F', 'a'~'f' only, others are blank
// The most significant nibble/byte is the leftmost digit.
module fnd_controller #(
    parameter TICK_FREQ = 2000
) (
    input  logic        clk,
    input  logic        rst,
    input  logic [ 4:0] control,
    input  logic [31:0] wdata,
    output logic [ 3:0] fnd_com,
    output logic [ 7:0] fnd_font
);
    logic mode;       // 0 : BCD, 1 : ASCII
    logic [3:0] en;   // per digit
    assign {mode, en} = control;

    logic tick;
    logic [1:0] digit_sel;  // 0 : rightmost digit

    fnd_tick_gen #(
        .TICK_FREQ(TICK_FREQ)
    ) U_FND_TICK_GEN (
        .clk (clk),
        .rst (rst),
        .tick(tick)
    );

    always_ff @(posedge clk, posedge rst) begin
        if (rst) digit_sel <= 2'd0;
        else if (tick) digit_sel <= digit_sel + 1'b1;
    end

    // digit select
    logic [3:0] bcd, ascii_hex, hex;
    logic [7:0] ascii;
    logic ascii_valid, blank;
    logic [7:0] font;

    assign bcd   = wdata[digit_sel*4+:4];
    assign ascii = wdata[digit_sel*8+:8];

    ascii_to_hex U_ASCII_TO_HEX (
        .ascii(ascii),
        .hex  (ascii_hex),
        .valid(ascii_valid)
    );

    assign hex   = mode ? ascii_hex : bcd;
    assign blank = mode && !ascii_valid;

    hex_to_font U_HEX_TO_FONT (
        .hex (hex),
        .font(font)
    );

    // Registered together, so com and font always switch in the same clock.
    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            fnd_com  <= 4'b1111;
            fnd_font <= 8'hff;
        end else begin
            fnd_com  <= ~(en & (4'b0001 << digit_sel));
            fnd_font <= blank ? 8'hff : font;
        end
    end

endmodule

// 1-clock pulse at TICK_FREQ
module fnd_tick_gen #(
    parameter TICK_FREQ = 2000
) (
    input  logic clk,
    input  logic rst,
    output logic tick
);
    localparam COUNT = 100_000_000 / TICK_FREQ;

    logic [$clog2(COUNT)-1:0] counter_reg;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            counter_reg <= 0;
            tick        <= 1'b0;
        end else if (counter_reg == COUNT - 1) begin
            counter_reg <= 0;
            tick        <= 1'b1;
        end else begin
            counter_reg <= counter_reg + 1;
            tick        <= 1'b0;
        end
    end

endmodule

// font = {dp, g, f, e, d, c, b, a}, 0 : on
module hex_to_font (
    input  logic [3:0] hex,
    output logic [7:0] font
);
    always_comb begin
        case (hex)
            4'h0: font = 8'hc0;
            4'h1: font = 8'hf9;
            4'h2: font = 8'ha4;
            4'h3: font = 8'hb0;
            4'h4: font = 8'h99;
            4'h5: font = 8'h92;
            4'h6: font = 8'h82;
            4'h7: font = 8'hf8;
            4'h8: font = 8'h80;
            4'h9: font = 8'h90;
            4'ha: font = 8'h88;
            4'hb: font = 8'h83;
            4'hc: font = 8'hc6;
            4'hd: font = 8'ha1;
            4'he: font = 8'h86;
            4'hf: font = 8'h8e;
        endcase
    end

endmodule

// '0'~'9', 'A'~'F', 'a'~'f' -> 0~15. valid = 0 for any other character.
module ascii_to_hex (
    input  logic [7:0] ascii,
    output logic [3:0] hex,
    output logic       valid
);
    always_comb begin
        hex   = 4'd0;
        valid = 1'b1;
        if (ascii >= "0" && ascii <= "9") hex = ascii - "0";
        else if (ascii >= "A" && ascii <= "F") hex = ascii - "A" + 4'd10;
        else if (ascii >= "a" && ascii <= "f") hex = ascii - "a" + 4'd10;
        else valid = 1'b0;
    end

endmodule
