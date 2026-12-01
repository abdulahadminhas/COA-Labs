`timescale 1ns/1ps
module test_bench;
    reg clk, reset;
    wire [31:0] pc, inst, alu_result, wb;
    reg [31:0] expected [0:31];
    integer i;
    integer errors;

    processor_top #(
        .PROGRAM_FILE("program.hex"), .PROGRAM_WORDS(60)
    ) dut (
        .clk(clk), .reset(reset),
        .pc(pc), .inst(inst), .alu_result(alu_result), .wb(wb)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (!reset)
            $display("PC=%08h INST=%08h ALU=%08h WB=%08h",
                     pc, inst, alu_result, wb);
    end

    initial begin
        clk = 0;
        reset = 1;
        errors = 0;

        for (i = 0; i < 32; i = i + 1)
            expected[i] = 32'd0;

        expected[0]  = 32'h00000000;
        expected[1]  = 32'h0000000a;
        expected[2]  = 32'h00000014;
        expected[3]  = 32'h0000001e;
        expected[4]  = 32'h0000001e;
        expected[5]  = 32'h00000000;
        expected[6]  = 32'h000000c0;
        expected[7]  = 32'h12345000;
        expected[8]  = 32'h00001028;
        expected[9]  = 32'hffffffff;
        expected[10] = 32'h00000001;
        expected[11] = 32'h00000000;
        expected[12] = 32'h00000028;
        expected[13] = 32'h0fffffff;
        expected[14] = 32'hffffffff;
        expected[15] = 32'hffffffff;
        expected[16] = 32'h000000ff;
        expected[17] = 32'hffffffff;
        expected[18] = 32'h0000ffff;
        expected[19] = 32'h0000000a;
        expected[20] = 32'h00000000;
        expected[21] = 32'h0000001e;
        expected[22] = 32'h0000001e;
        expected[23] = 32'h00000000;
        expected[24] = 32'h00000014;
        expected[25] = 32'h7fffffff;
        expected[26] = 32'hffffffff;
        expected[27] = 32'h00000001;
        expected[28] = 32'h00000000;
        expected[29] = 32'h00000055;
        expected[30] = 32'h00000055;
        expected[31] = 32'h0000005a;

        // Hold reset across a rising edge to clear DMEM.
        #12;
        reset = 0;

        repeat (80) begin
            @(posedge clk);
            #1;
        end

        for (i = 0; i < 32; i = i + 1) begin
            if (dut.RF.registers[i] !== expected[i]) begin
                errors = errors + 1;
                $display("FAIL x%0d: actual=%08h expected=%08h",
                         i, dut.RF.registers[i], expected[i]);
            end
            else
                $display("PASS x%0d = %08h", i, dut.RF.registers[i]);
        end

        if (dut.DM.mem[0] !== 32'h0000001e) begin
            errors = errors + 1;
            $display("FAIL memory[0]: actual=%08h expected=0000001e",
                     dut.DM.mem[0]);
        end
        else
            $display("PASS memory[0] = 0000001e");

        if (dut.DM.mem[1] !== 32'hffff00ff) begin
            errors = errors + 1;
            $display("FAIL memory[1]: actual=%08h expected=ffff00ff",
                     dut.DM.mem[1]);
        end
        else
            $display("PASS memory[1] = ffff00ff");

        if (pc !== 32'd236) begin
            errors = errors + 1;
            $display("FAIL final PC: actual=%08h expected=000000ec", pc);
        end
        else
            $display("PASS final PC = 000000ec");

        if (errors == 0)
            $display("RV32 PROCESSOR TESTS PASSED");
        else
            $display("RV32 PROCESSOR TESTS FAILED: %0d errors", errors);
        $finish;
    end
endmodule
