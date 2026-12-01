`timescale 1ns/1ps
module register_file_RV32 (
    input clk, reset, RegWEn,
    input [4:0] rs1, rs2, rd,
    input [31:0] wdata,
    output [31:0] DataA, DataB
);
    reg [31:0] registers [0:31];
    integer i;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'd0;
        end
        else if (RegWEn && rd != 5'd0)
            registers[rd] <= wdata;
    end

    assign DataA = (rs1 == 5'd0) ? 32'd0 : registers[rs1];
    assign DataB = (rs2 == 5'd0) ? 32'd0 : registers[rs2];
endmodule
