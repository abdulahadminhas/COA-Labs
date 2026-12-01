`timescale 1ns/1ps
// 256 words = 1024 bytes. Unused words contain NOP instructions.
module instruction_memory #(
    parameter PROGRAM_FILE = "program.hex",
    parameter PROGRAM_WORDS = 60
)(
    input [31:0] pc,
    output [31:0] inst
);
    reg [31:0] mem [0:255];
    integer i;
    integer file_handle;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'h00000013;

        if (PROGRAM_WORDS < 1 || PROGRAM_WORDS > 256) begin
            $display("ERROR: PROGRAM_WORDS must be between 1 and 256.");
            $finish;
        end
        else begin
            file_handle = $fopen(PROGRAM_FILE, "r");
            if (file_handle == 0) begin
                $display("ERROR: Cannot open %0s", PROGRAM_FILE);
                $display("Place program.hex in the simulation working directory.");
                $finish;
            end
            else begin
                $fclose(file_handle);
                $readmemh(PROGRAM_FILE, mem, 0, PROGRAM_WORDS - 1);
                $display("Loaded %0d instructions from %0s",
                         PROGRAM_WORDS, PROGRAM_FILE);
            end
        end
    end

    assign inst = (pc < 32'd1024 && pc[1:0] == 2'b00)
                ? mem[pc[9:2]] : 32'h00000013;
endmodule
