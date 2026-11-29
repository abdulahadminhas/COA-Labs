# Lab 10 – RV32 Datapath (Verilog)
Abdul Ahad Minhas | 24i-6531 | CE-A

| File | Task | What it does |
|---|---|---|
| `task1_datapath_rv32.v` | 1 | `pc_reg`, `instruction_memory`, `register_file_RV32`, `immediate_generator`, `branch_comparator`, `alu_32bit`, `datapath_top` and testbench `tb_datapath_top` |

Task 2 is the Logisim datapath, so it has no `.v` file.

**Run** (single file, top module `tb_datapath_top`):
```
iverilog -g2012 -o dp task1_datapath_rv32.v && vvp dp
```
Expected last line: `DATAPATH TESTS PASSED`.
