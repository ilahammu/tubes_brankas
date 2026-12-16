module top_module #(
    parameter integer CLK_HZ = 50000000
) (
    // Clock dan reset
    input  logic clk,
    input  logic rst_n,

    // Antarmuka input PIN
    input  logic [3:0] key_code,
    input  logic key_valid,

    // Tombol kontrol
    input  logic btn_clear,
    input  logic btn_lock,

    // Keluaran sistem
    output logic unlocked,
    output logic locked,
    output logic wrong_flag,
    output logic alarm,
    output logic [6:0] seg_out
);

    // =========================================
    // 1. CLOCK DIVIDER: 50 MHz menjadi 1 ms
    // =========================================

    localparam integer TICK_DIVISOR = CLK_HZ / 1000;

    localparam integer COUNTER_WIDTH =
        (TICK_DIVISOR <= 1) ? 1 : $clog2(TICK_DIVISOR);

    logic [COUNTER_WIDTH-1:0] tick_counter;
    logic tick_1ms;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tick_counter <= '0;
            tick_1ms <= 1'b0;
        end
        else begin
            if (tick_counter == TICK_DIVISOR - 1) begin
                tick_counter <= '0;
                tick_1ms <= 1'b1;
            end
            else begin
                tick_counter <= tick_counter + 1'b1;
                tick_1ms <= 1'b0;
            end
        end
    end

    // =========================================
    // 2. MAIN PIN LOCK CONTROLLER
    // =========================================

    pin_lock u_pin_lock (
        .clk        (clk),
        .rst_n      (rst_n),
        .tick_1ms   (tick_1ms),

        .key_code   (key_code),
        .key_valid  (key_valid),

        .btn_clear  (btn_clear),
        .btn_lock   (btn_lock),

        .unlocked   (unlocked),
        .locked     (locked),
        .wrong_flag (wrong_flag),
        .alarm      (alarm),
        .seg_out    (seg_out)
    );

endmodule