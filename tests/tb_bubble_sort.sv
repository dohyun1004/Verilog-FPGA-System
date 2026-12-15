`timescale 1ns/1ps
module tb_bubble_sort;
    logic clk=0, rst=1;
    integer cycles=0, errors=0, halt_count=0;
    rv32i_top dut(.clk(clk), .rst(rst));
    always #5 clk=~clk;
    function automatic [31:0] word_at(input integer addr);
        word_at={dut.U_DATA_MEM.data_ram[addr+3],dut.U_DATA_MEM.data_ram[addr+2],
                 dut.U_DATA_MEM.data_ram[addr+1],dut.U_DATA_MEM.data_ram[addr]};
    endfunction
    task automatic check_word(input integer addr, input logic [31:0] expected);
        if(word_at(addr)!==expected) begin
            $display("FAIL memory[%0d]=%08h expected=%08h",addr,word_at(addr),expected);
            errors++;
        end else $display("PASS memory[%0d]=%08h",addr,word_at(addr));
    endtask
    initial begin
        repeat(3) @(negedge clk);
        rst=0;
        while(cycles<10000 && halt_count<3) begin
            @(negedge clk);
            cycles++;
            if(dut.instr_addr===32'd116 && dut.instr===32'h0000006f) halt_count++;
            else halt_count=0;
        end
        if(halt_count!=3) begin $display("FAIL halt not reached pc=%h",dut.instr_addr); errors++; end
        check_word(212,5); check_word(216,4); check_word(220,3);
        check_word(224,2); check_word(228,1); check_word(232,0);
        check_word(236,32'h12345678);
        if(errors) $fatal(1,"BUBBLE_SORT FAIL errors=%0d cycles=%0d",errors,cycles);
        $display("BUBBLE_SORT PASS data=[5,4,3,2,1,0] lui=12345678 cycles=%0d",cycles);
        $finish;
    end
endmodule
