module rom_32k_blackbox (
    input  wire        clk,
    input  wire [12:0] addr,
    output reg  [31:0] dout,
    input  wire        jtag_tck,
    input  wire        jtag_tms,
    input  wire        jtag_tdi,
    output wire        jtag_tdo,
    input  wire        boot_load_mode
);
    localparam [3:0] TAP_RESET     = 4'd0,
                     TAP_IDLE      = 4'd1,
                     TAP_SEL_DR    = 4'd2,
                     TAP_CAP_DR    = 4'd3,
                     TAP_SHIFT_DR  = 4'd4,
                     TAP_EXIT1_DR  = 4'd5,
                     TAP_PAUSE_DR  = 4'd6,
                     TAP_EXIT2_DR  = 4'd7,
                     TAP_UPDATE_DR = 4'd8;

    reg [3:0]  tap_state      = TAP_RESET;
    reg [45:0] dr_shift       = 46'd0;
    reg [45:0] dr_latched     = 46'd0;
    reg        jtag_wr_toggle = 1'b0;

    assign jtag_tdo = dr_shift[0];

    always @(posedge jtag_tck) begin
        case (tap_state)
            TAP_RESET:     tap_state <= jtag_tms ? TAP_RESET     : TAP_IDLE;
            TAP_IDLE:      tap_state <= jtag_tms ? TAP_SEL_DR    : TAP_IDLE;
            TAP_SEL_DR:    tap_state <= jtag_tms ? TAP_RESET     : TAP_CAP_DR;
            TAP_CAP_DR:    tap_state <= jtag_tms ? TAP_EXIT1_DR  : TAP_SHIFT_DR;
            TAP_SHIFT_DR:  tap_state <= jtag_tms ? TAP_EXIT1_DR  : TAP_SHIFT_DR;
            TAP_EXIT1_DR:  tap_state <= jtag_tms ? TAP_UPDATE_DR : TAP_PAUSE_DR;
            TAP_PAUSE_DR:  tap_state <= jtag_tms ? TAP_EXIT2_DR  : TAP_PAUSE_DR;
            TAP_EXIT2_DR:  tap_state <= jtag_tms ? TAP_UPDATE_DR : TAP_SHIFT_DR;
            TAP_UPDATE_DR: tap_state <= jtag_tms ? TAP_SEL_DR    : TAP_IDLE;
            default:       tap_state <= TAP_RESET;
        endcase

        if (tap_state == TAP_RESET) begin
            dr_shift       <= 46'd0;
            dr_latched     <= 46'd0;
            jtag_wr_toggle <= 1'b0;
        end else if (tap_state == TAP_SHIFT_DR) begin
            dr_shift <= {jtag_tdi, dr_shift[45:1]};
        end else if (tap_state == TAP_UPDATE_DR) begin
            dr_latched <= dr_shift;
            if (dr_shift[45]) begin
                jtag_wr_toggle <= ~jtag_wr_toggle;
            end
        end
    end

    reg [2:0] wr_sync = 3'b000;
    always @(posedge clk) begin
        wr_sync <= {wr_sync[1:0], jtag_wr_toggle};
    end
    wire jtag_wr_pulse = (wr_sync[2] ^ wr_sync[1]) && boot_load_mode;

    wire [12:0] mux_addr = boot_load_mode ? dr_latched[44:32] : addr;
    wire [31:0] mux_din  = dr_latched[31:0];
    wire        mux_web  = boot_load_mode ? ~jtag_wr_pulse    : 1'b1;

    wire [3:0]  bank_sel = mux_addr[12:9];
    wire [8:0]  word_adr = mux_addr[8:0];
    wire [31:0] bank_dout [0:15];
    reg  [3:0]  bank_sel_q;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : gen_boot_sram_banks
            wire bank_csb = (bank_sel == i[3:0]) ? 1'b0 : 1'b1;
            SRAM1RW512x32 u_boot_sram_bank (
                .A   (word_adr),
                .CE  (clk),
                .WEB (mux_web),
                .OEB (1'b0),
                .CSB (bank_csb),
                .I   (mux_din),
                .O   (bank_dout[i])
            );
        end
    endgenerate

    always @(posedge clk) begin
        bank_sel_q <= bank_sel;
    end

    always @(*) begin
        dout = bank_dout[bank_sel_q];
    end
endmodule
