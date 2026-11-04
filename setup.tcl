# ==============================================================================
# setup.tcl - Configuração de Bibliotecas SAED 32nm
# ==============================================================================

# Definição de macros de compilação Verilog (substitui o -define do elaborate)
set_app_var hdlin_vdefines "SYNTHESIS=1"
set_app_var hdlin_auto_save_templates true

# Supressão de avisos não críticos durante análise
suppress_message {VER-281 VER-318}

# Ajuste do Search Path para localizar os arquivos RTL e do PDK
# Obs: Verifique o caminho exato do PDK SAED32 no CADMicro (ex: /tools/synopsys/pdk/...)
set PDK_PATH "/tools/synopsys/pdk/SAED32nm_EDK"

set_app_var search_path [concat $search_path \
    "${PDK_PATH}/lib/stdcell_hvt/db_nldm" \
    "${PDK_PATH}/lib/stdcell_rvt/db_nldm" \
    "../../rtl" \
    "../../rtl/soc_top" \
    "../../rtl/vexriscv" \
    "../inputs/rtl"]

set_app_var target_library "saed32hvt_tt1p05v25c.db saed32rvt_tt1p05v25c.db"
set_app_var link_library "* $target_library"
