module apb_gpio(
    input  logic         PCLK,
		input  logic         PRESETn,
		// APB COMPLETER
		input  logic  [31:0] PADDR, 	// from requester
		input  logic				 PSEL,		// from requester
		input  logic  		   PENABLE,   // 
		input  logic         PWRITE,		// 
		input  logic  [31:0] PWDATA,		// 
		output logic         PREADY,		// 
		output logic  [31:0] PRDATA,
		// GPIO inout port to TOP
		inout  wire   [7:0] GPIO
);

	logic [7:0] DDR;	// 0 : input, 1 : output
	logic [7:0] ODR;
	logic [7:0] IDR;
	logic [7:0] gpio_sync_ff0, gpio_sync_ff1;

	// APB reponse
	assign PREADY = PENABLE & PSEL;
	assign PRDATA = (PADDR[7:0] == 8'h00) ? {24'd0,DDR}:
									(PADDR[7:0] == 8'h04) ? {24'd0,IDR}:
									(PADDR[7:0] == 8'h08) ? {24'd0,ODR}:32'h0000_0000;

	// GPIO direction control
	genvar i;
	generate
		for(i = 0; i<8; i=i+1) begin
			assign GPIO[i]          = (DDR[i]) ? ODR[i]:1'bz;		// output
			assign gpio_sync_ff0[i] = (DDR[i]) ? 1'b0:GPIO[i];	// input
		end
	endgenerate

	// input syncronizer
	always_ff @(posedge PCLK) begin
		if(!PRESETn) begin
			IDR           <= 8'd0;
			gpio_sync_ff1 <= 8'd0;
		end else begin
			IDR           <= gpio_sync_ff1;
			gpio_sync_ff1 <= gpio_sync_ff0;
		end
	end

	// write SL
	always_ff @(posedge PCLK) begin
		if(!PRESETn) begin
			DDR <= 8'd0;	// reset : all input
			ODR <= 8'd0;
		end else begin
			if(PREADY&PWRITE) begin
				case(PADDR[7:0])
					8'h00: DDR <= PWDATA[7:0];  // offset addr : 0x00
					8'h08: ODR <= PWDATA[7:0];  // offset addr : 0x08
				endcase
			end
		end
	end

endmodule
