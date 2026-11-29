# Lab 8 – Program Counter & Instruction Memory (Verilog)
Abdul Ahad Minhas | 24i-6531 | CE-A

| File | Task | What it does |
|---|---|---|
| `task1_pc4bit_imem.v` | 1 | 4-bit PC + 8-bit instruction memory; manual testbench |
| `task2_pc_inc_imem_errorcheck.v` | 2 | PC auto-increments by 1; memory returns 0 for address > 15 |
| `task3_pc32_imem4bit.v` | 3 | 32-bit PC (+4 per clock, reset to 0); self-checking testbench |
| `task4_pc32_imem32.v` | 4 | 32-bit PC + 32-bit instruction memory; checks fetch at 0x00, 0x04, 0x08… |

Task 5 is a Logisim circuit (PC register, +4 adder, splitter, ROM), so it has no `.v` file.

**Run** (each file is standalone, top module `testbench`):
```
iverilog -o sim task3_pc32_imem4bit.v && vvp sim
```
Tasks 3 and 4 print `PASS` when everything matches.
