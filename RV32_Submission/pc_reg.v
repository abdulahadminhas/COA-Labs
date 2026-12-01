`timescale 1ns/1ps
module pc_reg (
    input clk, reset,
    input [31:0] next_pc,
    output reg [31:0] pc
);
    always @(posedge clk or posedge reset) begin
        if (reset) pc <= 32'd0;
        else       pc <= next_pc;
    end
endmodule
