`timescale 1ns / 1ps

module tb_sim;

    // ---------------------------------------------------------
    // 1. Declaração de Sinais
    // ---------------------------------------------------------
    reg sys_clk;

    // Sinais da UART / Serial Sink/Source
    reg  [7:0] serial_sink_data;
    reg        serial_sink_valid;
    wire       serial_sink_ready;
    
    wire [7:0] serial_source_data;
    wire       serial_source_valid;
    reg        serial_source_ready;
    
    wire       sim_trace;

    // ---------------------------------------------------------
    // 2. Instanciação do DUT (Device Under Test)
    // ---------------------------------------------------------
    soc_top dut (
        .sys_clk             (sys_clk),
        .serial_sink_data    (serial_sink_data),
        .serial_sink_valid   (serial_sink_valid),
        .serial_sink_ready   (serial_sink_ready),
        .serial_source_data  (serial_source_data),
        .serial_source_valid (serial_source_valid),
        .serial_source_ready (serial_source_ready),
        .sim_trace           (sim_trace)
    );

    // ---------------------------------------------------------
    // 3. Geração de Clock (Exemplo para 50MHz -> 20ns)
    // ---------------------------------------------------------
    initial begin
        sys_clk = 0;
        forever #10 sys_clk = ~sys_clk; 
    end

    // ---------------------------------------------------------
    // 4. Leitura da UART (Contribuição do Bernardo)
    // ---------------------------------------------------------
    // Monitora a saída serial do SoC e imprime no terminal do VCS
    always @(posedge sys_clk) begin
        if (serial_source_valid) begin
            $write("%c", serial_source_data); 
        end
    end

    // ---------------------------------------------------------
    // 5. Bloco Inicial e Dump de Formas de Onda (VCS/Verdi)
    // ---------------------------------------------------------
    initial begin
        $display("==================================================");
        $display(" Iniciando Simulação no Synopsys VCS");
        $display("==================================================");

        // Habilita a geração de arquivo FSDB para visualização no Verdi
        $fsdbDumpfile("tb_sim.fsdb");
        $fsdbDumpvars(0, tb_sim); 
        
        // Inicialização de portas seriais
        serial_sink_data    = 8'd0;
        serial_sink_valid   = 1'b0;
        serial_source_ready = 1'b1; // Mantém a UART livre para transmitir

        // Aguarda a inicialização interna do reset (por_clk)
        #100;
        $display("[%0t] Aguardando execução do firmware (VexRiscv)...", $time);
        $display("Saída do terminal do SoC abaixo:\n");

        // Timeout para processamento de imagem 32x32
        #200000000; 
        $display("\n[%0t] FIM DA SIMULAÇÃO POR TIMEOUT.", $time);
        $finish;
    end

endmodule
