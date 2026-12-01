# RV32 processor complete source listing

Each section is a separate file. Save the individual files from the ZIP in the same folder. Do not compile this Markdown file or the old combined processor file.

## pc_reg.v

```verilog
`timescale 1ns/1ps
module pc_reg (
    input clk, reset,
    input [31:0] next_pc,
    output reg [31:0] pc
);
    always @(posedge clk or posedge reset) begin
        if (reset) pc <= 32'd0;
        else       pc <= next_pc;
    end
endmodule
```

## instruction_memory.v

```verilog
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
```

## register_file_RV32.v

```verilog
`timescale 1ns/1ps
module register_file_RV32 (
    input clk, reset, RegWEn,
    input [4:0] rs1, rs2, rd,
    input [31:0] wdata,
    output [31:0] DataA, DataB
);
    reg [31:0] registers [0:31];
    integer i;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'd0;
        end
        else if (RegWEn && rd != 5'd0)
            registers[rd] <= wdata;
    end

    assign DataA = (rs1 == 5'd0) ? 32'd0 : registers[rs1];
    assign DataB = (rs2 == 5'd0) ? 32'd0 : registers[rs2];
endmodule
```

## immediate_generator.v

```verilog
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
```

## branch_comparator.v

```verilog
`timescale 1ns/1ps
module branch_comparator (
    input [31:0] DataA, DataB,
    input BrUn,
    output BrEq, BrLT
);
    assign BrEq = (DataA == DataB);
    assign BrLT = BrUn ? (DataA < DataB)
                      : ($signed(DataA) < $signed(DataB));
endmodule
```

## alu_32bit.v

```verilog
`timescale 1ns/1ps
module alu_32bit (
    input [31:0] A, B,
    input [3:0] ALUSel,
    output reg [31:0] result
);
    always @(*) begin
        case (ALUSel)
            4'b0000: result = A + B;                    // ADD
            4'b0001: result = A - B;                    // SUB
            4'b0010: result = A << B[4:0];              // SLL
            4'b0011: result = ($signed(A) < $signed(B))
                           ? 32'd1 : 32'd0;            // SLT
            4'b0100: result = (A < B) ? 32'd1 : 32'd0;  // SLTU
            4'b0101: result = A ^ B;                    // XOR
            4'b0110: result = A >> B[4:0];              // SRL
            4'b0111: result = $signed(A) >>> B[4:0];     // SRA
            4'b1000: result = A | B;                    // OR
            4'b1001: result = A & B;                    // AND
            4'b1010: result = B;                        // LUI
            default: result = 32'd0;
        endcase
    end
endmodule
```

## data_memory.v

```verilog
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
```

## control_unit.v

