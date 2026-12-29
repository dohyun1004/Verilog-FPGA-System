`timescale 1ns / 1ps
// Runs the C program (instruction_memory.mem) on the whole SoC for 42 ms
//   switches -> LED, UART echo, FND
module tb_soc;
    logic clk = 0, rst = 1;
    logic [7:0] GPI = 8'hA5;
    wire  [7:0] GPO, GPIO;
    logic RX = 1;
    wire  TX;
    wire  [3:0] fnd_com;
    wire  [7:0] fnd_font;

    localparam BIT = 104167;  // 9600 baud (ns)

    assign GPIO[7:4] = 4'b1001;
    always #5 clk = ~clk;

    rv32i_top dut (.*);

    // PC -> FPGA
    task send(input [7:0] d);
        RX = 0; #BIT;
        for (int i = 0; i < 8; i++) begin RX = d[i]; #BIT; end
        RX = 1; #BIT;
    endtask

    // FPGA -> PC
    logic [31:0] echo = 0;
    int echo_cnt = 0;
    initial forever begin
        logic [7:0] d;
        @(negedge TX); #(BIT * 3 / 2);
        for (int i = 0; i < 8; i++) begin d[i] = TX; #BIT; end
        if (TX) begin echo = {echo[23:0], d}; echo_cnt++; end
        $display("%0t ns  TX '%c'  stop=%b", $time / 1000, d, TX);
    end

    // font of each digit, taken while the digit is on
    logic [7:0] seg[4];
    always @(negedge clk) for (int i = 0; i < 4; i++) if (!fnd_com[i]) seg[i] = fnd_font;

    int fail = 0;
    task check(input string name, input [31:0] value, input [31:0] expected);
        if (value !== expected) fail++;
        $display("%-12s %h  expected %h  %s", name, value, expected, value === expected ? "ok" : "MISMATCH");
    endtask

    initial begin
        #22 rst = 0;
        #400000 check("GPO", GPO, 8'hA5);
        check("GPIO[3:0]", GPIO[3:0], 4'b1001);
        #8000000 check("FND start", {seg[3], seg[2], seg[1], seg[0]}, 32'hC0C0C0C0);  // 0000
        send("1"); send("A"); send("7"); send("f");
        #29400000 check("UART echo", echo, "1A7f");
        check("echo count", echo_cnt, 4);
        check("FND", {seg[3], seg[2], seg[1], seg[0]}, 32'hF988F88E);  // 1A7F
        $display("%s : %0d mismatches, %0t ns", fail ? "FAIL" : "PASS", fail, $time / 1000);
        $finish;
    end
endmodule
