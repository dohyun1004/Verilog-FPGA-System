`timescale 1ns / 1ps

import rv32i_pkg::*;

module tb_rv32i();
    logic clk = 0, rst = 1;
    logic [7:0] GPI, GPO;
    assign GPI = 8'hFF;
    wire [7:0] GPIO;
    pulldown pd_gpio [7:0] (GPIO);  // undriven pins read as 0
    logic RX = 1'b1, TX;  // UART idle
    logic [3:0] fnd_com;
    logic [7:0] fnd_font;
    rv32i_top dut (
        .clk(clk),
        .rst(rst),
        .GPI(GPI),
        .GPO(GPO),
        .GPIO(GPIO),
        .RX(RX),
        .TX(TX),
        .fnd_com(fnd_com),
        .fnd_font(fnd_font)
    );

    always #5 clk = ~clk;
	/*initial begin
		$fsdbDumpfile("wave.fsdb");
		$fsdbDumpvars(0,tb_rv32i,"+mda");
	end*/
    initial begin
        #10;
        rst = 0;

        #100000;
        $finish;
    end


endmodule
