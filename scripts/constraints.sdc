# ==============================================================================
# constraints.sdc - Synopsys Design Constraints
# ==============================================================================

# Definir Clock Principal (50 MHz = 20 ns)
create_clock -name sys_clk -period 20.0 [get_ports sys_clk]

# Incerteza e Latência do Clock (Jitter e Skew)
set_clock_uncertainty 0.3 [get_clocks sys_clk]
set_clock_transition 0.15 [get_clocks sys_clk]

# Restrições de Reset
set_false_path -from [get_ports sys_rst]

# Delays de Entrada e Saída (IO Delays) - 20% do período do clock
set_input_delay -max 4.0 -clock sys_clk [remove_from_collection [all_inputs] [get_ports sys_clk]]
set_output_delay -max 4.0 -clock sys_clk [all_outputs]

# Cargas Elétricas de Drive e Fanout
set_load 0.05 [all_outputs]
set_driving_cell -lib_cell TNACB1X2 -library saed32hvt_tt1p05v25c [all_inputs]

# Define a porta/net de clock como rede ideal (impede inserção de buffers prematuros)
set_ideal_network [get_ports sys_clk]
set_dont_touch_network [get_clocks sys_clk]
