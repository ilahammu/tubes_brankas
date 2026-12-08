
module tb_pin_lock;

    logic clk;
    logic rst_n;
    logic tick_1ms;

    logic [3:0] key_code;
    logic key_valid;
    logic btn_clear;
    logic btn_lock;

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

    // Membuat tick 1 ms untuk simulasi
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
            wait_ticks(8);

            key_valid = 0;
            wait_ticks(8);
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

    // Pengujian sistem
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_pin_lock);

        rst_n = 0;
        key_code = 0;
        key_valid = 0;
        btn_clear = 0;
        btn_lock = 0;

        // Reset sistem
        repeat (5) @(posedge clk);
        rst_n = 1;

        wait_ticks(2);

        // Tes memasukkan PIN benar: 1234
        $display("TEST 1: Memasukkan PIN benar");

        press_key(4'd1);
        press_key(4'd2);
        press_key(4'd3);
        press_key(4'd4);

        repeat (5) @(posedge clk);

        if (unlocked == 1 && locked == 0)
            $display("PASS: Brankas berhasil terbuka");
        else
            $display("FAIL: Brankas gagal terbuka");

        // Tes mengunci kembali brankas
        $display("TEST 2: Menekan tombol lock");

        press_lock();

        repeat (5) @(posedge clk);

        if (locked == 1 && unlocked == 0)
            $display("PASS: Brankas berhasil dikunci");
        else
            $display("FAIL: Brankas gagal dikunci");

        $display("SIMULASI SELESAI");

        #20;
        $finish;
    end

endmodule
