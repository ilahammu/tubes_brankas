// Portable Digital Core: Sistem Kunci PIN Berbasis Keypad pada Brankas
module pin_lock #(
    parameter [15:0] STORED_PIN     = 16'h1234, // PIN default: 1-2-3-4
    parameter [4:0]  DEBOUNCE_TICKS = 5'd4,     // Override di FPGA wrapper (mis. 20)
    parameter [13:0] WRONG_TICKS    = 14'd10,   // Durasi indikator salah (mis. 1000 ms)
    parameter [13:0] LOCKOUT_TICKS  = 14'd20    // Durasi lockout (mis. 5000 ms)
) (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       tick_1ms,
    input  logic [3:0] key_code,
    input  logic       key_valid,
    input  logic       btn_clear,
    input  logic       btn_lock,
    output logic       unlocked,
    output logic       locked,
    output logic       wrong_flag,
    output logic       alarm,
    output logic [6:0] seg_out
);
    // -------------------------------------------------------------------------
    // 1. Definisi State FSM (Control Path - 6 State berbasis enum)
    // -------------------------------------------------------------------------
    typedef enum logic [2:0] {
        ST_IDLE     = 3'd0,
        ST_ENTRY    = 3'd1,
        ST_CHECK    = 3'd2,
        ST_UNLOCKED = 3'd3,
        ST_WRONG    = 3'd4,
        ST_LOCKOUT  = 3'd5
    } state_t;

    state_t state, next_state;

    // -------------------------------------------------------------------------
    // 2. Sinyal Internal & Register Datapath
    // -------------------------------------------------------------------------
    logic        key_pulse;
    logic        clear_pulse;
    logic        lock_pulse;
    logic        digit_is_valid;
    logic        pin_match;

    logic [15:0] entered_pin;  // Shift register 4 digit x 4-bit BCD
    logic [2:0]  digit_cnt;    // Penghitung digit masuk (0..4)
    logic [1:0]  attempt_cnt;  // Penghitung salah berturut-turut (0..3)
    logic [13:0] timer_cnt;    // Timer untuk durasi ST_WRONG dan ST_LOCKOUT
    logic [3:0]  disp_code;    // Kode karakter ke dekoder 7-segment

    // -------------------------------------------------------------------------
    // 3. Instansiasi Sub-Modul Input Debouncer & 7-Segment Decoder
    // -------------------------------------------------------------------------
    debouncer #(.DEBOUNCE_TICKS(DEBOUNCE_TICKS)) u_deb_key (
        .clk       (clk),
        .rst_n     (rst_n),
        .tick_1ms  (tick_1ms),
        .btn_in    (key_valid),
        .btn_pulse (key_pulse)
    );

    debouncer #(.DEBOUNCE_TICKS(DEBOUNCE_TICKS)) u_deb_clear (
        .clk       (clk),
        .rst_n     (rst_n),
        .tick_1ms  (tick_1ms),
        .btn_in    (btn_clear),
        .btn_pulse (clear_pulse)
    );

    debouncer #(.DEBOUNCE_TICKS(DEBOUNCE_TICKS)) u_deb_lock (
        .clk       (clk),
        .rst_n     (rst_n),
        .tick_1ms  (tick_1ms),
        .btn_in    (btn_lock),
        .btn_pulse (lock_pulse)
    );

    seven_segment u_seven_seg (
        .disp_code (disp_code),
        .seg_out   (seg_out)
    );

    // -------------------------------------------------------------------------
    // 4. Logika Kombinasional Datapath (Validasi BCD & Komparator PIN)
    // -------------------------------------------------------------------------
    always_comb begin
        digit_is_valid = (key_code <= 4'd9);
        pin_match      = (entered_pin == STORED_PIN);
    end

    // -------------------------------------------------------------------------
    // 5. Logika Sekuensial (Register State & Datapath)
    // -------------------------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= ST_IDLE;
            entered_pin <= 16'd0;
            digit_cnt   <= 3'd0;
            attempt_cnt <= 2'd0;
            timer_cnt   <= 14'd0;
        end else begin
            state <= next_state;

            case (state)
                ST_IDLE: begin
                    timer_cnt <= 14'd0;
                    if (clear_pulse) begin
                        entered_pin <= 16'd0;
                        digit_cnt   <= 3'd0;
                    end else if (key_pulse && digit_is_valid) begin
                        entered_pin <= {12'd0, key_code};
                        digit_cnt   <= 3'd1;
                    end
                end

                ST_ENTRY: begin
                    if (clear_pulse) begin
                        entered_pin <= 16'd0;
                        digit_cnt   <= 3'd0;
                    end else if (key_pulse && digit_is_valid) begin
                        entered_pin <= {entered_pin[11:0], key_code};
                        digit_cnt   <= digit_cnt + 3'd1;
                    end
                end

                ST_CHECK: begin
                    entered_pin <= 16'd0;
                    digit_cnt   <= 3'd0;
                    timer_cnt   <= 14'd0;
                    if (pin_match) begin
                        attempt_cnt <= 2'd0;
                    end else if (attempt_cnt < 2'd3) begin
                        attempt_cnt <= attempt_cnt + 2'd1;
                    end
                end

                ST_UNLOCKED: begin
                    entered_pin <= 16'd0;
                    digit_cnt   <= 3'd0;
                    attempt_cnt <= 2'd0;
                    timer_cnt   <= 14'd0;
                end

                ST_WRONG: begin
                    if (tick_1ms) begin
                        if (timer_cnt == WRONG_TICKS) begin
                            timer_cnt <= 14'd0;
                        end else begin
                            timer_cnt <= timer_cnt + 14'd1;
                        end
                    end
                end

                ST_LOCKOUT: begin
                    if (tick_1ms) begin
                        if (timer_cnt == LOCKOUT_TICKS) begin
                            timer_cnt   <= 14'd0;
                            attempt_cnt <= 2'd0;
                        end else begin
                            timer_cnt <= timer_cnt + 14'd1;
                        end
                    end
                end

                default: begin
                    entered_pin <= 16'd0;
                    digit_cnt   <= 3'd0;
                    attempt_cnt <= 2'd0;
                    timer_cnt   <= 14'd0;
                end
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // 6. Logika Kombinasional Transisi Next-State FSM
    // -------------------------------------------------------------------------
    always_comb begin
        next_state = state; // Default untuk mencegah unintended latch

        case (state)
           ST_IDLE: begin
                if (clear_pulse)
                    next_state = ST_IDLE;
                else if (key_pulse && digit_is_valid)
                    next_state = ST_ENTRY;
                end
            end

            ST_ENTRY: begin
                if (clear_pulse) begin
                    next_state = ST_IDLE;
                end else if (key_pulse && digit_is_valid && (digit_cnt == 3'd3)) begin
                    next_state = ST_CHECK;
                end
            end

            ST_CHECK: begin
                if (pin_match) begin
                    next_state = ST_UNLOCKED;
                end else begin
                    next_state = ST_WRONG;
                end
            end

            ST_UNLOCKED: begin
                if (lock_pulse) begin
                    next_state = ST_IDLE;
                end
            end

            ST_WRONG: begin
                if (tick_1ms && (timer_cnt == WRONG_TICKS)) begin
                    if (attempt_cnt == 2'd3) begin
                        next_state = ST_LOCKOUT;
                    end else begin
                        next_state = ST_IDLE;
                    end
                end
            end

            ST_LOCKOUT: begin
                if (tick_1ms && (timer_cnt == LOCKOUT_TICKS)) begin
                    next_state = ST_IDLE;
                end
            end

            default: begin
                next_state = ST_IDLE;
            end
        endcase
    end

    // -------------------------------------------------------------------------
    // 7. Logika Kombinasional Keluaran (Moore Output)
    // -------------------------------------------------------------------------
    always_comb begin
        unlocked   = 1'b0;
        locked     = 1'b1;
        wrong_flag = 1'b0;
        alarm      = 1'b0;
        disp_code  = 4'hF; // Default tampilkan 'L' (Locked)

        case (state)
            ST_IDLE: begin
                locked    = 1'b1;
                disp_code = 4'hF; // 'L'
            end

            ST_ENTRY: begin
                locked    = 1'b1;
                disp_code = {1'b0, digit_cnt}; // Tampilkan jumlah digit 1..3
            end

            ST_CHECK: begin
                locked    = 1'b1;
                disp_code = 4'h4; // 4 digit lengkap sedang dicek
            end

            ST_UNLOCKED: begin
                unlocked  = 1'b1;
                locked    = 1'b0;
                disp_code = 4'hD; // 'U'
            end

            ST_WRONG: begin
                locked     = 1'b1;
                wrong_flag = 1'b1;
                disp_code  = 4'hE; // 'E'
            end

            ST_LOCKOUT: begin
                locked    = 1'b1;
                alarm     = 1'b1;
                disp_code = 4'hA; // 'A'
            end

            default: begin
                locked    = 1'b1;
                disp_code = 4'hF;
            end
        endcase
    end
endmodule
