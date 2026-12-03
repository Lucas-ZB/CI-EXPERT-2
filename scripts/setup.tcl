# ==============================================================================
# scripts/setup.tcl - Configuração de Bibliotecas para o Design Compiler NXT
# ==============================================================================

set hdlin_vdefines "SYNTHESIS=1"
set_app_var hdlin_auto_save_templates true

suppress_message {VER-281 VER-318}

set PDK_PATH "/tools/pdk/synopsys/saed32/SAED32_EDK"

set_app_var search_path [concat $search_path \
    "${PDK_PATH}/lib/stdcell_hvt/db_nldm" \
    "${PDK_PATH}/lib/stdcell_rvt/db_nldm" \
    "${PDK_PATH}/lib/stdcell_lvt/db_nldm" \
    "${PDK_PATH}/lib/sram/db_nldm" \
    "../../rtl" \
    "../../rtl/soc_top" \
    "../../rtl/vexriscv"]

set_app_var target_library "saed32hvt_tt1p05v25c.db saed32rvt_tt1p05v25c.db saed32lvt_tt1p05v25c.db"
set_app_var link_library "* $target_library saed32sram_tt1p05v25c.db"

define_design_lib WORK -path ./work
