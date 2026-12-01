`timescale 1ns/1ps
// Little-endian, byte-addressable memory: 256 x 32-bit words.
// Reads are combinational. Writes and reset are synchronous.
// Half-words must be 2-byte aligned; words must be 4-byte aligned.
// Invalid reads return zero; invalid writes are ignored.
module data_memory (
    input clk, reset, MemRW,
    input [31:0] addr, DataW,
    input [2:0] funct3,
    output reg [31:0] DataR
);
    reg [31:0] mem [0:255];
    reg [31:0] shifted_word;
    integer i;

    always @(*) begin
        DataR = 32'd0;
        shifted_word = 32'd0;
        if (addr < 32'd1024) begin
            shifted_word = mem[addr[9:2]] >> {addr[1:0], 3'b000};
            if (!MemRW) begin
                case (funct3)
                    3'b000: DataR = {{24{shifted_word[7]}},
                                     shifted_word[7:0]};          // LB
                    3'b001: if (addr[0] == 1'b0)
                                DataR = {{16{shifted_word[15]}},
                                         shifted_word[15:0]};    // LH
                    3'b010: if (addr[1:0] == 2'b00)
                                DataR = mem[addr[9:2]];           // LW
                    3'b100: DataR = {24'd0, shifted_word[7:0]};   // LBU
                    3'b101: if (addr[0] == 1'b0)
                                DataR = {16'd0, shifted_word[15:0]}; // LHU
                    default: DataR = 32'd0;
                endcase
            end
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 256; i = i + 1)
                mem[i] <= 32'd0;
        end
        else if (MemRW && addr < 32'd1024) begin
            case (funct3)
                3'b000: mem[addr[9:2]][8*addr[1:0] +: 8]
                            <= DataW[7:0];                       // SB
                3'b001: if (addr[0] == 1'b0)
                            mem[addr[9:2]][8*addr[1:0] +: 16]
                                <= DataW[15:0];                  // SH
                3'b010: if (addr[1:0] == 2'b00)
                            mem[addr[9:2]] <= DataW;              // SW
                default: begin end
            endcase
        end
    end
endmodule
