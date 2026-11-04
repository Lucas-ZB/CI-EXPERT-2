// synopsys translate_off
initial begin
    $readmemh("firmware.init", ram_array);
end
// synopsys translate_on

// Definição de Stub/Black-box para o módulo de Memória RAM na Síntese
`ifdef SYNTHESIS
module sram_32k_blackbox (
    input wire clk,
    input wire [12:0] addr,
    input wire [31:0] din,
    output reg [31:0] dout,
    input wire we
);
    // Módulo sem corpo interno para o DC tratar como Macro/Black-Box
endmodule
`endif
