# ==============================================================================
# scripts/run_dc.tcl - Script de Síntese Lógica Synopsys Design Compiler NXT
# ==============================================================================

# 1. Carregar configurações de PDK e bibliotecas
source setup.tcl

set TOP_MODULE "soc_top"

# 2. Análise dos arquivos RTL no caminho relativo a partir de 'scripts'
analyze -format verilog -define SYNTHESIS [list \
    ../rtl/soc_top/soc_top.v \
    ../rtl/soc_top.v \
    ../rtl/vexriscv/VexRiscv.v \
    ../rtl/vexriscv/cache_stubs.v]

# 3. Elaboração do módulo topo e vinculo de bibliotecas
elaborate $TOP_MODULE
current_design $TOP_MODULE
link

# 4. Verificação Formal do RTL (LINT)
check_design > ../outputs/reports/check_design.txt

# 5. Leitura das Restrições SDC
if {[file exists "constraints.sdc"]} {
    read_sdc constraints.sdc
}

# 6. Aplicação de Regras Especiais de Clock e Hold Timing
if {[get_clocks -quiet sys_clk] != ""} {
    # Define a rede de clock como ideal (evita bufferização prematura e zera Max Transition no clock)
    set_ideal_network [get_ports sys_clk]
    set_dont_touch_network [get_clocks sys_clk]
    
    # Instruição para o DC otimizar e corrigir caminhos de Hold
    set_fix_hold [get_clocks sys_clk]
}

# 7. Compilação e Mapeamento para SAED 32nm
compile_ultra -no_autoungroup

# Passe incremental para garantir eliminação de violações remanescentes de regras de design
compile_ultra -incremental -only_design_rules

# 8. Exportação da Netlist Final
change_names -rules verilog -hierarchy
write -format verilog -hierarchy -output ../outputs/netlist/soc_top_mapped.v

# 9. Relatórios Finais de PPA
report_area -hierarchy > ../outputs/reports/area_report.txt
report_timing -max_paths 10 -delay_type max > ../outputs/reports/timing_max_report.txt
report_timing -max_paths 10 -delay_type min > ../outputs/reports/timing_min_report.txt
report_power -hierarchy > ../outputs/reports/power_report.txt
report_qor > ../outputs/reports/qor_report.txt

puts "=========================================="
puts "  SÍNTESE CONCLUÍDA COM SUCESSO!         "
puts "=========================================="
exit
