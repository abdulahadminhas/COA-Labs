// Lab 10 - Task 1: RV32 datapath (PC, IMEM, register file, ImmGen, branch comparator, ALU, muxes) + testbench
`timescale 1ns/1ps

module pc_reg(
    input clk, reset,
    input [31:0] next_pc,
    output reg [31:0] pc
);
    always @(posedge clk or posedge reset)
        if (reset)
            pc <= 32'd0;
        else
            pc <= next_pc;

endmodule

module instruction_memory(
    input [31:0] pc,
    output [31:0] inst
);
    reg [31:0] mem [0:63];
    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            mem[i] = 32'h00000013;

        mem[0] = 32'h00700293;
        mem[1] = 32'h00500313;
        mem[2] = 32'h006283B3;
        mem[3] = 32'h40628433;
        mem[4] = 32'h00038463;
        mem[5] = 32'h008384B3;
    end

    assign inst = (pc[31:8] == 0 && pc[1:0] == 0)
                ? mem[pc[7:2]] : 32'h00000013;

endmodule

module register_file_RV32(
    input clk, rst, we,
    input [4:0] rs1, rs2, rd,
    input [31:0] wdata,
    output [31:0] rdata1, rdata2
);

    reg [31:0] registers [0:31];
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst)
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 0;
        else if (we && rd != 0)
            registers[rd] <= wdata;
    end

    assign rdata1 = (rs1 == 0) ? 32'd0 : registers[rs1];
    assign rdata2 = (rs2 == 0) ? 32'd0 : registers[rs2];

endmodule


module immediate_generator(
    input [31:0] inst,
    input [1:0] ImmSel,
    output reg [31:0] Imm
);

    always @(*) begin
        case (ImmSel)

            2'b00:
                Imm = {{20{inst[31]}}, inst[31:20]};
            2'b01:
                Imm = {{20{inst[31]}},
                        inst[31:25], inst[11:7]};
            2'b10:
                Imm = {{19{inst[31]}},
                        inst[31], inst[7],
                        inst[30:25], inst[11:8], 1'b0};
            2'b11:
                Imm = {{11{inst[31]}},
                        inst[31], inst[19:12],
                        inst[20], inst[30:21], 1'b0};
        endcase
    end

endmodule

module branch_comparator(
    input [31:0] DataA, DataB,
    output BrEq, BrLT
);

    assign BrEq = (DataA == DataB);
    assign BrLT = ($signed(DataA) < $signed(DataB));
endmodule

module alu_32bit(
    input [31:0] A, B,
    input [2:0] ALUSel,
    output reg [31:0] result
);
    always @(*) begin
        case (ALUSel)

            3'b000: result = A + B;
            3'b001: result = A - B;
            3'b010: result = A & B;
            3'b011: result = A | B;
            3'b100: result = A ^ B;

            3'b101:
                result = ($signed(A) < $signed(B))
                       ? 32'd1 : 32'd0;
            default: result = 32'd0;
        endcase
    end

endmodule

module datapath_top(
    input clk, reset,
    input PCSel, RegWEn, ASel, BSel,
    input [2:0] ALUSel,
    input [1:0] ImmSel, WBSel,

    output [31:0] pc, inst, alu_result, wb,
    output BrEq, BrLT
);
    wire [31:0] pc4, next_pc;
    wire [31:0] DataA, DataB;
    wire [31:0] Imm, A, B;

    assign pc4 = pc + 32'd4;
    assign next_pc = PCSel ? alu_result : pc4;

    pc_reg PC(clk, reset, next_pc, pc);
    instruction_memory IM(pc, inst);

    register_file_RV32 RF(
        clk, reset, RegWEn,
        inst[19:15],
        inst[24:20],
        inst[11:7],
        wb,
        DataA, DataB
    );
    immediate_generator IG(inst, ImmSel, Imm);

    branch_comparator BC(
        DataA, DataB, BrEq, BrLT
    );

    // ALU Input Multiplexers
    assign A = ASel ? pc : DataA;
    assign B = BSel ? Imm : DataB;

    alu_32bit ALU(A, B, ALUSel, alu_result);

    assign wb = (WBSel == 2'b00) ? alu_result :
                (WBSel == 2'b01) ? pc4 : 32'd0;
endmodule

module tb_datapath_top;

    reg clk = 0;
    reg reset = 0;
    reg PCSel = 0;
    reg RegWEn = 0;
    reg ASel = 0;
    reg BSel = 0;
    reg [2:0] ALUSel = 0;
    reg [1:0] ImmSel = 0;
    reg [1:0] WBSel = 0;
    wire [31:0] pc, inst, alu_result, wb;
    wire BrEq, BrLT;

    integer errors = 0;
    reg [31:0] testA = 0;
    reg [31:0] testB = 0;
    reg [2:0] testOp = 0;
    wire [31:0] testResult;
    wire testEq, testLT;

    alu_32bit testALU(
        testA, testB, testOp, testResult
    );
    branch_comparator testBC(
        testA, testB, testEq, testLT
    );
    datapath_top dut(
        clk, reset,
        PCSel, RegWEn, ASel, BSel,
        ALUSel, ImmSel, WBSel,
        pc, inst, alu_result, wb,
        BrEq, BrLT
    );
    always #5 clk = ~clk;

    task check32;
        input [31:0] got, expected;
        input [8*48-1:0] label;

        begin
            if (got !== expected) begin
                $display(
                    "FAIL %0s: got=%h expected=%h",
                    label, got, expected
                );
                errors = errors + 1;
            end
            else
                $display(
                    "PASS %0s = %h", label, got
                );
        end
    endtask

    task check1;
        input got, expected;
        input [8*48-1:0] label;

        begin
            if (got !== expected) begin
                $display(
                    "FAIL %0s: got=%b expected=%b",
                    label, got, expected
                );
                errors = errors + 1;
            end
            else
                $display(
                    "PASS %0s = %b", label, got
                );
        end
    endtask

    task step;
        input [31:0] expected_pc;
        input [31:0] expected_alu;
        begin
            #1;
            check32(pc, expected_pc, "instruction PC");
            check32(
                alu_result,
                expected_alu,
                "instruction ALU"
            );
            @(posedge clk);
            #1;
        end
    endtask

    initial begin

        #1;
        reset = 1;
        #1;

        check32(pc, 0, "reset PC");

        @(negedge clk);
        reset = 0;

        RegWEn = 1;
        BSel = 1;
        ImmSel = 0;
        ALUSel = 0;
        WBSel = 0;

        step(0, 7);

        step(4, 5);

        BSel = 0;
        step(8, 12);

        ALUSel = 1;
        step(12, 2);

        RegWEn = 0;
        ALUSel = 0;

        #1;
        check32(pc, 16, "BEQ PC");
        check1(BrEq, 0, "BEQ not taken");

        @(posedge clk);
        #1;

        RegWEn = 1;
        step(20, 14);

        RegWEn = 0;
        check32(dut.RF.registers[5], 7, "x5");
        check32(dut.RF.registers[6], 5, "x6");
        check32(dut.RF.registers[7], 12, "x7");
        check32(dut.RF.registers[8], 2, "x8");
        check32(dut.RF.registers[9], 14, "x9");

        @(negedge clk);
        reset = 1;
        #1;
        check32(pc, 0, "reset again");

        reset = 0;
        RegWEn = 0;
        PCSel = 0;
        repeat (3) begin
            @(posedge clk);
            #1;
        end
        check32(pc, 12, "three PC+4 steps");

        @(negedge clk);
        dut.IM.mem[3] = 32'hfff00293;
        ImmSel = 0;
        #1;
        check32(
            dut.Imm, 32'hffffffff,
            "I negative"
        );
        dut.IM.mem[3] = 32'h00700293;
        #1;
        check32(dut.Imm, 7, "I positive");
        dut.IM.mem[3] = 32'h005002a3;
        ImmSel = 1;
        #1;
        check32(dut.Imm, 5, "S positive");
        dut.IM.mem[3] = 32'hfe000fa3;
        #1;
        check32(
            dut.Imm, 32'hffffffff,
            "S negative"
        );

        dut.IM.mem[3] = 32'h00000463;
        ImmSel = 2;
        #1;
        check32(dut.Imm, 8, "B forward +8");

        dut.IM.mem[3] = 32'hfe000ce3;
        #1;
        check32(
            dut.Imm, 32'hfffffff8,
            "B backward -8"
        );
        dut.IM.mem[3] = 32'h0080006f;
        ImmSel = 3;
        #1;
        check32(dut.Imm, 8, "J forward +8");

        dut.IM.mem[3] = 32'h40628433;

        reset = 1;
        #1;
        reset = 0;
        @(negedge clk);
        dut.IM.mem[0] = 32'h00000463;

        ASel = 1;
        BSel = 1;
        ImmSel = 2;
        ALUSel = 0;
        PCSel = 1;

        #1;
        check32(dut.next_pc, 8, "PC target mux");
        PCSel = 0;
        #1;
        check32(dut.next_pc, 4, "PC sequential mux");
        WBSel = 1;
        #1;
        check32(wb, 4, "WB PC+4");
        WBSel = 0;
        #1;
        check32(wb, 8, "WB ALU");
        RegWEn = 0;
        PCSel = 1;

        @(posedge clk);
        #1;
        check32(pc, 8, "PC target clocked");
        PCSel = 0;
        dut.IM.mem[0] = 32'h00700293;

        @(negedge clk);
        reset = 1;
        #1;
        reset = 0;

        dut.IM.mem[0] = 32'h00700013;
        ASel = 0;
        BSel = 1;
        ImmSel = 0;
        ALUSel = 0;
        RegWEn = 1;
        @(posedge clk);
        #1;
        check32(
            dut.RF.registers[0],
            0,
            "x0 write ignored"
        );

        @(negedge clk);
        reset = 1;
        #1;
        reset = 0;
        dut.IM.mem[0] = 32'h00700293;
        RegWEn = 0;

        @(posedge clk);
        #1;
        check32(
            dut.RF.registers[5],
            0,
            "write disabled"
        );
        @(negedge clk);
        reset = 1;
        #1;
        reset = 0;

        RegWEn = 1;

        @(posedge clk);
        #1;
        dut.IM.mem[1] = 32'h005282b3;
        #1;
        check32(dut.DataA, 7, "read port A");
        check32(dut.DataB, 7, "read port B");
        dut.IM.mem[1] = 32'h00500313;
        RegWEn = 0;

        testA = 32'd12;
        testB = 32'd5;
        testOp = 0;
        #1;
        check32(testResult, 17, "ALU ADD");

        // SUB
        testOp = 1;
        #1;
        check32(testResult, 7, "ALU SUB");

        // AND
        testOp = 2;
        #1;
        check32(testResult, 4, "ALU AND");

        // OR
        testOp = 3;
        #1;
        check32(testResult, 13, "ALU OR");

        // XOR
        testOp = 4;
        #1;
        check32(testResult, 9, "ALU XOR");

        // SLT false
        testOp = 5;
        #1;
        check32(testResult, 0, "ALU SLT false");

        testA = 32'hffffffff;
        testB = 1;
        testOp = 5;
        #1;
        check32(testResult, 1, "ALU signed SLT");
        check1(testLT, 1, "signed branch LT");
        check1(testEq, 0, "branch unequal");

        testB = 32'hffffffff;
        #1;
        check1(testEq, 1, "branch equal");

        testA = 32'h7fffffff;
        testB = 1;
        testOp = 0;

        #1;
        check32(
            testResult,
            32'h80000000,
            "ALU overflow boundary"
        );
        testA = 0;
        testB = 0;
        #1;
        check32(testResult, 0, "ALU zero operands");

        if (errors == 0)
            $display("DATAPATH TESTS PASSED");
        else
            $display(
                "DATAPATH TESTS FAILED: %0d errors",
                errors
            );
        $finish;
    end
endmodule
