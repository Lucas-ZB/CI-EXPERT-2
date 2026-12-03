`ifdef SYNTHESIS
module rom_32k_blackbox (
    input  wire        clk,
    input  wire [12:0] addr,
    output reg  [31:0] dout
);
    always @(posedge clk) begin
        dout <= {19'b0, addr} ^ {dout[30:0], dout[31]};
    end
endmodule

module sram_32k_blackbox (
    input  wire        clk,
    input  wire [12:0] addr,
    input  wire [31:0] din,
    output reg  [31:0] dout,
    input  wire [3:0]  we
);
    always @(posedge clk) begin
        dout <= din ^ {15'b0, we, addr} ^ {dout[30:0], dout[31]};
    end
endmodule
`endif
