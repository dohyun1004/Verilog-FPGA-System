module apb_requester (
    input logic PCLK,
    input logic PRESETn,

    // APB REQUESTER
    output logic [31:0] PADDR,
    output logic [ 5:0] PSELx,
    output logic        PENABLE,
    output logic        PWRITE,
    output logic [31:0] PWDATA,
    input  logic [ 5:0] PREADY,
    input  logic [31:0] PRDATA0,
    input  logic [31:0] PRDATA1,
    input  logic [31:0] PRDATA2,
    input  logic [31:0] PRDATA3,
    input  logic [31:0] PRDATA4,
    input  logic [31:0] PRDATA5,
    // SYSTEM
    input  logic [31:0] addr,
    input  logic [31:0] wdata,
    input  logic        wreq,
    input  logic        rreq,
    output logic        READY,
    output logic [31:0] rdata
);
    typedef enum logic [1:0] {
        IDLE,
        SETUP,
        ACCESS
    } state_e;

    state_e c_state, n_state;

    logic psel_enable;

    always_ff @(posedge PCLK, negedge PRESETn) begin
        if (!PRESETn) begin
            c_state <= IDLE;
            PADDR   <= 32'd0;
            PWDATA  <= 32'd0;
            PWRITE <= 1'b0;
        end else begin
            c_state <= n_state;
			if (n_state == IDLE) begin
				PWRITE <= 1'b0;
			end else
            if (n_state == SETUP) begin
                PADDR  <= addr;
                PWDATA <= wdata;
                PWRITE <= wreq;
            end
        end
    end

    always_comb begin
        n_state = c_state;
        case (c_state)
            IDLE: begin
                if (wreq || rreq) n_state = SETUP;
            end
            SETUP: n_state = ACCESS;
            ACCESS: begin
                if (READY) begin
                    if (wreq || rreq) n_state = SETUP;
                    else n_state = IDLE;
                end else begin
                    n_state = ACCESS;
                end
            end
        endcase
    end

    always_comb begin
        PENABLE = 1'b0;
        psel_enable = 1'b0;
        case (c_state)
            SETUP: begin
                psel_enable = 1'b1;
                PENABLE = 1'b0;
            end
            ACCESS: begin
                psel_enable = 1'b1;
                PENABLE = 1'b1;
            end
        endcase
    end

    logic [2:0] mux_sel;

    addr_dec U_ADDR_DEC (
        .*,
        .enable (psel_enable),
        .mux_sel(mux_sel)
    );

    mux_8x1 U_MUX_8x1 (
        .sel(mux_sel),

        // PRDATA
        .in0(PRDATA0),
        .in1(PRDATA1),
        .in2(PRDATA2),
        .in3(PRDATA3),
        .in4(PRDATA4),
        .in5(PRDATA5),
        .in6(32'd0),
        .in7(32'd0),
        .mux_out(rdata),
        // PREADY, [7:6]: unmapped address, READY only in ACCESS
        .PREADY({{2{PENABLE}}, PREADY}),
        .READY(READY)
    );


endmodule

module addr_dec (
    input logic enable,
    input logic [31:0] PADDR,
    output logic [5:0] PSELx,
    output logic [2:0] mux_sel
);

    always_comb begin
        PSELx   = 6'b000000;
        mux_sel = 3'b000;
        if (enable) begin
            mux_sel = 3'b111;  // no device at this address, unless matched below
            case (PADDR[31:28])
                4'b0001: begin
                    PSELx[0] = 1'b1;
                    mux_sel  = 3'b000;
                end
                4'b0010: begin
                    case (PADDR[15:12])
                        4'b0000: begin
                            PSELx[1] = 1'b1;
                            mux_sel  = 3'b001;
                        end
                        4'b0001: begin
                            PSELx[2] = 1'b1;
                            mux_sel  = 3'b010;
                        end
                        4'b0010: begin
                            PSELx[3] = 1'b1;
                            mux_sel  = 3'b011;
                        end
                        4'b0011: begin
                            PSELx[4] = 1'b1;
                            mux_sel  = 3'b100;
                        end
                        4'b0100: begin
                            PSELx[5] = 1'b1;
                            mux_sel  = 3'b101;
                        end
                    endcase
                end
            endcase
        end
    end

endmodule

module mux_8x1 (
    input logic [2:0] sel,

    // PRDATA
    input logic [31:0] in0,
    input logic [31:0] in1,
    input logic [31:0] in2,
    input logic [31:0] in3,
    input logic [31:0] in4,
    input logic [31:0] in5,
    input logic [31:0] in6,
    input logic [31:0] in7,
    output logic [31:0] mux_out,
    // PREADY
    input logic [7:0] PREADY,
    output logic READY
);

    always_comb begin
        case (sel)
            3'b000: begin
                mux_out = in0;
                READY   = PREADY[0];
            end
            3'b001: begin
                mux_out = in1;
                READY   = PREADY[1];
            end
            3'b010: begin
                mux_out = in2;
                READY   = PREADY[2];
            end
            3'b011: begin
                mux_out = in3;
                READY   = PREADY[3];
            end
            3'b100: begin
                mux_out = in4;
                READY   = PREADY[4];
            end
            3'b101: begin
                mux_out = in5;
                READY   = PREADY[5];
            end
            3'b110: begin
                mux_out = in6;
                READY   = PREADY[6];
            end
            3'b111: begin
                mux_out = in7;
                READY   = PREADY[7];
            end
        endcase
    end

endmodule


