// Modul Debouncer & Rising-Edge Detector (Portable, Bebas Vendor)
module debouncer #(
    parameter [4:0] DEBOUNCE_TICKS = 5'd4
) (
    input  logic clk,
    input  logic rst_n,
    input  logic tick_1ms,
    input  logic btn_in,
    output logic btn_pulse
);
    // 2-stage synchronizer untuk mencegah metastabilitas
    logic       sync_0;
    logic       sync_1;
    logic [4:0] cnt;
    logic       stable_state;
    logic       stable_prev;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_0       <= 1'b0;
            sync_1       <= 1'b0;
            cnt          <= 5'd0;
            stable_state <= 1'b0;
            stable_prev  <= 1'b0;
        end else begin
            sync_0      <= btn_in;
            sync_1      <= sync_0;
            stable_prev <= stable_state;

            if (sync_1 == stable_state) begin
                cnt <= 5'd0;
            end else if (tick_1ms) begin
                if (cnt == DEBOUNCE_TICKS) begin
                    stable_state <= sync_1;
                    cnt          <= 5'd0;
                end else begin
                    cnt <= cnt + 5'd1;
                end
            end
        end
    end

    // Menghasilkan pulsa 1 siklus clock saat tombol valid ditekan
    always_comb begin
        btn_pulse = stable_state & (~stable_prev);
    end
endmodule
