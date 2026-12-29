module apb_gpo (
    input logic PCLK,
    input logic PRESETn,
    input logic [31:0] PADDR,
    input logic [31:0] PWDATA,
    input logic PWRITE,
    input logic PSEL,
    input logic PENABLE,
    output logic PREADY,
    output logic [31:0] PRDATA,

    output logic [7:0] GPO
);

    logic [7:0] DDR, ODR;

    assign PREADY = PSEL && PENABLE;
    assign PRDATA = (PADDR[7:0]==8'h00)?{24'h000000,DDR}:
					(PADDR[7:0]==8'h04)?{24'h000000,ODR}:32'h0;

    always_ff @(posedge PCLK, negedge PRESETn) begin
        if (!PRESETn) begin
            DDR <= 8'd0;
            ODR <= 8'd0;
        end else if (PREADY && PWRITE) begin
            if (PADDR[7:0] == 8'h00) begin
                DDR <= PWDATA[7:0];
            end else if (PADDR[7:0] == 8'h04) begin
                ODR <= PWDATA[7:0];
            end

        end
    end

    for (genvar i = 0; i < 8; i = i + 1) begin
        assign GPO[i] = DDR[i] ? ODR[i] : 1'bz;
    end


endmodule
