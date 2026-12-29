module apb_gpi (
    input logic PCLK,
    input logic PRESETn,
    input logic [31:0] PADDR,
    input logic [31:0] PWDATA,
    input logic PWRITE,
    input logic PSEL,
    input logic PENABLE,

    output logic PREADY,
    output logic [31:0] PRDATA,

    input logic [7:0] GPI
);

    logic [7:0] DDR, IDR;

    logic [7:0] GPI_sync1, GPI_sync2;

    assign PREADY = PSEL && PENABLE;

    always_ff @(posedge PCLK, negedge PRESETn) begin
        if (!PRESETn) begin
            DDR <= 8'd0;
        end else if (PREADY && PWRITE) begin
            if (PADDR[7:0] == 8'h00) begin
                DDR <= PWDATA[7:0];
            end
        end
    end

    always_ff @(posedge PCLK, negedge PRESETn) begin
        if (!PRESETn) begin
            GPI_sync1 <= 8'd0;
            GPI_sync2 <= 8'd0;
        end else begin
            GPI_sync1 <= GPI;
            GPI_sync2 <= GPI_sync1;
        end
    end


    always_ff @(posedge PCLK, negedge PRESETn) begin
        if (!PRESETn) begin
            IDR <= 8'd0;
        end else begin
            IDR <= GPI_sync2 & DDR;
        end
    end

    assign PRDATA = (PADDR[7:0]==8'h00)?{24'h000000,DDR}:
					(PADDR[7:0]==8'h04)?{24'h000000,IDR}:32'h0;


endmodule
