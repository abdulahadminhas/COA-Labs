// Lab 9 - Task 1: 4x4 register file (decoder, 4-bit registers, two 4:1 muxes)
module decoder2to4 (
    input [1:0] addr,
    input en,
    output reg [3:0] sel
);
    always @(*) begin
        sel = 4'b0000;
        if (en)
            sel[addr] = 1'b1;
    end
endmodule

module register4 (
    input clk,
    input reset,
    input en,
    input [3:0] data_in,
    output reg [3:0] data_out
);
    always @(posedge clk or posedge reset) begin
        if (reset)
            data_out <= 4'b0000;
        else if (en)
            data_out <= data_in;
    end
endmodule

module mux4to1 (
    input [3:0] d0, d1, d2, d3,
    input [1:0] sel,
    output reg [3:0] out
);
    always @(*) begin
        case (sel)
            2'b00: out = d0;
            2'b01: out = d1;
            2'b10: out = d2;
            2'b11: out = d3;
            default: out = 4'b0000;
        endcase
    end
endmodule

module register_file_4x4 (
    input clk,
    input reset,
    input wr,
    input [1:0] waddr,
    input [3:0] wdata,
    input [1:0] raddr1,
    input [1:0] raddr2,
    output [3:0] out1,
    output [3:0] out2
);
    wire [3:0] sel;
    wire [3:0] q0, q1, q2, q3;

    decoder2to4 dec(waddr, wr, sel);

    register4 r0(clk, reset, sel[0], wdata, q0);
    register4 r1(clk, reset, sel[1], wdata, q1);
    register4 r2(clk, reset, sel[2], wdata, q2);
    register4 r3(clk, reset, sel[3], wdata, q3);

    mux4to1 mux1(q0, q1, q2, q3, raddr1, out1);
    mux4to1 mux2(q0, q1, q2, q3, raddr2, out2);
endmodule
