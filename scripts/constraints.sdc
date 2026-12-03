# ==============================================================================
# scripts/constraints.sdc - Synopsys Design Constraints (SAED 32nm @ 100 MHz)
# ==============================================================================

# 1. Clock Principal (100 MHz = 10.0 ns) e Clock JTAG TAP (10 MHz = 100.0 ns)
create_clock -name sys_clk -period 10.0 [get_ports sys_clk]

set_clock_uncertainty -setup 0.30 [get_clocks sys_clk]
set_clock_uncertainty -hold  0.05 [get_clocks sys_clk]
set_clock_transition  0.15 [get_clocks sys_clk]

if {[sizeof_collection [get_ports -quiet jtag_tck]] > 0} {
    create_clock -name jtag_tck -period 100.0 [get_ports jtag_tck]
    set_clock_uncertainty -setup 0.50 [get_clocks jtag_tck]
    set_clock_uncertainty -hold  0.10 [get_clocks jtag_tck]
    set_clock_groups -asynchronous -group [get_clocks sys_clk] -group [get_clocks jtag_tck]
}

# 2. Reset interno gerado pelo CRG (evita high-fanout TIM-134)
if {[sizeof_collection [get_nets -quiet sys_rst]] > 0} {
    set_ideal_network [get_nets sys_rst]
}

# 3. Separação das portas de dados por domínio de clock
set jtag_in_ports  [get_ports -quiet {jtag_tms jtag_tdi boot_load_mode}]
set jtag_out_ports [get_ports -quiet {jtag_tdo}]

set sys_data_inputs  [remove_from_collection [all_inputs] [get_ports -quiet {sys_clk jtag_tck jtag_tms jtag_tdi boot_load_mode}]]
set sys_data_outputs [remove_from_collection [all_outputs] $jtag_out_ports]

# 4. Delays de Entrada e Saída (20% máx / 5% mín do período)
set_input_delay  -max 2.0 -clock sys_clk $sys_data_inputs
set_input_delay  -min 0.5 -clock sys_clk $sys_data_inputs
set_output_delay -max 2.0 -clock sys_clk $sys_data_outputs
set_output_delay -min 0.5 -clock sys_clk $sys_data_outputs

if {[sizeof_collection [get_clocks -quiet jtag_tck]] > 0} {
    set_input_delay  -max 20.0 -clock jtag_tck $jtag_in_ports
    set_input_delay  -min 2.0  -clock jtag_tck $jtag_in_ports
    set_output_delay -max 20.0 -clock jtag_tck $jtag_out_ports
    set_output_delay -min 2.0  -clock jtag_tck $jtag_out_ports
}

# 5. Drive de entrada e carga capacitiva de saída (unidade SAED32: fF)
set all_data_inputs [remove_from_collection [all_inputs] [get_ports -quiet {sys_clk jtag_tck}]]
set_driving_cell -lib_cell NBUFFX2_HVT -library saed32hvt_tt1p05v25c $all_data_inputs
set_load 10.0 [all_outputs]

# 6. Quebra redes de alto fanout (como os 24 loads de U1959/Y)
set_max_fanout 16 [current_design]
set_max_transition 0.40 [current_design]

# 7. Redes de clock ideais (Pré-CTS)
set_ideal_network [get_ports -quiet {sys_clk jtag_tck}]
set_dont_touch_network [get_clocks -quiet {sys_clk jtag_tck}]