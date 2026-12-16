from dataclasses import dataclass

@dataclass
class SafeState:
    state: str = "ST_IDLE"
    entered_pin: int = 0
    digit_cnt: int = 0
    attempt_cnt: int = 0
    timer_cnt: int = 0

class PinLockGoldenModel:
    def __init__(self, stored_pin=0x1234, wrong_ticks=10, lockout_ticks=20):
        self.stored_pin = stored_pin
        self.wrong_ticks = wrong_ticks
        self.lockout_ticks = lockout_ticks
        self.s = SafeState()

    def reset(self):
        self.s = SafeState()

    def outputs(self):
        st = self.s.state
        unlocked = 1 if st == "ST_UNLOCKED" else 0
        locked = 0 if st == "ST_UNLOCKED" else 1
        wrong_flag = 1 if st == "ST_WRONG" else 0
        alarm = 1 if st == "ST_LOCKOUT" else 0
        disp_map = {
            "ST_IDLE": 0xF,
            "ST_ENTRY": self.s.digit_cnt & 0x7,
            "ST_CHECK": 0x4,
            "ST_UNLOCKED": 0xD,
            "ST_WRONG": 0xE,
            "ST_LOCKOUT": 0xA,
        }
        return {
            "state": st,
            "unlocked": unlocked,
            "locked": locked,
            "wrong_flag": wrong_flag,
            "alarm": alarm,
            "disp_code": disp_map[st],
        }

    def step(self, tick_1ms=0, key_pulse=0, key_code=0, clear_pulse=0, lock_pulse=0):
        st = self.s.state
        next_st = st
        digit_valid = 0 <= key_code <= 9
        pin_match = (self.s.entered_pin == self.stored_pin)

        # Next-state logic
        if st == "ST_IDLE":
            if key_pulse and digit_valid:
                next_st = "ST_ENTRY"
        elif st == "ST_ENTRY":
            if clear_pulse:
                next_st = "ST_IDLE"
            elif key_pulse and digit_valid and self.s.digit_cnt == 3:
                next_st = "ST_CHECK"
        elif st == "ST_CHECK":
            next_st = "ST_UNLOCKED" if pin_match else "ST_WRONG"
        elif st == "ST_UNLOCKED":
            if lock_pulse:
                next_st = "ST_IDLE"
        elif st == "ST_WRONG":
            if tick_1ms and self.s.timer_cnt == self.wrong_ticks:
                next_st = "ST_LOCKOUT" if self.s.attempt_cnt == 3 else "ST_IDLE"
        elif st == "ST_LOCKOUT":
            if tick_1ms and self.s.timer_cnt == self.lockout_ticks:
                next_st = "ST_IDLE"

        # Datapath & sequential update
        if st == "ST_IDLE":
            self.s.timer_cnt = 0
            if clear_pulse:
                self.s.entered_pin = 0
                self.s.digit_cnt = 0
            elif key_pulse and digit_valid:
                self.s.entered_pin = key_code & 0xF
                self.s.digit_cnt = 1
        elif st == "ST_ENTRY":
            if clear_pulse:
                self.s.entered_pin = 0
                self.s.digit_cnt = 0
            elif key_pulse and digit_valid:
                self.s.entered_pin = ((self.s.entered_pin << 4) | (key_code & 0xF)) & 0xFFFF
                self.s.digit_cnt += 1
        elif st == "ST_CHECK":
            self.s.entered_pin = 0
            self.s.digit_cnt = 0
            self.s.timer_cnt = 0
            if pin_match:
                self.s.attempt_cnt = 0
            elif self.s.attempt_cnt < 3:
                self.s.attempt_cnt += 1
        elif st == "ST_UNLOCKED":
            self.s.entered_pin = 0
            self.s.digit_cnt = 0
            self.s.attempt_cnt = 0
            self.s.timer_cnt = 0
        elif st == "ST_WRONG":
            if tick_1ms:
                self.s.timer_cnt = 0 if self.s.timer_cnt == self.wrong_ticks else self.s.timer_cnt + 1
        elif st == "ST_LOCKOUT":
            if tick_1ms:
                if self.s.timer_cnt == self.lockout_ticks:
                    self.s.timer_cnt = 0
                    self.s.attempt_cnt = 0
                else:
                    self.s.timer_cnt += 1

        self.s.state = next_st
        return self.outputs()

