# Arquitetura de Boot JTAG e Simulação Pós-Síntese (GLS)

## 1. O que foi adicionado/alterado
- **`rtl/boot_sram_jtag_wrapper.v` (`rom_32k_blackbox`)**: Substitui a ROM comportamental (`reg [31:0] rom [0:8191]`) na síntese por um banco de **16 macros `SRAM1RW512x32` (SAED 32nm)** acoplado a uma interface **JTAG TAP (IEEE 1149.1)**.
- **`rtl/sram_32k_banked.v`**: Banco de 16 macros `SRAM1RW512x32` para a memória principal (RAM) do SoC.
- **`rtl/soc_top.v` / `rtl/soc_top/soc_top.v`**: Exposição dos pinos externos de carga (`jtag_tck`, `jtag_tms`, `jtag_tdi`, `jtag_tdo` e `boot_load_mode`) e conexão ao barramento Wishbone.
- **`scripts/` (`run_dc.tcl`, `constraints.sdc`, `setup.tcl`)**: Configuração do Design Compiler com bibliotecas `.db` das macros SRAM SAED 32nm e geração de `.sdf` / `.sdc`.
- **`sim/run_gls/` e `bench/tb_soc_top.v`**: Ambiente de simulação pós-síntese (GLS) com driver JTAG que lê `sim_rom.init` (416 palavras), injeta serialmente via `TDI`/`TCK`, anota delays temporais (`soc_top_mapped.sdf`) e habilita a extração de atividade (`SAIF`).

## 2. Como a CPU é travada durante a carga?
A sincronização entre a gravação das SRAMs e o início da execução do VexRiscv ocorre em dois níveis:
1. **Isolamento de barramento (`boot_load_mode = 1`)**: Enquanto o JTAG carrega o firmware, o sinal `boot_load_mode` assume o controle dos pinos das 16 `SRAM1RW512x32` (multiplexando endereço `A`, dado `I`, `CSB` e habilitando escrita `WEB = 0`), isolando a memória do barramento Wishbone da CPU.
2. **Controle de Reset / Liberação**: O testbench mantém o sistema em reset (`boot_load_mode = 1`) durante toda a transmissão JTAG. Somente após a última palavra ser gravada é que `boot_load_mode` volta para `0` (travando `WEB = 1` em modo somente leitura) e o reset da CPU é liberado para o VexRiscv buscar a primeira instrução em `0x00000000`.

## 3. Status atual
- [x] Carga JTAG das 416 palavras validada no VCS com macros `SRAM1RW512x32`.
- [x] Anotação SDF sem erros na netlist mapeada.
- [ ] Ajuste final de restrições no Design Compiler para preservar a conexão de `dout` da `u_boot_rom` ao barramento Wishbone antes do *merge* na `main`.
