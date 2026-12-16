create_clock -name clk_50m -period 20.000 [get_ports {clk}]
set_false_path -from [get_ports {rst_n key_code[*] key_valid btn_clear btn_lock}]
set_false_path -to   [get_ports {unlocked locked wrong_flag alarm seg_out[*]}]