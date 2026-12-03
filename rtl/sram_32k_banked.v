module sram_32k_blackbox (
    input  wire        clk,
    input  wire [12:0] addr,
    input  wire [31:0] din,
    output reg  [31:0] dout,
    input  wire [3:0]  we
);
    localparam ST_IDLE      = 1'b0,
               ST_RMW_WRITE = 1'b1;

    reg         state;
    reg  [12:0] rmw_addr_q;
    reg  [31:0] rmw_din_q;
    reg  [3:0]  rmw_we_q;
    reg  [3:0]  bank_sel_q;

    wire is_any_we  = |we;
    wire is_full_we = (we == 4'b1111);
    wire is_part_we = is_any_we && !is_full_we;

    wire [12:0] eff_addr = (state == ST_RMW_WRITE) ? rmw_addr_q : addr;
    wire [3:0]  eff_bank = eff_addr[12:9];
    wire [8:0]  eff_word = eff_addr[8:0];

    wire        eff_web;
    wire [31:0] eff_din;
    wire [31:0] bank_dout [0:15];

    wire [31:0] read_word = bank_dout[bank_sel_q];
    wire [31:0] merged_din = {
        rmw_we_q[3] ? rmw_din_q[31:24] : read_word[31:24],
        rmw_we_q[2] ? rmw_din_q[23:16] : read_word[23:16],
        rmw_we_q[1] ? rmw_din_q[15:8]  : read_word[15:8],
        rmw_we_q[0] ? rmw_din_q[7:0]   : read_word[7:0]
    };

    assign eff_web = (state == ST_RMW_WRITE) ? 1'b0 :
                     (is_full_we             ? 1'b0 : 1'b1);
    assign eff_din = (state == ST_RMW_WRITE) ? merged_din : din;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : gen_sram_banks
            wire bank_csb = (eff_bank == i[3:0]) ? 1'b0 : 1'b1;
            SRAM1RW512x32 u_sram_bank (
                .A   (eff_word),
                .CE  (clk),
                .WEB (eff_web),
                .OEB (1'b0),
                .CSB (bank_csb),
                .I   (eff_din),
                .O   (bank_dout[i])
            );
        end
    endgenerate

    always @(posedge clk) begin
        bank_sel_q <= eff_bank;
        case (state)
            ST_IDLE: begin
                if (is_part_we) begin
                    rmw_addr_q <= addr;
                    rmw_din_q  <= din;
                    rmw_we_q   <= we;
                    state      <= ST_RMW_WRITE;
                end
            end
            ST_RMW_WRITE: begin
                state <= ST_IDLE;
            end
        endcase
    end

    always @(*) begin
        dout = bank_dout[bank_sel_q];
    end
endmodule
