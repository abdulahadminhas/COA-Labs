// Lab 9 - Task 3 design: 32x32 register file (x0 = 0, async reset, 1 sync write, 2 async reads). NOTE: taken from the Lab 10 report; the Lab 9 report only contains its testbench.
`timescale 1ns/1ps
module register_file_RV32(
    input clk, rst, we,
    input [4:0] rs1, rs2, rd,
    input [31:0] wdata,
    output [31:0] rdata1, rdata2
);

    reg [31:0] registers [0:31];
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst)
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 0;
        else if (we && rd != 0)
            registers[rd] <= wdata;
    end

    assign rdata1 = (rs1 == 0) ? 32'd0 : registers[rs1];
    assign rdata2 = (rs2 == 0) ? 32'd0 : registers[rs2];

endmodule
