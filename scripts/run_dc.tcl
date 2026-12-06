# ==============================================================================
# scripts/run_dc.tcl - Síntese Lógica Hierárquica (Synopsys Design Compiler NXT)
# ==============================================================================

source setup.tcl
set TOP_MODULE "soc_top"

# Substitui ../rtl/soc_top.v (blackboxes vazias) pelos wrappers reais de SRAM + JTAG
analyze -format verilog -define SYNTHESIS [list \
    ../rtl/soc_top/soc_top.v \
    ../rtl/sram_32k_banked.v \
    ../rtl/boot_sram_jtag_wrapper.v \
    ../rtl/vexriscv/VexRiscv.v \
    ../rtl/vexriscv/InstructionCache.v \
    ../rtl/vexriscv/DataCache.v]

elaborate $TOP_MODULE
current_design $TOP_MODULE
link

# Evita que o DC tente otimizar ou reescrever o interior das macros físicas SRAM
set_dont_touch [get_cells -hierarchical -filter "ref_name =~ SRAM1RW*"]

check_design > ../outputs/reports/check_design.txt

if {[file exists "constraints.sdc"]} {
    source constraints.sdc
}

if {[get_clocks -quiet sys_clk] != ""} {
    set_fix_hold [get_clocks sys_clk]
}

group_path -name reg2reg -from [all_registers -clock_pins] -to [all_registers -data_pins] -weight 5.0
group_path -name in2reg  -from [all_inputs]
group_path -name reg2out -to [all_outputs]

# Preserva apenas as fronteiras principais para os relatórios hierárquicos
set_ungroup [get_cells {VexRiscv u_boot_rom u_main_sram}] false
set_boundary_optimization [get_cells {VexRiscv u_boot_rom u_main_sram}] false
set_dont_touch [get_nets {simsoc_dat_r[*] simsoc_adr[*]}]

compile_ultra -no_boundary_optimization
compile_ultra -incremental -no_boundary_optimization -timing_high_effort_script

change_names -rules verilog -hierarchy
write -format verilog -hierarchy -output ../outputs/netlist/soc_top_mapped.v
write -format ddc     -hierarchy -output ../outputs/netlist/soc_top_mapped.ddc
write_sdc ../outputs/netlist/soc_top_mapped.sdc

if {[file exists "../inputs/saif/soc_top.saif"] && [file size "../inputs/saif/soc_top.saif"] > 0} {
    read_saif -auto_map_names -input ../inputs/saif/soc_top.saif -instance tb_soc_top_gls/uut -verbose
    report_saif -hier > ../outputs/reports/saif_annotation.txt
}

report_area -hierarchy > ../outputs/reports/area_report.txt
report_timing -max_paths 10 -delay_type max > ../outputs/reports/timing_max_report.txt
report_timing -max_paths 10 -delay_type min > ../outputs/reports/timing_min_report.txt
report_power -hierarchy -analysis_effort high > ../outputs/reports/power_report.txt
report_qor > ../outputs/reports/qor_report.txt

puts "=========================================="
puts " SÍNTESE CONCLUÍDA COM SUCESSO! "
puts "=========================================="
exit