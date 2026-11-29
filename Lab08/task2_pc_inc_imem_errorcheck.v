// Lab 8 - Task 2: auto-increment PC + instruction memory with address check + testbench
module program_counter (
    input clk,
    input reset,
    input load,
    input inc,
    input [7:0] in,
    output reg [7:0] pc_out
);
    always @(posedge clk or posedge reset) begin
        if (reset)     pc_out <= 8'b00000000;
        else if (load) pc_out <= in;
        else if (inc)  pc_out <= pc_out + 8'd1;
    end
endmodule

module instruction_memory (
    input [7:0] addr,
    output reg [7:0] instruction
);
    reg [7:0] memory [0:15];
    integer i;
    initial begin
        for (i = 0; i < 16; i = i + 1) memory[i] = 8'b00000000;
        memory[0] = 8'b00000001;
        memory[1] = 8'b00000010;
        memory[2] = 8'b00000011;
        memory[3] = 8'b00000100;
    end
    always @(addr) begin
        if (addr > 8'd15)
            instruction = 8'b00000000;   // error handling: invalid address
        else
            instruction = memory[addr];
    end
endmodule

module testbench;
    reg clk, reset, load, inc;
    reg [7:0] in;
    wire [7:0] pc_out, instruction;

    program_counter pc (.clk(clk), .reset(reset), .load(load), .inc(inc), .in(in), .pc_out(pc_out));
    instruction_memory im (.addr(pc_out), .instruction(instruction));

    always #5 clk = ~clk;

    initial begin
        clk = 0; reset = 1; load = 0; inc = 0; in = 0;
        #10 reset = 0;
        inc = 1;
        #200 $finish;
    end

    initial $monitor("t=%0t pc_out=%0d instruction=%b", $time, pc_out, instruction);
endmodule
