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
