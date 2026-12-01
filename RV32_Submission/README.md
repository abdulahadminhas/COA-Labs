# RV32 processor Verilog submission

This folder separates the processor into one Verilog file per module. The testbench is named `test_bench`. The instruction memory reads the supplied 60-word program using `$readmemh`; the testbench does not write instructions into the ROM.

## Files

| File | Purpose |
|---|---|
| pc_reg.v | 32-bit program counter |
| instruction_memory.v | 256-word ROM and external program loading |
| register_file_RV32.v | 32-register file with x0 protection |
| immediate_generator.v | I, S, B, U, and J immediates |
| branch_comparator.v | Signed/unsigned branch comparisons |
| alu_32bit.v | Eleven project ALU operations |
| data_memory.v | Little-endian byte/half-word/word memory accesses |
| control_unit.v | Decode all 37 project instructions |
| processor_top.v | Datapath, multiplexers, and module connections |
| test_bench.v | Clock/reset generation and final-state checks |
| program.asm | Assembly corresponding exactly to program.hex |
| program.hex | 60 machine instructions |
| run.do | ModelSim compilation and simulation commands |
| CODE_LISTING.md | All source files together for convenient reading |

## Run in ModelSim

1. Extract this folder from the ZIP. Do not run it inside the ZIP viewer.
2. In ModelSim, change the working directory to the extracted folder, or run the script using its full path.
3. Enter `do run.do` in the Transcript window.
4. Check the final message: `RV32 PROCESSOR TESTS PASSED`.

The script sets the working directory to its own folder, compiles the ten Verilog files explicitly, and starts `work.test_bench`. Do not compile the previous combined `rv32_processor.v` alongside these files: it defines the same module names.

Manual commands, from this folder:

```tcl
vlib work
vlog pc_reg.v instruction_memory.v register_file_RV32.v immediate_generator.v branch_comparator.v alu_32bit.v data_memory.v control_unit.v processor_top.v test_bench.v
vsim -onfinish stop work.test_bench
add wave -r sim:/test_bench/*
run -all
```

Skip `vlib work` if the library already exists. If another simulation is open, use `quit -sim` first. A note at `$finish` is normal.

## Program and expected results

`program.asm` starts at byte address zero and assumes 32-bit RV32I instructions with no compressed extension. Each instruction occupies one line of `program.hex`, in the same order. Do not change or insert instructions without updating branch/jump targets, the machine code, the expected results, and PROGRAM_WORDS when applicable.

After 80 active clock edges:

- All 32 registers must match the expected array in test_bench.v.
- x0 and x5 remain zero; x3 and x4 equal 30.
- x6 is 0x000000C0, the JALR return address.
- x23 is zero after the backward-branch loop.
- The word at byte address 0 is 0x0000001E.
- The word at byte address 4 is 0xFFFF00FF.
- PC is 0x000000EC, where JAL x0,0 intentionally repeats until the testbench finishes.

WB can show a value during branches or stores without a register write: RegWEn determines whether the value is committed.

## Control encodings

- ALUSel: 0 ADD, 1 SUB, 2 SLL, 3 SLT, 4 SLTU, 5 XOR, 6 SRL, 7 SRA, 8 OR, 9 AND, 10 pass B.
- ImmSel: 0 I, 1 S, 2 B, 3 U, 4 J.
- WBSel: 0 data memory, 1 ALU, 2 PC+4.
- ASel: 0 register operand A, 1 PC.
- BSel: 0 register operand B, 1 immediate.
- BrUn: 0 signed comparison, 1 unsigned comparison.
- PCSel: 0 PC+4, 1 target. JALR clears target bit 0.

## Scope and verification

This package retains the processor behavior from the earlier implementation and separates its modules. Its assembly/machine-code correspondence and expected program results were checked with an independent reference model. No new ModelSim or other HDL simulator run was available when this separated package was prepared; rerun `do run.do` before submission.

Instruction and data memories are each 1 KB. Half-word and word accesses must be naturally aligned. Invalid data reads return zero; invalid stores are ignored. Invalid instruction-fetch addresses return NOP. Unsupported instructions have no register/memory writes or redirects; there is no exception/trap implementation. FENCE, ECALL, EBREAK, compressed instructions, and privileged architecture are outside the project implementation. The synchronous DMEM reset requires reset to span a rising clock edge.

This is the Verilog/program portion of the submission. The required Logisim processor is a separate deliverable and is not included here.
