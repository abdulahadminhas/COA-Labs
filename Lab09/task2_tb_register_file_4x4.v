// Lab 9 - Task 2: testbench for Task 1 (compile together with task1_register_file_4x4.v)
`timescale 1ns/1ps
module tb_register_file_4x4;

    reg clk, reset, wr;
    reg [1:0] waddr, raddr1, raddr2;
    reg [3:0] wdata;
    wire [3:0] out1, out2;

    register_file_4x4 uut (
        .clk(clk),
        .reset(reset),
        .wr(wr),
        .waddr(waddr),
        .wdata(wdata),
        .raddr1(raddr1),
        .raddr2(raddr2),
        .out1(out1),
        .out2(out2)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        wr = 0;
        waddr = 0;
        wdata = 0;
        raddr1 = 0;
        raddr2 = 0;

        #10;
        reset = 0;

        @(negedge clk);
        wr = 1;
        waddr = 2'b01;
        wdata = 4'd6;

        @(negedge clk);
        waddr = 2'b10;
        wdata = 4'd3;

        @(negedge clk);
        waddr = 2'b11;
        wdata = 4'd13;

        @(negedge clk);
        wr = 0;
        raddr1 = 2'b01;
        raddr2 = 2'b10;

        #1;
        $display("Register 1 = %0d, Binary = %b", out1, out1);
        $display("Register 2 = %0d, Binary = %b", out2, out2);

        if (out1 == 4'd6 && out2 == 4'd3)
            $display("TASK 1 AND 2 PASSED");
        else
            $display("TASK 1 AND 2 FAILED");

        raddr1 = 2'b11;
        #1;
        $display("Register 3 = %0d, Binary = %b", out1, out1);

        if (out1 == 4'd13)
            $display("REGISTER 3 TEST PASSED");
        else
            $display("REGISTER 3 TEST FAILED");

        #10;
        $finish;
    end

endmodule