```verilog
`timescale 1ns/1ps
module control_unit (
    input [31:0] inst,
    input BrEq, BrLT,
    output reg PCSel, RegWEn, BrUn, ASel, BSel, MemRW, is_jalr,
    output reg [2:0] ImmSel,
    output reg [3:0] ALUSel,
    output reg [1:0] WBSel
);
    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;
    reg valid;

    assign opcode = inst[6:0];
    assign funct3 = inst[14:12];
    assign funct7 = inst[31:25];

    always @(*) begin
        PCSel = 0;
        RegWEn = 0;
        BrUn = 0;
        ASel = 0;
        BSel = 0;
        MemRW = 0;
        is_jalr = 0;
        ImmSel = 3'b000;
        ALUSel = 4'b0000;
        WBSel = 2'b01;
        valid = 0;

        case (opcode)
            // R-type arithmetic and logic.
            7'b0110011: begin
                RegWEn = 1;
                valid = (funct7 == 7'b0000000) ||
                        ((funct7 == 7'b0100000) &&
                         ((funct3 == 3'b000) || (funct3 == 3'b101)));
                case (funct3)
                    3'b000: ALUSel = inst[30] ? 4'b0001 : 4'b0000;
                    3'b001: ALUSel = 4'b0010;
                    3'b010: ALUSel = 4'b0011;
                    3'b011: ALUSel = 4'b0100;
                    3'b100: ALUSel = 4'b0101;
                    3'b101: ALUSel = inst[30] ? 4'b0111 : 4'b0110;
                    3'b110: ALUSel = 4'b1000;
                    3'b111: ALUSel = 4'b1001;
                endcase
            end

            // I-type arithmetic and logic.
            7'b0010011: begin
                valid = 1;
                RegWEn = 1;
                BSel = 1;
                ImmSel = 3'b000;
                case (funct3)
                    3'b000: ALUSel = 4'b0000; // ADDI always adds.
                    3'b001: begin
                        ALUSel = 4'b0010;
                        valid = (funct7 == 7'b0000000);
                    end
                    3'b010: ALUSel = 4'b0011;
                    3'b011: ALUSel = 4'b0100;
                    3'b100: ALUSel = 4'b0101;
                    3'b101: begin
                        ALUSel = inst[30] ? 4'b0111 : 4'b0110;
                        valid = (funct7 == 7'b0000000) ||
                                (funct7 == 7'b0100000);
                    end
                    3'b110: ALUSel = 4'b1000;
                    3'b111: ALUSel = 4'b1001;
                endcase
            end

            // Loads: LB, LH, LW, LBU, LHU.
            7'b0000011: begin
                valid = (funct3 == 3'b000) || (funct3 == 3'b001) ||
                        (funct3 == 3'b010) || (funct3 == 3'b100) ||
                        (funct3 == 3'b101);
                RegWEn = 1;
                BSel = 1;
                ImmSel = 3'b000;
                ALUSel = 4'b0000;
                WBSel = 2'b00;
            end

            // Stores: SB, SH, SW.
            7'b0100011: begin
                valid = (funct3 == 3'b000) || (funct3 == 3'b001) ||
                        (funct3 == 3'b010);
                BSel = 1;
                ImmSel = 3'b001;
                ALUSel = 4'b0000;
                MemRW = 1;
            end

            // Branches use the ALU to compute PC + immediate.
            7'b1100011: begin
                ASel = 1;
                BSel = 1;
                ImmSel = 3'b010;
                ALUSel = 4'b0000;
                BrUn = (funct3 == 3'b110) || (funct3 == 3'b111);
                case (funct3)
                    3'b000: begin valid = 1; PCSel = BrEq;  end // BEQ
                    3'b001: begin valid = 1; PCSel = !BrEq; end // BNE
                    3'b100: begin valid = 1; PCSel = BrLT;  end // BLT
                    3'b101: begin valid = 1; PCSel = !BrLT; end // BGE
                    3'b110: begin valid = 1; PCSel = BrLT;  end // BLTU
                    3'b111: begin valid = 1; PCSel = !BrLT; end // BGEU
                    default: begin valid = 0; PCSel = 0; end
                endcase
            end

            // JAL.
            7'b1101111: begin
                valid = 1;
                PCSel = 1;
                RegWEn = 1;
                ASel = 1;
                BSel = 1;
                ImmSel = 3'b100;
                ALUSel = 4'b0000;
                WBSel = 2'b10;
            end

            // JALR.
            7'b1100111: begin
                valid = (funct3 == 3'b000);
                PCSel = 1;
                RegWEn = 1;
                BSel = 1;
                is_jalr = 1;
                ImmSel = 3'b000;
                ALUSel = 4'b0000;
                WBSel = 2'b10;
            end

            // LUI.
            7'b0110111: begin
                valid = 1;
                RegWEn = 1;
                BSel = 1;
                ImmSel = 3'b011;
                ALUSel = 4'b1010;
            end

            // AUIPC.
            7'b0010111: begin
                valid = 1;
                RegWEn = 1;
                ASel = 1;
                BSel = 1;
                ImmSel = 3'b011;
                ALUSel = 4'b0000;
            end
            default: valid = 0;
        endcase

        // No writes or redirects for unsupported instructions.
        if (!valid) begin
            PCSel = 0;
            RegWEn = 0;
            BrUn = 0;
            ASel = 0;
            BSel = 0;
            MemRW = 0;
            is_jalr = 0;
            ImmSel = 3'b000;
            ALUSel = 4'b0000;
            WBSel = 2'b01;
        end
    end
endmodule
```

## processor_top.v

```verilog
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
```

## test_bench.v

```verilog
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
```

## program.hex

```text
00a00093
01400113
002081b3
00302023
00002203
00418463
00100293
0080036f
00200293
123453b7
00001417
fff00493
0014a533
0014b5b3
00209613
0044d693
4044d713
00900223
00400783
00404803
00901323
00601883
00605903
401109b3
0020fa33
0020eab3
0020cb33
00100b93
01709c33
0174dcb3
4174dd33
0004ad93
0014be13
0554fe93
05506f13
00ff4f93
00209463
00300293
0014c463
00400293
00115463
00500293
0090e463
00600293
0014f463
00700293
0c500b93
000b8367
00800293
07b00013
00208463
00109463
00114463
0014d463
0014e463
0090f463
00300b93
fffb8b93
fe0b9ee3
0000006f
```

## program.asm

```text
# RV32I program corresponding exactly to program.hex.
# Assemble as RV32I without compressed instructions; place .text at address 0.
# All instructions below are real instructions, not pseudo-instructions.
# Lnn denotes instruction index nn; its byte address is 4*nn.
.text
.globl _start
_start:
L00: addi x1, x0, 10
L01: addi x2, x0, 20
L02: add x3, x1, x2
L03: sw x3, 0(x0)
L04: lw x4, 0(x0)
L05: beq x3, x4, L07
L06: addi x5, x0, 1       # Must be skipped.
L07: jal x6, L09
L08: addi x5, x0, 2       # Must be skipped.
L09: lui x7, 0x12345
L10: auipc x8, 1
L11: addi x9, x0, -1
L12: slt x10, x9, x1
L13: sltu x11, x9, x1
L14: slli x12, x1, 2
L15: srli x13, x9, 4
L16: srai x14, x9, 4
L17: sb x9, 4(x0)
L18: lb x15, 4(x0)
L19: lbu x16, 4(x0)
L20: sh x9, 6(x0)
L21: lh x17, 6(x0)
L22: lhu x18, 6(x0)
L23: sub x19, x2, x1
L24: and x20, x1, x2
L25: or x21, x1, x2
L26: xor x22, x1, x2
L27: addi x23, x0, 1
L28: sll x24, x1, x23
L29: srl x25, x9, x23
L30: sra x26, x9, x23
L31: slti x27, x9, 0
L32: sltiu x28, x9, 1
L33: andi x29, x9, 0x55
L34: ori x30, x0, 0x55
L35: xori x31, x30, 15
L36: bne x1, x2, L38
L37: addi x5, x0, 3       # Must be skipped.
L38: blt x9, x1, L40
L39: addi x5, x0, 4       # Must be skipped.
L40: bge x2, x1, L42
L41: addi x5, x0, 5       # Must be skipped.
L42: bltu x1, x9, L44
L43: addi x5, x0, 6       # Must be skipped.
L44: bgeu x9, x1, L46
L45: addi x5, x0, 7       # Must be skipped.
L46: addi x23, x0, 197    # Address of L49 (196) with bit 0 set.
L47: jalr x6, 0(x23)      # Target becomes 196; return address is 192.
L48: addi x5, x0, 8       # Must be skipped.
L49: addi x0, x0, 123     # Must not change x0.
L50: beq x1, x2, L52      # Not taken.
L51: bne x1, x1, L53      # Not taken.
L52: blt x2, x1, L54      # Not taken.
L53: bge x9, x1, L55      # Not taken.
L54: bltu x9, x1, L56     # Not taken.
L55: bgeu x1, x9, L57     # Not taken.
L56: addi x23, x0, 3
L57: addi x23, x23, -1
L58: bne x23, x0, L57
L59: jal x0, L59          # Intentional final loop at PC=0xEC.
```

## run.do

```tcl
# Run from ModelSim: do run.do
# Resolve paths relative to this script, including program.hex.
set project_dir [file dirname [file normalize [info script]]]
cd $project_dir
catch {quit -sim}
onerror {abort}
if {![file isdirectory work]} {
    vlib work
}
vmap work work
vlog -work work pc_reg.v instruction_memory.v register_file_RV32.v immediate_generator.v branch_comparator.v alu_32bit.v data_memory.v control_unit.v processor_top.v test_bench.v
vsim -onfinish stop work.test_bench
add wave -r sim:/test_bench/*
run -all
wave zoom full
```
