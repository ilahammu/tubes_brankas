// Dekoder 7-Segment Kombinasional (Aktif-HIGH: {g, f, e, d, c, b, a})
module seven_segment (
    input  logic [3:0] disp_code,
    output logic [6:0] seg_out
);
    always_comb begin
        seg_out = 7'b000_0000; // Nilai default untuk mencegah latch
        case (disp_code)
            4'h0:    seg_out = 7'b011_1111; // Angka 0
            4'h1:    seg_out = 7'b000_0110; // Angka 1
            4'h2:    seg_out = 7'b101_1011; // Angka 2
            4'h3:    seg_out = 7'b100_1111; // Angka 3
            4'h4:    seg_out = 7'b110_0110; // Angka 4
            4'hA:    seg_out = 7'b111_0111; // 'A' = Alarm / Lockout
            4'hD:    seg_out = 7'b011_1110; // 'U' = Unlocked
            4'hE:    seg_out = 7'b111_1001; // 'E' = Error / PIN Salah
            4'hF:    seg_out = 7'b011_1000; // 'L' = Locked (Idle)
            default: seg_out = 7'b000_0000; // Padam
        endcase
    end
endmodule