def run_all_scenarios():
    results = []

    # 1. PIN benar 1-2-3-4 -> ST_UNLOCKED lalu Lock -> ST_IDLE
    gm = PinLockGoldenModel()
    for d in [1, 2, 3, 4]:
        gm.step(key_pulse=1, key_code=d)
    gm.step()  # ST_CHECK -> ST_UNLOCKED
    ok1 = gm.outputs()["state"] == "ST_UNLOCKED" and gm.outputs()["unlocked"] == 1
    gm.step(lock_pulse=1)
    ok1 = ok1 and gm.outputs()["state"] == "ST_IDLE" and gm.outputs()["locked"] == 1
    results.append(("TC1_Correct_PIN_and_Lock", ok1))

    # 2. Clear di tengah ST_ENTRY -> kembali ke ST_IDLE
    gm.reset()
    gm.step(key_pulse=1, key_code=1)
    gm.step(key_pulse=1, key_code=2)
    assert gm.outputs()["state"] == "ST_ENTRY" and gm.s.digit_cnt == 2
    gm.step(clear_pulse=1)
    ok2 = gm.outputs()["state"] == "ST_IDLE" and gm.s.digit_cnt == 0 and gm.s.entered_pin == 0
    results.append(("TC2_Clear_During_Entry", ok2))

    # 3. Salah 2x lalu benar -> attempt_cnt ter-reset dan unlocked
    gm.reset()
    for _ in range(2):
        for d in [0, 0, 0, 0]:
            gm.step(key_pulse=1, key_code=d)
        gm.step()  # ST_CHECK -> ST_WRONG
        for _ in range(gm.wrong_ticks + 1):
            gm.step(tick_1ms=1)  # kembali ST_IDLE
    for d in [1, 2, 3, 4]:
        gm.step(key_pulse=1, key_code=d)
    gm.step()  # ST_CHECK -> ST_UNLOCKED
    ok3 = gm.outputs()["state"] == "ST_UNLOCKED" and gm.s.attempt_cnt == 0
    results.append(("TC3_Retry_Then_Success", ok3))

    # 4. Salah 3x berturut-turut -> ST_LOCKOUT lalu pulih setelah timer
    gm.reset()
    for _ in range(3):
        for d in [9, 9, 9, 9]:
            gm.step(key_pulse=1, key_code=d)
        gm.step()
        for _ in range(gm.wrong_ticks + 1):
            gm.step(tick_1ms=1)
    ok4 = gm.outputs()["state"] == "ST_LOCKOUT" and gm.outputs()["alarm"] == 1
    # Input diabaikan selama lockout (belum habis timer)
    for _ in range(5):
        gm.step(tick_1ms=1, key_pulse=1, key_code=1)
    ok4 = ok4 and gm.outputs()["state"] == "ST_LOCKOUT"
    # Selesaikan sisa timer lockout
    for _ in range(gm.lockout_ticks - 4):
        gm.step(tick_1ms=1)
    ok4 = ok4 and gm.outputs()["state"] == "ST_IDLE" and gm.s.attempt_cnt == 0
    results.append(("TC4_Lockout_3_Strikes_and_Recovery", ok4))

    all_pass = True
    for name, passed in results:
        status = "PASS" if passed else "FAIL"
        print(f"[{status}] {name}")
        if not passed:
            all_pass = False
    return all_pass

if __name__ == "__main__":
    assert run_all_scenarios(), "Ada skenario golden model yang gagal!"
