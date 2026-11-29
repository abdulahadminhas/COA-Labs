// Lab 8 - Task 3: 32-bit RV32 PC (+4) + 4-bit instruction memory + self-checking testbench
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

module instruction_memory (
    input [3:0] addr,
    output reg [7:0] instruction
);
    reg [7:0] memory [0:15];
    integer i;
    initial begin
        for (i = 0; i < 16; i = i + 1) memory[i] = 8'b00000000;
        memory[0]  = 8'b00000001;
        memory[4]  = 8'b00000010;
        memory[8]  = 8'b00000011;
        memory[12] = 8'b00000100;
    end
    always @(addr) instruction = memory[addr];
endmodule

module testbench;
    reg clk, reset;
    wire [31:0] pc_out;
    wire [3:0]  addr4 = pc_out[3:0];     // truncate: lower 4 bits drive the IM
    wire [7:0]  instruction;
    reg  [31:0] sampled;
    integer errors;

    pc32 pc (.clk(clk), .reset(reset), .pc_out(pc_out));
    instruction_memory im (.addr(addr4), .instruction(instruction));

    always #5 clk = ~clk;

    initial begin
        errors = 0; clk = 0; reset = 1; #12;
        if (pc_out !== 32'h0) begin errors = errors + 1; $display("FAIL: reset"); end
        else $display("PASS: PC reset to 0x%08h", pc_out);
        reset = 0;
        repeat (10) begin
            @(posedge clk); #1; sampled = pc_out;
            $display("t=%0t pc_out=0x%08h addr4=0x%h instruction=%b", $time, pc_out, addr4, instruction);
            @(negedge clk);
            if (pc_out !== sampled) begin errors = errors + 1; $display("FAIL: PC changed between edges"); end
        end
        if (errors == 0) $display("PASS: reset OK and PC stable between clock edges");
        $finish;
    end
endmodule
