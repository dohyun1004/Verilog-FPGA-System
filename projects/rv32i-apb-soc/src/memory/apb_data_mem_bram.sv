`timescale 1ns / 1ps

// Block RAM version of apb_data_mem. Same ports, same APB timing (no wait state).
//   SETUP  : the read address is presented, the block RAM is read at its end
//   ACCESS : read data is valid / write data is stored at its end
// Halfword and word accesses must be naturally aligned (lower address bits are ignored).
module apb_data_mem_bram #(
    parameter DEPTH = 256  // bytes, power of 2, 8 or more
) (
    input  logic        PCLK,
    input  logic [ 2:0] itype,
    // APB COMPLETER
    input  logic [23:0] PADDR,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [31:0] PWDATA,
    output logic        PREADY,
    output logic [31:0] PRDATA
);
    localparam WORDS = DEPTH / 4;
    localparam AW = $clog2(WORDS);

    (* ram_style = "block" *) logic [31:0] data_ram[0:WORDS-1];

    // block RAM contents are 0 after configuration
    initial begin
        for (int i = 0; i < WORDS; i = i + 1) data_ram[i] = 32'd0;
    end

    logic [AW-1:0] word_addr;
    logic [1:0] byte_addr;
    logic ram_en;
    logic [3:0] ram_we;
    logic [31:0] ram_wdata, ram_rdata;

    assign word_addr = PADDR[AW+1:2];
    assign byte_addr = PADDR[1:0];

    assign PREADY = PSEL & PENABLE;

    // read in SETUP, write in ACCESS
    assign ram_en = PSEL & (PWRITE ? PENABLE : ~PENABLE);

    // store : place the data on its byte lanes
    always_comb begin
        ram_we    = 4'b0000;
        ram_wdata = PWDATA;
        if (PWRITE) begin
            case (itype)
                3'b000: begin  // sb
                    ram_we    = 4'b0001 << byte_addr;
                    ram_wdata = {4{PWDATA[7:0]}};
                end
                3'b001: begin  // sh
                    ram_we    = byte_addr[1] ? 4'b1100 : 4'b0011;
                    ram_wdata = {2{PWDATA[15:0]}};
                end
                3'b010:  ram_we = 4'b1111;  // sw
                default: ram_we = 4'b0000;
            endcase
        end
    end

    // block RAM : one address, byte write enable, synchronous read, no reset
    always_ff @(posedge PCLK) begin
        if (ram_en) begin
            for (int i = 0; i < 4; i = i + 1) begin
                if (ram_we[i]) data_ram[word_addr][i*8+:8] <= ram_wdata[i*8+:8];
            end
            if (!PWRITE) ram_rdata <= data_ram[word_addr];
        end
    end

    // load : pick the byte lanes and extend
    logic [7:0] rbyte;
    logic [15:0] rhalf;

    assign rbyte = ram_rdata[byte_addr*8+:8];
    assign rhalf = byte_addr[1] ? ram_rdata[31:16] : ram_rdata[15:0];

    always_comb begin
        case (itype)
            3'b000:  PRDATA = {{24{rbyte[7]}}, rbyte};   // lb
            3'b001:  PRDATA = {{16{rhalf[15]}}, rhalf};  // lh
            3'b010:  PRDATA = ram_rdata;                 // lw
            3'b100:  PRDATA = {24'd0, rbyte};            // lbu
            3'b101:  PRDATA = {16'd0, rhalf};            // lhu
            default: PRDATA = 32'd0;
        endcase
    end

endmodule
