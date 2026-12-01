`timescale 1ns/1ps
module immediate_generator (
    input [31:0] inst,
    input [2:0] ImmSel,
    output reg [31:0] Imm
);
    always @(*) begin
        case (ImmSel)
            // I-type
            3'b000: Imm = {{20{inst[31]}}, inst[31:20]};
            // S-type
            3'b001: Imm = {{20{inst[31]}}, inst[31:25], inst[11:7]};
            // B-type
            3'b010: Imm = {{19{inst[31]}}, inst[31], inst[7],
                          inst[30:25], inst[11:8], 1'b0};
            // U-type
            3'b011: Imm = {inst[31:12], 12'b0};
            // J-type
            3'b100: Imm = {{11{inst[31]}}, inst[31], inst[19:12],
                          inst[20], inst[30:21], 1'b0};
            default: Imm = 32'd0;
        endcase
    end
endmodule
