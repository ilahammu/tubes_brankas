
`timescale 1ns/1ps

module tb_pin_lock;
integer timer_before;

    // Deklarasi input
    logic clk;
    logic rst_n;
    logic tick_1ms;

    logic [3:0] key_code;
    logic key_valid;
    logic btn_clear;
    logic btn_lock;

    // Deklarasi output
    logic unlocked;
    logic locked;
    logic wrong_flag;
    logic alarm;
    logic [6:0] seg_out;

    // Memanggil modul utama brankas pintar
    pin_lock uut (
        .clk(clk),
        .rst_n(rst_n),
        .tick_1ms(tick_1ms),
        .key_code(key_code),
        .key_valid(key_valid),
        .btn_clear(btn_clear),
        .btn_lock(btn_lock),
        .unlocked(unlocked),
        .locked(locked),
        .wrong_flag(wrong_flag),
        .alarm(alarm),
        .seg_out(seg_out)
    );

    // Membuat clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Membuat tick simulasi
    initial begin
        tick_1ms = 0;

        forever begin
            repeat (10) @(negedge clk);
            tick_1ms = 1;
            @(negedge clk);
            tick_1ms = 0;
        end
    end

    // Menunggu sejumlah tick
    task automatic wait_ticks(input integer n);
        repeat (n) @(posedge tick_1ms);
    endtask

    // Simulasi menekan tombol angka
    task automatic press_key(input logic [3:0] digit);
        begin
            key_code = digit;
            key_valid = 1;

            wait_ticks(6);

            key_valid = 0;

            wait_ticks(6);
        end
    endtask

    // Simulasi memasukkan empat digit PIN
    task automatic enter_pin(
        input logic [3:0] d1,
        input logic [3:0] d2,
        input logic [3:0] d3,
        input logic [3:0] d4
    );
        begin
            press_key(d1);
            press_key(d2);
            press_key(d3);
            press_key(d4);
        end
    endtask

    // Simulasi menekan tombol lock
    task automatic press_lock;
        begin
            btn_lock = 1;

            wait_ticks(8);

            btn_lock = 0;

            wait_ticks(8);
        end
    endtask
    
    // Simulasi menekan tombol CLEAR
    task automatic press_clear;
        begin
            btn_clear = 1;

            wait_ticks(8);

            btn_clear = 0;

            wait_ticks(8);
        end
    endtask

    // Pengujian utama
    initial begin

        $dumpfile("dump.vcd");
        $dumpvars(0, tb_pin_lock);

        // Inisialisasi input
        rst_n = 0;
        key_code = 0;
        key_valid = 0;
        btn_clear = 0;
        btn_lock = 0;

        // TEST 0: Reset sistem
        $display("--------------------------------");
        $display("TEST 0: RESET SISTEM");

        repeat (5) @(negedge clk);
        rst_n = 1;

        wait_ticks(2);

        // TEST 1: PIN benar
        $display("--------------------------------");
        $display("TEST 1: MEMASUKKAN PIN BENAR");

        enter_pin(4'd1, 4'd2, 4'd3, 4'd4);

        repeat (5) @(negedge clk);

        if (unlocked === 1'b1 && locked === 1'b0)
            $display("PASS: Brankas berhasil terbuka");
        else
            $display("FAIL: Brankas gagal terbuka");

        // TEST 2: Mengunci kembali brankas
        $display("--------------------------------");
        $display("TEST 2: MENEKAN TOMBOL LOCK");

        press_lock();

        repeat (5) @(negedge clk);

        if (locked === 1'b1 && unlocked === 1'b0)
            $display("PASS: Brankas berhasil dikunci");
        else
            $display("FAIL: Brankas gagal dikunci");

        // TEST 3: PIN salah pertama
        $display("--------------------------------");
        $display("TEST 3: PIN SALAH PERTAMA");

        enter_pin(4'd0, 4'd0, 4'd0, 4'd0);

        if (wrong_flag === 1'b1 && locked === 1'b1)
            $display("PASS: PIN salah pertama terdeteksi");
        else
            $display("FAIL: PIN salah pertama tidak terdeteksi");

        wait_ticks(12);

        // TEST 4: PIN salah kedua
        $display("--------------------------------");
        $display("TEST 4: PIN SALAH KEDUA");

        enter_pin(4'd0, 4'd0, 4'd0, 4'd0);

        if (wrong_flag === 1'b1 && locked === 1'b1)
            $display("PASS: PIN salah kedua terdeteksi");
        else
            $display("FAIL: PIN salah kedua tidak terdeteksi");

        wait_ticks(12);

        // TEST 5: PIN salah ketiga
        $display("--------------------------------");
        $display("TEST 5: PIN SALAH KETIGA");

        enter_pin(4'd0, 4'd0, 4'd0, 4'd0);

        if (wrong_flag === 1'b1 && locked === 1'b1)
            $display("PASS: PIN salah ketiga terdeteksi");
        else
            $display("FAIL: PIN salah ketiga tidak terdeteksi");

        // Menunggu sistem masuk kondisi LOCKOUT
        wait_ticks(12);

        // Memeriksa kondisi LOCKOUT
        if (alarm === 1'b1 &&
            locked === 1'b1 &&
            unlocked === 1'b0)
            $display("PASS: Brankas masuk kondisi LOCKOUT");
        else
            $display("FAIL: Brankas gagal masuk LOCKOUT");

        // TEST 6: Menunggu LOCKOUT selesai
        $display("--------------------------------");
        $display("TEST 6: MENUNGGU LOCKOUT SELESAI");

        wait_ticks(22);

        if (alarm === 1'b0 &&
            locked === 1'b1 &&
            unlocked === 1'b0)
            $display("PASS: LOCKOUT selesai");
        else
            $display("FAIL: LOCKOUT belum selesai");
        
        // TEST 7: PENGUJIAN TOMBOL CLEAR
        $display("--------------------------------");
        $display("TEST 7: PENGUJIAN TOMBOL CLEAR");

        // Masukkan dua digit PIN
        press_key(4'd1);
        press_key(4'd2);

        // Tekan tombol clear
        press_clear;

        repeat (5) @(negedge clk);

        if (uut.digit_cnt == 3'd0 &&
            uut.entered_pin == 16'd0 &&
            locked === 1'b1)
            $display("PASS: Input PIN berhasil dihapus");
        else
            $display("FAIL: Tombol clear tidak bekerja");
        
        // TEST 8: SEVEN-SEGMENT KONDISI LOCKED
        $display("--------------------------------");
        $display("TEST 8: SEVEN-SEGMENT LOCKED");

        if (seg_out === 7'b0111000)
            $display("PASS: Tampilan LOCKED sesuai");
        else
            $display("FAIL: Tampilan LOCKED tidak sesuai");

        // TEST 9: SEVEN-SEGMENT KONDISI UNLOCKED
        $display("--------------------------------");
        $display("TEST 9: SEVEN-SEGMENT UNLOCKED");

        enter_pin(4'd1, 4'd2, 4'd3, 4'd4);

        if (unlocked === 1'b1 &&
            seg_out === 7'b0111110)
            $display("PASS: Tampilan UNLOCKED sesuai");
        else
            $display("FAIL: Tampilan UNLOCKED tidak sesuai");

        // Kunci kembali brankas
        press_lock();

        // TEST 10: SEVEN-SEGMENT KONDISI WRONG
        $display("--------------------------------");
        $display("TEST 10: SEVEN-SEGMENT WRONG");

        enter_pin(4'd0, 4'd0, 4'd0, 4'd0);

        if (wrong_flag === 1'b1 &&
            seg_out === 7'b1111001)
            $display("PASS: Tampilan ERROR sesuai");
        else
            $display("FAIL: Tampilan ERROR tidak sesuai");
      
        // Menyelesaikan proses PIN salah pada TEST 10
        wait_ticks(12);

        // TEST 11: PIN SALAH KEDUA PADA SIKLUS LANJUTAN
        $display("--------------------------------");
        $display("TEST 11: PIN SALAH KEDUA");

        enter_pin(4'd0, 4'd0, 4'd0, 4'd0);

        if (wrong_flag === 1'b1)
            $display("PASS: Kesalahan PIN kedua terdeteksi");
        else
            $display("FAIL: Kesalahan PIN kedua tidak terdeteksi");

        wait_ticks(12);

        // TEST 12: PIN SALAH KETIGA
        $display("--------------------------------");
        $display("TEST 12: PIN SALAH KETIGA");

        enter_pin(4'd0, 4'd0, 4'd0, 4'd0);

        if (wrong_flag === 1'b1)
            $display("PASS: Kesalahan PIN ketiga terdeteksi");
        else
            $display("FAIL: Kesalahan PIN ketiga tidak terdeteksi");

        // Menunggu sistem memasuki LOCKOUT
        wait_ticks(12);

        // TEST 13: MEMERIKSA KONDISI LOCKOUT
        $display("--------------------------------");
        $display("TEST 13: PEMERIKSAAN LOCKOUT");

        if (uut.state == 3'd5 &&
            locked === 1'b1 &&
            alarm === 1'b1 &&
            unlocked === 1'b0)
            $display("PASS: Sistem berada dalam LOCKOUT");
        else
            $display("FAIL: Sistem tidak berada dalam LOCKOUT");

        // TEST 14: INPUT PIN SAAT LOCKOUT
        $display("--------------------------------");
        $display("TEST 14: INPUT SAAT LOCKOUT");

        timer_before = uut.timer_cnt;

        // Mencoba memasukkan digit PIN benar
        press_key(4'd1);

        if (uut.state == 3'd5 &&
            uut.digit_cnt == 3'd0 &&
            uut.entered_pin == 16'd0 &&
            locked === 1'b1 &&
            unlocked === 1'b0)
            $display("PASS: Input ditolak selama LOCKOUT");
        else
            $display("FAIL: Input masih diterima saat LOCKOUT");

        // TEST 15: PEMERIKSAAN TIMER LOCKOUT
        $display("--------------------------------");
        $display("TEST 15: PEMERIKSAAN TIMER");

        if (uut.timer_cnt > timer_before &&
            uut.state == 3'd5)
            $display("PASS: Timer LOCKOUT berjalan");
        else
            $display("FAIL: Timer LOCKOUT tidak berjalan");

        // TEST 16: LOCKOUT SELESAI
        $display("--------------------------------");
        $display("TEST 16: LOCKOUT BERAKHIR");

        wait_ticks(12);
        @(negedge clk);

        if (uut.state == 3'd0 &&
            alarm === 1'b0 &&
            locked === 1'b1 &&
            unlocked === 1'b0)
            $display("PASS: Sistem kembali ke kondisi IDLE");
        else
            $display("FAIL: Sistem belum kembali ke IDLE");

        // Akhir simulasi
        $display("--------------------------------");
        $display("SIMULASI SELESAI");
        $display("--------------------------------");

        #20;
        $finish;

    end

endmodule
