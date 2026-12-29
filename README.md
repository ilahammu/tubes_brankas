<div align="center">

# 🔐 Keypad PIN Lock — Smart Safe Digital Core

**Perancangan dan Implementasi Sistem Kunci PIN 4-Digit Berbasis Keypad pada Brankas**  
*Satu Inti RTL SystemVerilog Portabel untuk Verifikasi, Prototipe FPGA (Cyclone V), hingga Layout Fisik ASIC (Sky130A GDSII)*

[![SystemVerilog](https://img.shields.io/badge/HDL-SystemVerilog%20(IEEE%201800)-blue?style=flat-square)](#3-arsitektur-sistem--fsm)
[![FPGA](https://img.shields.io/badge/FPGA-Cyclone%20V%20%7C%20Quartus%20Prime-0071C5?style=flat-square)](#6-ringkasan-hasil-pengujian--evaluasi-ppa)
[![ASIC](https://img.shields.io/badge/ASIC-LibreLane%20%7C%20Sky130A%20130nm-teal?style=flat-square)](#6-ringkasan-hasil-pengujian--evaluasi-ppa)
[![Signoff](https://img.shields.io/badge/Signoff-DRC%200%20%7C%20LVS%200%20%7C%20Antenna%200-brightgreen?style=flat-square)](#6-ringkasan-hasil-pengujian--evaluasi-ppa)
[![Target Clock](https://img.shields.io/badge/Target%20Clock-50%20MHz%20(20%20ns)-orange?style=flat-square)](#6-ringkasan-hasil-pengujian--evaluasi-ppa)

<br/>

<img src="librelane/final/render/pin_lock.png" alt="Tata Letak Fisik ASIC pin_lock.gds (Sky130A)" width="340"/>

*Tata letak fisik `pin_lock.gds` hasil LibreLane (Sky130A `sky130_fd_sc_hd`): Die `95,965 × 106,685 µm` (`10.238 µm²`), Daya `402,98 µW`, Leakage `7,82 nW`, 0 DRC / 0 LVS / 0 Antenna.*

</div>

---

## Daftar Isi

- [🔐 Keypad PIN Lock — Smart Safe Digital Core](#-keypad-pin-lock--smart-safe-digital-core)
  - [Daftar Isi](#daftar-isi)
  - [1. Ringkasan Proyek](#1-ringkasan-proyek)
  - [2. Spesifikasi \& Fitur Utama](#2-spesifikasi--fitur-utama)
    - [Parameter Modul Inti (`pin_lock`)](#parameter-modul-inti-pin_lock)
    - [Kode Tampilan Seven-Segment (`seg_out[6:0]` Aktif-HIGH `{g,f,e,d,c,b,a}`)](#kode-tampilan-seven-segment-seg_out60-aktif-high-gfedcba)
  - [3. Arsitektur Sistem \& FSM](#3-arsitektur-sistem--fsm)
    - [Hierarki Modul](#hierarki-modul)
    - [Diagram Blok Arsitektur Inti (`pin_lock`)](#diagram-blok-arsitektur-inti-pin_lock)
    - [Diagram FSM 6-State](#diagram-fsm-6-state)
    - [Antarmuka Port Modul Inti (`pin_lock` — 21 Pin I/O)](#antarmuka-port-modul-inti-pin_lock--21-pin-io)
  - [4. Struktur Repositori](#4-struktur-repositori)
  - [5. Setup \& Cara Menjalankan](#5-setup--cara-menjalankan)
    - [Prasyarat](#prasyarat)
    - [1. Clone Repositori](#1-clone-repositori)
    - [2. Menjalankan Golden Model (Python)](#2-menjalankan-golden-model-python)
    - [3. Pemeriksaan Statis (Verilator Lint)](#3-pemeriksaan-statis-verilator-lint)
    - [4. Simulasi RTL (Icarus Verilog / EDA Playground)](#4-simulasi-rtl-icarus-verilog--eda-playground)
      - [Menggunakan Icarus Verilog (Lokal)](#menggunakan-icarus-verilog-lokal)
      - [Menggunakan EDA Playground (Tanpa Instalasi)](#menggunakan-eda-playground-tanpa-instalasi)
    - [5. Kompilasi FPGA (Intel Quartus Prime)](#5-kompilasi-fpga-intel-quartus-prime)
    - [6. Alur ASIC RTL-to-GDSII (LibreLane Sky130A)](#6-alur-asic-rtl-to-gdsii-librelane-sky130a)
  - [6. Ringkasan Hasil Pengujian \& Evaluasi PPA](#6-ringkasan-hasil-pengujian--evaluasi-ppa)
    - [Verifikasi Fungsional (RTL \& Golden Model)](#verifikasi-fungsional-rtl--golden-model)
    - [Perbandingan Implementasi FPGA vs. ASIC](#perbandingan-implementasi-fpga-vs-asic)
    - [Insight Kunci \& Evaluasi PPA (`Area > Power > Performance`)](#insight-kunci--evaluasi-ppa-area--power--performance)
  - [7. Keterbatasan \& Pengembangan Selanjutnya](#7-keterbatasan--pengembangan-selanjutnya)

---

## 1. Ringkasan Proyek

Repositori ini berisi implementasi lengkap Tugas Besar mata kuliah **Aplikasi Sistem Digital** (S1 Teknik Komputer, Universitas Telkom). Sistem yang dirancang adalah pengendali digital (**digital controller core**) untuk kunci brankas pintar berbasis **PIN 4-digit** menggunakan **SystemVerilog (RTL)** yang sepenuhnya portabel dan bebas IP vendor.

Berkas RTL inti yang sama persis (`src/smart_safe_core.sv`) digunakan di seluruh alur:
1. **Verifikasi Fungsional** — Golden Model Python, *self-checking testbench*, simulasi gelombang (`.vcd`), dan Verilator Lint.
2. **Implementasi FPGA** — Dibungkus dengan *wrapper* pembagi clock (`fpga/top_module.sv`) pada Intel Quartus Prime untuk target **Atlas-SoC (DE0-Nano-SoC) Cyclone V `5CSEMA4U23C6`**.
3. **Implementasi ASIC (RTL-to-GDSII)** — Disintesis dan di-*route* langsung dari modul inti `pin_lock` melalui **LibreLane** menggunakan PDK terbuka **SkyWater 130 nm (`sky130A`)**.

---

## 2. Spesifikasi & Fitur Utama

| Aspek | Spesifikasi Teknis |
| :--- | :--- |
| **Format PIN** | 4 digit desimal dalam format BCD 4-bit per digit (total 16-bit, nilai valid `0–9`, default `16'h1234`) |
| **Pengendali Utama** | FSM Moore 6-state berbasis `typedef enum`: `ST_IDLE`, `ST_ENTRY`, `ST_CHECK`, `ST_UNLOCKED`, `ST_WRONG`, `ST_LOCKOUT` |
| **Proteksi Brute-Force** | Maksimal 3 kali salah berturut-turut → masuk `ST_LOCKOUT`, `alarm = 1`, seluruh tombol diabaikan hingga timer habis |
| **Pengkondisian Input** | 3 instans `debouncer` (`key_valid`, `btn_clear`, `btn_lock`) dengan *2-stage synchronizer* + *debouncer* + *rising-edge pulse detector* |
| **Strategi Waktu** | *Tick-based timing* berbasis pulsa `tick_1ms` (target clock `50 MHz` / periode `20 ns`, tanpa PLL & tanpa makro SRAM) |
| **Antarmuka Inti** | 21 pin I/O (`10 input`, `11 output`) — ringkas agar tidak *pad-limited* pada ASIC |
| **Indikator Keluaran** | 4 sinyal status (`unlocked`, `locked`, `wrong_flag`, `alarm`) + dekoder 7-segment 7-bit aktif-HIGH `{g,f,e,d,c,b,a}` |
| **Prioritas PPA** | **Area > Power > Performance** |

### Parameter Modul Inti (`pin_lock`)

| Parameter | Lebar | Default (Simulasi) | Contoh Deployment FPGA | Fungsi |
| :--- | :---: | :---: | :---: | :--- |
| `STORED_PIN` | 16 bit | `16'h1234` | `16'h1234` | PIN tersimpan (4 digit BCD: `1-2-3-4`) |
| `DEBOUNCE_TICKS` | 5 bit | `5'd4` | `5'd20` (~20 ms) | Jumlah *tick* penyaring pantulan tombol |
| `WRONG_TICKS` | 14 bit | `14'd10` | `14'd1000` (~1 detik) | Durasi indikator PIN salah (`ST_WRONG`) |
| `LOCKOUT_TICKS` | 14 bit | `14'd20` | `14'd5000` (~5 detik) | Durasi mode penguncian (`ST_LOCKOUT`) |

### Kode Tampilan Seven-Segment (`seg_out[6:0]` Aktif-HIGH `{g,f,e,d,c,b,a}`)

| `disp_code` | Tampilan | Pola Biner `seg_out` | Kondisi |
| :---: | :---: | :---: | :--- |
| `4'h0` – `4'h4` | `0` – `4` | `0111111` s.d. `1100110` | Jumlah digit PIN yang telah masuk (`ST_ENTRY` / `ST_CHECK`) |
| `4'hF` | **`L`** | `7'b011_1000` | Brankas terkunci (`ST_IDLE`) |
| `4'hD` | **`U`** | `7'b011_1110` | Brankas terbuka (`ST_UNLOCKED`) |
| `4'hE` | **`E`** | `7'b111_1001` | PIN salah / Error (`ST_WRONG`) |
| `4'hA` | **`A`** | `7'b111_0111` | Alarm / Lockout aktif (`ST_LOCKOUT`) |

---

## 3. Arsitektur Sistem & FSM

### Hierarki Modul

```text
fpga/top_module.sv             (Wrapper FPGA: pembagi clock 50 MHz -> tick_1ms)
└── pin_lock                   (Modul inti portabel, src/smart_safe_core.sv)
    ├── debouncer              (u_deb_key, u_deb_clear, u_deb_lock)
    └── seven_segment          (u_seven_seg: dekoder disp_code -> seg_out[6:0])
```

### Diagram Blok Arsitektur Inti (`pin_lock`)

```mermaid
flowchart LR
    IN_BTN["key_valid, btn_clear, btn_lock"] --> DEB["3x debouncer<br/>(2-stage sync + edge detect)"]
    IN_KEY["key_code[3:0]"] --> DP["Datapath<br/>(entered_pin, digit_cnt,<br/>attempt_cnt, timer_cnt,<br/>BCD validator, PIN compare)"]
    IN_SYS["clk, rst_n, tick_1ms"] --> FSM["Control Path<br/>(FSM Moore 6-State)"]
    DEB -- "key_pulse, clear_pulse, lock_pulse" --> FSM
    FSM <--> DP
    FSM --> OUT_LED["unlocked, locked,<br/>wrong_flag, alarm"]
    FSM -- "disp_code[3:0]" --> SEG["seven_segment<br/>(7-bit Decoder)"]
    SEG --> OUT_SEG["seg_out[6:0]"]
```

### Diagram FSM 6-State

```mermaid
stateDiagram-v2
    [*] --> ST_IDLE : rst_n = 0
    ST_IDLE --> ST_ENTRY : key_pulse valid (BCD 0-9)
    ST_ENTRY --> ST_IDLE : clear_pulse
    ST_ENTRY --> ST_CHECK : digit ke-4 (digit_cnt == 3)
    ST_CHECK --> ST_UNLOCKED : entered_pin == STORED_PIN
    ST_CHECK --> ST_WRONG : entered_pin != STORED_PIN
    ST_UNLOCKED --> ST_IDLE : lock_pulse
    ST_WRONG --> ST_IDLE : timer habis & attempt_cnt < 3
    ST_WRONG --> ST_LOCKOUT : timer habis & attempt_cnt == 3
    ST_LOCKOUT --> ST_IDLE : timer lockout habis (reset attempt_cnt)
```

### Antarmuka Port Modul Inti (`pin_lock` — 21 Pin I/O)

| Port | Arah | Lebar | Deskripsi |
| :--- | :---: | :---: | :--- |
| `clk` | Input | 1 bit | Sinyal clock utama (target 25–50 MHz) |
| `rst_n` | Input | 1 bit | Reset asinkron aktif-rendah (*active-low*) |
| `tick_1ms` | Input | 1 bit | Pulsa waktu periodik 1 ms untuk *debouncer* dan *timer* |
| `key_code` | Input | 4 bit | Masukan digit PIN dalam format BCD (`0–9`; `10–15` diabaikan) |
| `key_valid` | Input | 1 bit | Penanda tombol angka ditekan |
| `btn_clear` | Input | 1 bit | Tombol hapus digit saat `ST_ENTRY` (tidak mereset `attempt_cnt`) |
| `btn_lock` | Input | 1 bit | Tombol kunci ulang brankas saat `ST_UNLOCKED` |
| `unlocked` | Output | 1 bit | `1` saat brankas terbuka (`ST_UNLOCKED`) |
| `locked` | Output | 1 bit | `1` saat brankas terkunci |
| `wrong_flag` | Output | 1 bit | `1` saat PIN salah (`ST_WRONG`) |
| `alarm` | Output | 1 bit | `1` saat mode penguncian darurat (`ST_LOCKOUT`) |
| `seg_out` | Output | 7 bit | Keluaran 7-segment aktif-HIGH `{g, f, e, d, c, b, a}` |

---

## 4. Struktur Repositori

```text
tubes_brankas/
├── src/
│   └── smart_safe_core.sv                # RTL inti portabel (pin_lock, debouncer, seven_segment)
├── tb/
│   ├── golden_model.py                   # Golden model referensi Python
│   ├── pin_benar.sv                      # Testbench skenario PIN benar & lock
│   ├── full_sistem.sv                    # Testbench 10 skenario fungsional utama
│   └── pengujian_lockout_countdown.sv    # Testbench 16 skenario (termasuk proteksi & timer lockout)
├── fpga/
│   ├── top_module.sv                     # Wrapper FPGA (clock divider 50 MHz -> 1 ms + u_pin_lock)
│   ├── top_module.sdc                    # Timing constraint 50 MHz untuk Quartus Timing Analyzer
│   ├── brankas_aja.qpf                   # File proyek Intel Quartus Prime
│   ├── top_module.qsf                    # Pengaturan target Cyclone V 5CSEMA4U23C6 (Atlas-SoC)
│   └── top_module.sof                    # Bitstream FPGA hasil kompilasi penuh
├── librelane/
│   ├── config.json                       # Konfigurasi alur ASIC LibreLane (Sky130A, 50 MHz)
│   └── final/                            # Artefak hasil akhir ASIC (GDSII, metrik, netlist, timing)
│       ├── gds/pin_lock.gds              # Tata letak fisik akhir siap fabrikasi (GDSII)
│       ├── render/pin_lock.png           # Visualisasi render tata letak chip
│       ├── metrics.json & metrics.csv    # Metrik lengkap signoff, area, timing, dan daya
│       ├── nl/pin_lock.nl.v              # Gate-level netlist pasca-PnR
│       ├── sdc/pin_lock.sdc              # Berkas constraint timing hasil alur LibreLane
│       ├── sdf/ & spef/                  # Data tunda pasca-layout & ekstraksi parasitik
│       └── lib/ & lef/ & def/            # Abstraksi library, LEF, dan DEF
├── docs/
│   └── Kelompok 1_TK-48-03_Laporan Apsisdig.pdf   # Laporan Tugas Besar lengkap
├── .gitignore
└── README.md
```

---

## 5. Setup & Cara Menjalankan

### Prasyarat

Pilih alat sesuai tahap yang ingin dijalankan:

| Tahap | Perangkat Lunak yang Dibutuhkan |
| :--- | :--- |
| **Golden Model** | Python 3.8+ (tanpa dependensi eksternal — hanya *standard library*) |
| **Simulasi RTL** | [Icarus Verilog (`iverilog`)](https://steveicarus.github.io/iverilog/) + [GTKWave](http://gtkwave.sourceforge.net/), atau langsung di [EDA Playground](https://edaplayground.com/) |
| **Linting RTL** | [Verilator](https://verilator.org/) (diuji pada Verilator 5.032 di Ubuntu WSL) |
| **Implementasi FPGA** | Intel Quartus Prime Lite Edition (diuji pada versi `25.1std.0 Lite`, family Cyclone V) |
| **Alur ASIC (RTL-to-GDSII)** | Linux / Windows WSL2 (Ubuntu) + [Docker](https://www.docker.com/) + [LibreLane](https://librelane.readthedocs.io/) + [KLayout](https://www.klayout.de/) (opsional untuk membuka `.gds`) |

---

### 1. Clone Repositori

```bash
git clone https://github.com/ilahammu/tubes_brankas.git
cd tubes_brankas
```

---

### 2. Menjalankan Golden Model (Python)

Golden model memverifikasi logika FSM & datapath secara independen di Python:

```bash
python tb/golden_model.py
```

> Di Linux/macOS gunakan `python3 tb/golden_model.py`.

**Output yang diharapkan:**
```text
[PASS] TC1_Correct_PIN_and_Lock
[PASS] TC2_Clear_During_Entry
[PASS] TC3_Retry_Then_Success
[PASS] TC4_Lockout_3_Strikes_and_Recovery
```

---

### 3. Pemeriksaan Statis (Verilator Lint)

Pastikan kode RTL bersih dari *syntax error*, *unintended latch*, dan *width mismatch*:

```bash
verilator --lint-only -Wall -Wno-DECLFILENAME --top-module pin_lock src/smart_safe_core.sv
```

> Flag `-Wno-DECLFILENAME` digunakan karena tiga modul (`debouncer`, `pin_lock`, `seven_segment`) disatukan dalam satu berkas `src/smart_safe_core.sv`. Hasil yang diharapkan: **0 error dan 0 warning**.

---

### 4. Simulasi RTL (Icarus Verilog / EDA Playground)

#### Menggunakan Icarus Verilog (Lokal)

Instalasi cepat di Ubuntu/WSL:
```bash
sudo apt update && sudo apt install -y iverilog gtkwave
```

Jalankan salah satu testbench di folder `tb/`:

```bash
# 1) Pengujian lengkap 16 skenario (termasuk proteksi input & countdown lockout)
iverilog -Wall -g2012 -o sim.out src/smart_safe_core.sv tb/pengujian_lockout_countdown.sv && vvp sim.out

# 2) Pengujian 10 skenario fungsional utama
iverilog -Wall -g2012 -o sim.out src/smart_safe_core.sv tb/full_sistem.sv && vvp sim.out

# 3) Pengujian cepat PIN benar & lock
iverilog -Wall -g2012 -o sim.out src/smart_safe_core.sv tb/pin_benar.sv && vvp sim.out
```

Untuk melihat gelombang sinyal hasil simulasi:
```bash
gtkwave dump.vcd
```

#### Menggunakan EDA Playground (Tanpa Instalasi)
1. Buka [edaplayground.com](https://edaplayground.com/).
2. Pilih **Tools & Simulators**: `Icarus Verilog 12.0`, aktifkan **Open EPWave after run**.
3. Tempel isi `src/smart_safe_core.sv` ke panel **Design** (`design.sv`).
4. Tempel isi salah satu berkas di `tb/` (misalnya `tb/pengujian_lockout_countdown.sv`) ke panel **Testbench** (`testbench.sv`).
5. Klik **Run** untuk melihat log `PASS/FAIL` dan gelombang di EPWave.

---

### 5. Kompilasi FPGA (Intel Quartus Prime)

1. Buka **Intel Quartus Prime Lite Edition**.
2. Pilih **File → Open Project...** lalu buka `fpga/brankas_aja.qpf`.
3. **Catatan Path RTL:** Pada berkas `fpga/top_module.qsf`, entri sumber merujuk ke `smart_safe_core.sv` di direktori `fpga/`. Jika Quartus melaporkan `smart_safe_core.sv` tidak ditemukan, lakukan salah satu langkah berikut:
   - Buka **Project → Add/Remove Files in Project...**, hapus entri lama `smart_safe_core.sv`, lalu tambahkan `../src/smart_safe_core.sv`; **atau**
   - Salin `src/smart_safe_core.sv` sementara ke folder `fpga/` sebelum kompilasi.
4. Klik **Processing → Start Compilation** (menjalankan *Analysis & Synthesis*, *Fitter*, *Assembler*, dan *Timing Analyzer*).
5. Setelah selesai, berkas bitstream dihasilkan di `fpga/output_files/top_module.sof` (salinan hasil kompilasi proyek ini sudah tersedia di `fpga/top_module.sof`).

> **Catatan Deployment Fisik:** Jika akan diprogram ke papan fisik Atlas-SoC / DE0-Nano-SoC, lengkapi pemetaan pin (*Pin Planner*) di `fpga/top_module.qsf` dan sesuaikan override parameter pada instansiasi `u_pin_lock` di `fpga/top_module.sv` (misalnya `DEBOUNCE_TICKS = 20`, `WRONG_TICKS = 1000`, `LOCKOUT_TICKS = 5000`).

---

### 6. Alur ASIC RTL-to-GDSII (LibreLane Sky130A)

> **Catatan:** Artefak hasil akhir ASIC (GDSII, metrik, netlist, SPEF, SDF, render PNG) sudah tersedia di `librelane/final/` sehingga bisa langsung diinspeksi tanpa menjalankan ulang alur.

Jika ingin menjalankan ulang alur RTL-to-GDSII secara mandiri (disarankan pada **Linux / Ubuntu WSL2** dengan Docker aktif):

```bash
# 1) Buat virtual environment Python & pasang LibreLane
python3 -m venv .venv
source .venv/bin/activate
pip install --upgrade pip librelane

# 2) Jalankan alur Classic 80 tahap pada PDK Sky130A
librelane --dockerized --pdk sky130A librelane/config.json
```

Hasil eksekusi baru akan tersimpan pada `librelane/runs/RUN_<timestamp>/`.

Untuk melihat tata letak fisik `.gds` secara interaktif:
```bash
klayout librelane/final/gds/pin_lock.gds
```

---

## 6. Ringkasan Hasil Pengujian & Evaluasi PPA

### Verifikasi Fungsional (RTL & Golden Model)
- **Verilator Lint:** `0 error`, `0 warning` (`-Wall -Wno-DECLFILENAME`, selesai dalam `0,020 s`).
- **Self-Checking Testbench vs. Golden Model (Laporan Bab 6.1):** **363 PASS, 0 FAIL**, 15 SKIP (terlalu dekat batas timer) dari **378 vektor uji** (9 skenario terarah `S1–S9` + 5 skenario acak `R1–R5` seed `2026`).
- **FSM Coverage:** **100%** — seluruh **6/6 state** dan **9/9 jalur transisi sah** tercakup.

### Perbandingan Implementasi FPGA vs. ASIC

| Aspek Perbandingan | FPGA (Cyclone V `5CSEMA4U23C6`) | ASIC (Sky130A `sky130_fd_sc_hd`) |
| :--- | :--- | :--- |
| **Modul Diimplementasi** | `top_module` (wrapper + inti `pin_lock`) | `pin_lock` (inti saja) |
| **Sumber Daya Logika** | `79 / 15.880 ALM` (`< 1%`) | `281` sel sintesis (`486` sel aktif pasca-PnR; `1.191` total instance) |
| **Register / Flip-Flop** | `101` register (termasuk *clock divider* 16-bit) | `68` flip-flop (`67 × dfrtp_2` + `1 × dfstp_2`) |
| **Blok IP Khusus** | Block Memory `0%`, DSP `0%`, PLL/DLL `0%` | Tidak ada makro SRAM / PLL |
| **Jumlah Pin I/O** | `20` pin (`9` input, `11` output) | `21` pin (`10` input, `11` output) |
| **Luas Fisik / Utilisasi** | `< 1%` kapasitas chip Cyclone V | Core `7.136,84 µm²` (`68,72%`); Die `10.238,00 µm²` (`≈ 0,01 mm²`) |
| **Panjang Kabel Total** | — | `7.819 µm` (`2.642` via) |
| **Frekuensi Maksimum (`Fmax`)** | `266,24 MHz` (Slow 1100 mV 85 °C; `5,3×` target) | `≈ 90,70 MHz` (corner terburuk `max_ss_100C_1v60`) |
| **Timing Closure (50 MHz)** | **Terpenuhi** | **Terpenuhi** (Setup `+8,974 ns`, Hold `+0,108 ns`, WNS/TNS = `0`) |
| **Konsumsi Daya** | Belum diukur (*Power Analyzer* belum dijalankan) | **`402,98 µW`** (`303,49 µW` internal, `99,49 µW` switching, **`7,82 nW`** leakage) |
| **Status Verifikasi Fisik** | Kompilasi penuh & bitstream `.sof` lulus | **DRC `0`, LVS `0`, Antenna `0`, Disconnected Pin `0` (Passed)** |

### Insight Kunci & Evaluasi PPA (`Area > Power > Performance`)
- **Penyumbang Area Terbesar (ASIC):** 68 flip-flop hanya 24,2% dari jumlah sel sintesis, tetapi menyumbang **49,55%** luas logika (`1.786,71 µm²`). Rinciannya: 3 *debouncer* (`27 FF`) + `entered_pin` (`16 FF`) + `timer_cnt` (`14 FF`) + `digit_cnt` (`3 FF`) + `attempt_cnt` (`2 FF`) + FSM *one-hot* (`6 FF`).
- **Area (Prioritas 1 — Terpenuhi):** Pemisahan *clock divider* keluar inti (*tick-based timing*) dan pustaka *High Density* menjaga luas die sangat mungil (`≈ 0,01 mm²`).
- **Power (Prioritas 2 — Terpenuhi):** Daya total hanya `0,403 mW` dengan *leakage* `7,82 nW` (`< 0,01%`), sangat ideal untuk brankas digital bertenaga baterai yang dominan berada di kondisi *idle*.
- **Performance (Prioritas 3 — Terpenuhi):** Baik FPGA (`266,24 MHz`) maupun ASIC (`≈ 90,70 MHz`) melampaui target `50 MHz` dengan *setup/hold slack* positif.

---

## 7. Keterbatasan & Pengembangan Selanjutnya

- **Keterbatasan saat ini:**
  1. Pengujian langsung pada papan fisik Atlas-SoC (DE0-Nano-SoC) dengan keypad dan 7-segment nyata serta estimasi *Quartus Power Analyzer* belum dijalankan.
  2. Estimasi daya ASIC menggunakan *default switching activity* dari OpenROAD, dan *gate-level simulation* memakai `.sdf` belum dijalankan.
  3. Terdapat 22 peringatan *max slew* pada sudut ekstrem *slow* (`1,60 V`, `100 °C`) dengan SDC bawaan LibreLane, namun tanpa pelanggaran setup/hold maupun DRC/LVS.
- **Pengembangan selanjutnya:**
  1. Melengkapi *pin assignment* pada `fpga/top_module.qsf` untuk uji papan fisik dan pengukuran *Quartus Power Analyzer*.
  2. Menambahkan SDC khusus ASIC (`PNR_SDC_FILE` / `SIGNOFF_SDC_FILE`) dan penyesuaian *drive strength* buffer untuk menghilangkan peringatan *max slew*.
  3. Menjalankan simulasi pasca-layout (*gate-level simulation* + `.sdf`), menambahkan fitur **ganti PIN** saat `ST_UNLOCKED`, serta membandingkan hasil lintas PDK terbuka (misalnya **Sky130A vs. GF180MCU**).

---
