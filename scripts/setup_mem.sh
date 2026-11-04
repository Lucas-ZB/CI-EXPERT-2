#!/bin/bash

# ====================================================================
# EDA Flow Manager: Inicialização de Memória LiteX -> VCS
# ====================================================================

echo "========================================"
echo "[EDA Flow] Preparando arquivos de Memória"
echo "========================================"

# 1. Definição de Caminhos


LITEX_BUILD_DIR="../litex_workspace/build/sim/gateware"


WORK_DIR="../work"

# 2. Garantir que o diretório de trabalho do VCS existe
mkdir -p $WORK_DIR

# 3. Validação do ambiente de origem
if [ ! -d "$LITEX_BUILD_DIR" ]; then
    echo "ERRO: Diretório de build do LiteX não encontrado em:"
    echo "      $LITEX_BUILD_DIR"
    echo "      Verifique se o software foi compilado antes de simular."
    exit 1
fi

echo "Copiando binários de inicialização para o diretório de simulação..."

# 4. Cópia e Renomeação Inteligente
# O comando $readmemh do Verilog exige nomes específicos (vistos no sim.v).
# Usamos cp contornando erros caso o LiteX tenha gerado nomes ligeiramente diferentes.

# Tenta copiar o init da ROM
if ls $LITEX_BUILD_DIR/*rom*.init 1> /dev/null 2>&1; then
    cp $LITEX_BUILD_DIR/*rom*.init $WORK_DIR/sim_rom.init
    echo "  [OK] sim_rom.init carregado."
else
    echo "  [AVISO] Arquivo ROM init não encontrado no LiteX."
fi

# Tenta copiar o init da SRAM
if ls $LITEX_BUILD_DIR/*sram*.init 1> /dev/null 2>&1; then
    cp $LITEX_BUILD_DIR/*sram*.init $WORK_DIR/sim_sram.init
    echo "  [OK] sim_sram.init carregado."
else
    echo "  [AVISO] Arquivo SRAM init não encontrado no LiteX."
fi

# Tenta copiar o init da MEM
if ls $LITEX_BUILD_DIR/*mem*.init 1> /dev/null 2>&1; then
    cp $LITEX_BUILD_DIR/*mem*.init $WORK_DIR/sim_mem.init
    echo "  [OK] sim_mem.init carregado."
else
    echo "  [AVISO] Arquivo MEM init não encontrado no LiteX."
fi

echo "========================================"
echo "[EDA Flow] Setup de memória concluído."
echo "========================================"
