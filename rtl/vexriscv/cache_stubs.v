// rtl/vexriscv/cache_stubs.v
`ifdef SYNTHESIS
module InstructionCache (
    input wire clk,
    input wire reset
);
endmodule

module DataCache (
    input wire clk,
    input wire reset
);
endmodule
`endif
