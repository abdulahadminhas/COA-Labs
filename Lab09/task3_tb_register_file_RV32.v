// Lab 9 - Task 3: testbench for the 32-bit RV32 register file (needs register_file_RV32.v)
`timescale 1ns/1ps

module tb_register_file_RV32;

    reg clk, rst, we;
    reg [4:0] rs1, rs2, rd;
    reg [31:0] wdata;
    wire [31:0] rdata1, rdata2;

    register_file_RV32 uut (
        .clk(clk), .rst(rst), .we(we),
        .rs1(rs1), .rs2(rs2), .rd(rd),
        .wdata(wdata),
        .rdata1(rdata1), .rdata2(rdata2)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst = 1;
        we = 0;
        rs1 = 0;
        rs2 = 0;
        rd = 0;
        wdata = 0;

        @(negedge clk);
        rst = 0;

        // Write 100 to x1
        we = 1;
        rd = 1;
        wdata = 100;
        @(negedge clk);

        // Write 200 to x2
        rd = 2;
        wdata = 200;
        @(negedge clk);

        // Read x1 and x2 simultaneously
        we = 0;
        rs1 = 1;
        rs2 = 2;
        #1;
        $display("x1 = %0d, x2 = %0d", rdata1, rdata2);

        // Verify x0 always reads zero
        rs1 = 0;
        #1;
        $display("x0 = %0d", rdata1);

        if (rdata2 == 200 && rdata1 == 0)
            $display("TEST PASSED");
        else
            $display("TEST FAILED");

        $finish;
    end

endmodule
