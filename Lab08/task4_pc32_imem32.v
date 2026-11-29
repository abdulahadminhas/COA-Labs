// Lab 8 - Task 4: 32-bit PC + 32-bit instruction memory + self-checking testbench
module pc32 (
    input clk,
    input reset,
    output reg [31:0] pc_out
);
    always @(posedge clk or posedge reset) begin
        if (reset)
            pc_out <= 32'h00000000;
        else
            pc_out <= pc_out + 32'd4;
    end
endmodule

module instruction_memory32 (
    input [31:0] addr,
    output [31:0] instruction
);
    reg [31:0] memory [0:15];
    integer i;
    initial begin
        for (i = 0; i < 16; i = i + 1) memory[i] = 32'h00000013;
        memory[0] = 32'h00500093;
        memory[1] = 32'h00A00113;
        memory[2] = 32'h002081B3;
        memory[3] = 32'h00302023;
        memory[4] = 32'h00002203;
        memory[5] = 32'h401102B3;
    end
    assign instruction = (addr < 32'd64) ? memory[addr[5:2]] : 32'h00000000;
endmodule

module testbench;
    reg clk, reset;
    wire [31:0] pc_out, instruction;
    reg [31:0] expected [0:5];
    integer n, errors;

    pc32 pc (.clk(clk), .reset(reset), .pc_out(pc_out));
    instruction_memory32 im (.addr(pc_out), .instruction(instruction));

    always #5 clk = ~clk;

    initial begin
        expected[0] = 32'h00500093; expected[1] = 32'h00A00113; expected[2] = 32'h002081B3;
        expected[3] = 32'h00302023; expected[4] = 32'h00002203; expected[5] = 32'h401102B3;
        errors = 0; clk = 0; reset = 1; #12 reset = 0;
        #1 $display("t=%0t PC=0x%08h instruction=0x%08h", $time, pc_out, instruction);
        if (instruction !== expected[0]) errors = errors + 1;
        for (n = 1; n < 10; n = n + 1) begin
            @(posedge clk); #1;
            $display("t=%0t PC=0x%08h instruction=0x%08h", $time, pc_out, instruction);
            if (n < 6 && instruction !== expected[n]) begin errors = errors + 1; $display("FAIL at n=%0d", n); end
        end
        if (errors == 0) $display("PASS: sequential fetch at 0x00, 0x04, 0x08, 0x0C, ...");
        $finish;
    end
endmodule
