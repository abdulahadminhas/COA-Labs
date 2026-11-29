# Lab 9 – Register File (Verilog)
Abdul Ahad Minhas | 24i-6531 | CE-A

| File | Task | What it does |
|---|---|---|
| `task1_register_file_4x4.v` | 1 | 4×4 register file: 2→4 decoder, four 4-bit registers, two 4:1 muxes |
| `task2_tb_register_file_4x4.v` | 2 | Testbench: writes 6, 3, 13 to regs 1–3 and reads them back |
| `task3_tb_register_file_RV32.v` | 3 | Testbench for the 32×32 RV32 register file (x0 always 0) |
| `register_file_RV32.v` | 3 | Design under test for Task 3 |

Task 4 is a Logisim circuit, so it has no `.v` file.

**Note:** the Lab 9 report only contains the Task 3 testbench. `register_file_RV32.v` is the same module used in the Lab 10 report, added so the testbench compiles.

**Run:**
```
iverilog -o t2 task1_register_file_4x4.v task2_tb_register_file_4x4.v && vvp t2
iverilog -o t3 register_file_RV32.v task3_tb_register_file_RV32.v && vvp t3
```
Expected: `TASK 1 AND 2 PASSED`, `REGISTER 3 TEST PASSED`, `TEST PASSED`.
