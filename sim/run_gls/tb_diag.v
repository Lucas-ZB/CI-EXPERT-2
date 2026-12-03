`timescale 1ns / 1ps

module tb_soc_top_gls;
    reg        sys_clk;
    reg  [7:0] serial_sink_data;
    reg        serial_sink_valid;
    reg        serial_source_ready;
    wire       sim_trace;
    wire       serial_sink_ready;
    wire [7:0] serial_source_data;
    wire       serial_source_valid;

    reg        jtag_tck;
    reg        jtag_tms;
    reg        jtag_tdi;
    wire       jtag_tdo;
    reg        boot_load_mode;

    integer uart_fd;
    reg [8*41-1:0] uart_shift;
    reg [31:0] rom_image [0:8191];

    soc_top uut (
        .sys_clk             (sys_clk),
        .serial_sink_data    (serial_sink_data),
        .serial_sink_valid   (serial_sink_valid),
        .serial_source_ready (serial_source_ready),
        .serial_sink_ready   (serial_sink_ready),
        .serial_source_data  (serial_source_data),
        .serial_source_valid (serial_source_valid),
        .sim_trace           (sim_trace),
        .jtag_tck            (jtag_tck),
        .jtag_tms            (jtag_tms),
        .jtag_tdi            (jtag_tdi),
        .jtag_tdo            (jtag_tdo),
        .boot_load_mode      (boot_load_mode)
    );

    initial begin
        $sdf_annotate("../../outputs/netlist/soc_top_mapped.sdf", uut, , "sdf_annotate.log", "MAXIMUM");
    end

    // Clock principal de 100 MHz (período = 10 ns) com unidade explícita
    initial begin
        sys_clk = 1'b0;
        #20ns;
        forever #5ns sys_clk = ~sys_clk;
    end

    // Pulso de clock JTAG de 10 MHz (período = 100 ns) com unidade explícita
    task jtag_tick;
        input tms_val;
        input tdi_val;
        begin
            jtag_tms = tms_val;
            jtag_tdi = tdi_val;
            #50ns jtag_tck = 1'b1;
            #50ns jtag_tck = 1'b0;
        end
    endtask

    task jtag_reset;
        integer k;
        begin
            for (k = 0; k < 6; k = k + 1) jtag_tick(1'b1, 1'b0);
            jtag_tick(1'b0, 1'b0); // -> TAP_IDLE
        end
    endtask

    task jtag_write_word;
        input [12:0] addr;
        input [31:0] data;
        reg   [45:0] frame;
        integer b;
        begin
            frame = {1'b1, addr, data};
            jtag_tick(1'b1, 1'b0); // -> TAP_SEL_DR
            jtag_tick(1'b0, 1'b0); // -> TAP_CAP_DR
            jtag_tick(1'b0, 1'b0); // -> TAP_SHIFT_DR
            for (b = 0; b < 46; b = b + 1) begin
                jtag_tick((b == 45) ? 1'b1 : 1'b0, frame[b]);
            end
            jtag_tick(1'b1, 1'b0); // -> TAP_UPDATE_DR (dispara toggle)
            jtag_tick(1'b0, 1'b0); // -> TAP_IDLE
            #60ns;                 // Garante sincronização CDC (3 ciclos @ 100 MHz)
        end
    endtask

    always @(posedge sys_clk) begin
        if (serial_source_valid && serial_source_ready) begin
            $write("%c", serial_source_data);
            $fwrite(uart_fd, "%c", serial_source_data);
            $fflush(uart_fd);
            uart_shift = {uart_shift[8*40-1:0], serial_source_data};
            if (uart_shift == "=== PROCESSO FINALIZADO COMPLETAMENTE ===") begin
                $toggle_stop;
                $toggle_report("../../inputs/saif/soc_top.saif", 1.0e-9, "tb_soc_top_gls.uut");
                $display("\n[GLS TIMING PASS] Firmware 32x32 finalizado e SAIF gerado em %0t ps!", $time);
                #1000ns;
                $fclose(uart_fd);
                $finish;
            end
        end
    end

    // Monitor de progresso a cada 100 ms simulados reais
    initial begin
        repeat (12) begin
            #100ms;
            $display("\n[GLS INFO] Tempo simulado: %0t ns...", $time / 1000);
        end
    end

    integer idx, loaded_words;
    initial begin
        uart_fd = $fopen("gls_timing_uart.log", "w");
        uart_shift = {41{8'h00}};
        serial_sink_data = 8'd0;
        serial_sink_valid = 1'b0;
        serial_source_ready = 1'b1;

        jtag_tck = 1'b0;
        jtag_tms = 1'b1;
        jtag_tdi = 1'b0;
        boot_load_mode = 1'b1;

        for (idx = 0; idx < 8192; idx = idx + 1) rom_image[idx] = 32'h00000013;
        $readmemh("sim_rom.init", rom_image);

        if ($test$plusargs("DUMP_FSDB")) begin
            $fsdbDumpfile("wave_gls_timing.fsdb");
            $fsdbDumpvars(0, tb_soc_top_gls);
        end

        #200ns;
        $display("[JTAG BOOT] Iniciando carga do bootloader nas macros SRAM1RW512x32...");
        jtag_reset();

        loaded_words = 0;
        for (idx = 0; idx < 8192; idx = idx + 1) begin
            if (rom_image[idx] !== 32'h00000013 && rom_image[idx] !== 32'hxxxxxxxx) begin
                jtag_write_word(idx[12:0], rom_image[idx]);
                loaded_words = loaded_words + 1;
            end
        end

        repeat (20) @(posedge sys_clk);
        $display("[JTAG BOOT] Carga concluida (%0d palavras)! Liberando VexRiscv e iniciando coleta SAIF...", loaded_words);

        $set_toggle_region(tb_soc_top_gls.uut);
        $toggle_start;

        boot_load_mode = 1'b0;
        repeat (30) @(posedge sys_clk) begin
            $display("t=%0t addr=%h dout=%h trace=%b uart_v=%b", $time, uut.u_boot_rom.addr, uut.u_boot_rom.dout, sim_trace, serial_source_valid);
        end
        $finish;

        // Watchdog de segurança (1200 ms reais = 120M ciclos @ 100 MHz)
        #1200ms;
        $display("\n[GLS TIMING TIMEOUT] Limite de tempo atingido antes da conclusao.");
        $fclose(uart_fd);
        $finish;
    end
endmodule
