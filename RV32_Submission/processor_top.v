`timescale 1ns/1ps
module processor_top #(
    parameter PROGRAM_FILE = "program.hex",
    parameter PROGRAM_WORDS = 60
)(
    input clk, reset,
    output [31:0] pc, inst, alu_result, wb
);
    wire PCSel, RegWEn, BrUn, ASel, BSel, MemRW, is_jalr;
    wire [2:0] ImmSel;
    wire [3:0] ALUSel;
    wire [1:0] WBSel;
    wire BrEq, BrLT;
    wire [31:0] pc4, next_pc, target;
    wire [31:0] DataA, DataB, Imm, A, B, mem_data;
    wire memory_write;

    assign pc4 = pc + 32'd4;
    assign target = is_jalr ? {alu_result[31:1], 1'b0} : alu_result;
    assign next_pc = PCSel ? target : pc4;
    assign A = ASel ? pc : DataA;
    assign B = BSel ? Imm : DataB;
    assign memory_write = MemRW & ~reset;

    // Project convention: 00=memory, 01=ALU, 10=PC+4.
    assign wb = (WBSel == 2'b00) ? mem_data :
                (WBSel == 2'b01) ? alu_result :
                (WBSel == 2'b10) ? pc4 : 32'd0;

    pc_reg PC (
        .clk(clk), .reset(reset), .next_pc(next_pc), .pc(pc)
    );

    instruction_memory #(
        .PROGRAM_FILE(PROGRAM_FILE), .PROGRAM_WORDS(PROGRAM_WORDS)
    ) IM (
        .pc(pc), .inst(inst)
    );

    register_file_RV32 RF (
        .clk(clk), .reset(reset), .RegWEn(RegWEn),
        .rs1(inst[19:15]), .rs2(inst[24:20]), .rd(inst[11:7]),
        .wdata(wb), .DataA(DataA), .DataB(DataB)
    );

    immediate_generator IG (
        .inst(inst), .ImmSel(ImmSel), .Imm(Imm)
    );

    branch_comparator BC (
        .DataA(DataA), .DataB(DataB), .BrUn(BrUn),
        .BrEq(BrEq), .BrLT(BrLT)
    );

    alu_32bit ALU (
        .A(A), .B(B), .ALUSel(ALUSel), .result(alu_result)
    );

    data_memory DM (
        .clk(clk), .reset(reset), .MemRW(memory_write),
        .addr(alu_result), .DataW(DataB), .funct3(inst[14:12]),
        .DataR(mem_data)
    );

    control_unit CU (
        .inst(inst), .BrEq(BrEq), .BrLT(BrLT),
        .PCSel(PCSel), .RegWEn(RegWEn), .BrUn(BrUn),
        .ASel(ASel), .BSel(BSel), .MemRW(MemRW), .is_jalr(is_jalr),
        .ImmSel(ImmSel), .ALUSel(ALUSel), .WBSel(WBSel)
    );
endmodule
