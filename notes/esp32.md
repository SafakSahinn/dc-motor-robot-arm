# ESP32 track: working notes

**English** · [Türkçe](esp32.tr.md)

Board: ESP32-S (classic ESP32-D0WD-V3 rev 3.1, 2 cores at 240 MHz, FPU), USB bridge CP2102 (COM4).
Firmware: `firmware/` (PlatformIO, Arduino-ESP32). MATLAB side: `simulation/6_esp32/`.
Roadmap: 1) environment, 2) serial protocol, 3) 1 kHz task skeleton, 4) porting the algorithm to C,
5) step-locked PIL (42 scenarios), 6) real-time twin on the board, 7) sensor/driver code.

## Step 1: environment (2026-11-06, 3521756)

PlatformIO 6.2.0 (`python -m platformio ...`), upload at 921600 baud, no BOOT button needed.
100 000 volatile float multiply-adds in 6.3 ms: the FPU works.

## Step 2: binary serial protocol (2026-11-06)

### Packet

```
[A5][5A][tip:1][sira:2][uzunluk:1][yuk:0..128][crc:2]     (little-endian)
crc = CRC16-CCITT-FALSE (0x1021, initial 0xFFFF), over tip..yuk
```

(`tip` = type, `sira` = sequence number, `uzunluk` = length, `yuk` = payload.) Overhead 8 bytes.
Types: `01` echo, `02` counters, `03` reset counters, `04` change baud (acknowledged at the old
speed, then switch); reply type = request | 0x80, `7F` error. The board expects each packet's
sequence number to be the previous one +1 and counts CRC errors, sequence skips, junk bytes
(loss of sync) and length errors. Definition: `firmware/src/protocol.h`; MATLAB counterpart:
`prot_pack.m`, `prot_decode.m`, `prot_crc16.m` (self-test: `'123456789'` → `0x29B1`).

### Measurement (`serial_timing.m`, log `serial_timing_log.txt`, figure `serial_timing.png`)

PIL-sized payload: 6 floats = 24 B, packet 32 B. RTT = from MATLAB's `write` call until the last
byte of the reply is read, N = 5000. Streaming: 64 packets in a single write, 64 replies read, 40 repeats.

With the final firmware (step 3 version: communication on core 0, blocking reads):

| baud | RTT p50 | p99 | longest | packets/s (streaming) | kB/s each way | loss / errors |
|---:|---:|---:|---:|---:|---:|---:|
| 921 600 | 1.19 ms | 1.39 ms | 3.30 ms | 2374 | 76.0 | 0 / 0 |
| 1 000 000 | 1.12 ms | 1.33 ms | 3.36 ms | 2620 | 83.8 | 0 / 0 |
| **1 500 000** | **0.88 ms** | **1.06 ms** | 2.13 ms | 3274 | 104.8 | 0 / 0 |
| 2 000 000 | does not work (the board switches, the CP2102 does not pass the reply on) | | | | | |
| 3 000 000 | not accepted by the .NET/CP210x driver (upper limit 2 187 500) | | | | | |

7561 packets per baud rate; zero CRC errors, sequence skips and junk bytes. In the step 2 version
(communication inside `loop()`, polling) the numbers were at the same level: p50 0.85 ms at 1.5 M.

**A loss seen once:** in the first `serial_timing` run of the step 3 firmware, in a 64-packet
batch write at 1.5 M, 448 bytes (14 packets) did not arrive. It could not be reproduced in the
next MATLAB run or with Python over 6 × 2561 packets; the cause is unknown. Since PIL is
step-locked it does no batch writes; when pulling logs, each chunk is also verified with CRC +
sequence number, so a loss cannot pass silently. In long PIL runs a loss/timeout counter should
be kept, and a resend requested if needed.
*Update in step 6:* most likely the same event. It was reproduced in step 6 ("Replies stuck on
the serial line"): the reply reaches the PC only with the next request; the stall is in the
USB / PC path. The MATLAB side was made robust with a sync.

### Three findings

1. **MATLAB `serialport()` cannot be used: every reply takes ~15.7 ms.** Same board, same packet:
   Python (pyserial) 1.3 ms, MATLAB `serialport` p50 15.7 ms (min 9.2). 15.625 ms is Windows'
   default timer tick (1/64 s); `serialport`'s background read thread wakes up on this tick.
   Polling `NumBytesAvailable` behaves the same. Fix: **.NET `System.IO.Ports.SerialPort`**
   from inside MATLAB (`esp32_open.m`). It uses a blocking `ReadFile` and needs no extra
   toolbox. Software analogy: `serialport` works in "check the mailbox every 15 ms" mode; .NET
   in "wait at the door until the letter arrives" mode.
2. **Byte-by-byte `Serial.read()` on the board was a bottleneck.** Every call takes and releases
   a lock in the IDF UART driver. Switching to a bulk `Serial.read(buf, n)` brought RTT p50 at
   921 600 from 1.65 → 1.13 ms and streaming from 1761 → 2385 packets/s; at 1.5 M, RTT 1.35 →
   0.85 ms. Lesson: in steps 3–5 always use bulk reads/writes on the board's serial side.
3. **The rest of the RTT is largely fixed.** Going from 921 600 → 1.5 M, the time on the wire
   for 2 × 32 B × 10 bits goes from 0.69 → 0.43 ms (difference 0.26 ms), and the RTT difference
   is 0.28 ms. The remaining ~0.4 ms comes from USB (CP2102 + Windows driver) and the .NET calls;
   it does not shrink with baud rate. The board's packet processing time is at most 40–150 µs
   (longer at 921 600 while waiting on the write FIFO).

### What it means for PIL (step-locked, 1 ms step)

One PIL round ≈ RTT + packing/decoding in MATLAB + one step of the twin + the algorithm's computation on the board.

- RTT (1.5 M, p50/p99): 0.88 / 1.06 ms.
- MATLAB pack + decode: **~130 µs** (the CRC's byte loop is interpreted). If needed the CRC
  could be vectorised, or a simple checksum used in one direction during PIL; enough for now.
- Twin step and board computation: to be measured in steps 4–5 (board side estimated at tens of µs).

So one round is **~1.0–1.2 ms + the twin step**. PIL runs close to real time, most likely a bit
slower. Since it is step-locked this is not a problem: the board does not run on its own clock
but on the sample MATLAB sends, and one simulated second takes ~1.1–1.5 wall-clock seconds. The
total time for the 42 scenarios is set by the scenario length. Occasional long rounds (longest
2.4–6.8 ms, Windows timing) only stretch the wall clock; they do not change the result.

**Decision:** PIL runs at 1.5 Mbaud. The board starts at 921 600 and MATLAB switches it to 1.5 M
with `T_BAUD`. In real-time operation (steps 6–7) MATLAB is not in the loop, so this latency
does not matter; the serial line only carries commands and the log buffer.

## Step 3: 1 kHz control task skeleton (2026-11-06)

### Structure (`firmware/src/main.cpp`)

- **Core 1, control task**, highest priority. A hardware timer (1 MHz counter, alarm at 1000 µs)
  raises an interrupt; the interrupt notes the cycle counter and wakes the task with a
  notification. The timer is set up inside the task, so the interrupt is also bound to core 1.
  For now the task runs a dummy float load (`sahteAdim`); in step 4 the real algorithm goes here.
- **Core 0, communication task.** `Serial.begin` is called here, so the UART interrupt is also
  installed on core 0. The first byte is awaited with a blocking read (`readBytes`, the task
  sleeps), the rest is read in bulk. The Arduino `loop()` task is deleted.
- **Log buffer**: 10 000 rounds × 8 B (period, interrupt→wake latency, step time; CPU cycles,
  240 MHz → 4.2 ns). New packets: `10` start logging (N, load), `11` status, `12` read log.
  `12` sends the requested range as **back-to-back packets** (30 records per packet, sequence
  number = chunk index) without waiting. Missed interrupts are also counted.

### Measurement (`loop_timing.m`, log `loop_timing_log.txt`, figure `loop_timing.png`)

Each condition 10 000 rounds (10 s). In B and C, MATLAB sends step-locked echoes continuously
during logging (~9400 packets, a PIL-like load).

| condition | \|period deviation\| p99 | largest | wake latency p50 / p99 / longest | step time longest | missed |
|---|---:|---:|---:|---:|---:|
| A: quiet line, step ~19 µs | 0.012 µs | 6.7 µs | 8.5 / 8.5 / 15.2 µs | 27 µs (first round, cache) | 0 |
| B: echo traffic, step ~19 µs | 6.7 µs | 9.6 µs | 8.5 / 13.9 / 17.4 µs | 19.4 µs | 0 |
| C: echo traffic, step ~300 µs | 6.4 µs | 9.2 µs | 8.5 / 14.0 / 17.2 µs | 302 µs | 0 |

Log pull: 10 000 records (80 kB) in 0.56 s, 143 kB/s (95 % of 1.5 M). In all conditions zero
CRC errors, sequence skips and junk bytes on the board side.

### Interpretation

- **Period deviation at most ~10 µs, i.e. 1 % of the period.** The mean period is exactly
  1000.0000 µs (the hardware timer does not drift); the deviation comes only from jitter in the
  wake latency. Negligible for 1 kHz control: in work item 5a the twin tolerated up to 2 ms of
  measurement delay, 200 times larger.
- **Wake latency is a constant ~8.5 µs** (Arduino timer wrapper + FreeRTOS context switch).
  Under serial traffic the tail stretches to 17 µs. Even though communication is on a separate
  core, the two cores share the FreeRTOS kernel lock: while core 0 holds the lock in the UART
  queue, core 1's notification waits briefly. Software analogy: two threads on separate CPUs
  touching the same mutex. If needed, doing the work directly in the interrupt (instead of a
  task) or using ESP-IDF's `gptimer` without the wrapper would reduce this; not needed for now.
- **A heavy load (300 µs) does not disturb the timing**: the period and latency distributions are
  the same as in B, no missed interrupts. The budget for the real algorithm (step 4) is
  comfortable: 1000 µs − ~20 µs latency.
- **The step time itself is very stable**: the 19 µs step has p50 18.98, p99 19.30 µs. In step 4
  the algorithm's time will be measured directly with this infrastructure.

## Step 4: porting the algorithm to C++ (2026-11-06)

### Code (`firmware/src/control.h/.cpp`)

`kontrol::Kontrolcu`: `baslat(Ayar)` + `adim(Girdi) → Cikti` (init(config) + step(input) →
output). Plain C++ (only `<stdint.h>`, `<math.h>`), not tied to Arduino. Scope: P-PI (motor-side
position + motor speed), offset (`s_of*r + mgl sin(th_ref)/K_s`), torque observer, face estimator
(passive / event / probing / event+probing, ramp), saturation, anti-windup, integral dead band,
driver dead band. The order matches `arm_sim.m` exactly; every block has the MATLAB line number
in a comment.

- **Input** (10 B): motor AS5600 raw angle (0..4095), motor speed, measured torque.
  **Output** (20 B): u, w^, d^, s_of, s^, probing phase, computation time (cycles).
  **Config** (180 B): also the packet payload; MATLAB counterpart `ctl_config_pack.m`.
- **Multi-turn counting:** at every sample Δ = raw − previous is wrapped into [−2048, 2048) and
  added to an int32 counter (the recipe in `architecture.md`). Initial count `Ayar.ilkSayim`.
- **float and large angles:** at 180° the count is ≈ 61 440; a float holds the angle (≈ 3.14 rad)
  with a step of 2.4e-7 rad, while the observer's 1 ms increments are ~1e-6 rad. So angles are
  always computed as differences: target = `refC` counts + `refF` fraction, and the observer
  carries the difference (phi^ − last measurement) instead of phi^. Software analogy: keeping an
  integer "epoch" + a small floating offset instead of adding small durations to a large timestamp.
- **Time thresholds are converted to integers:** `yokBekle`, `yokTmin`, `yokTmax`, `yokPer` and
  the event mask are converted to sample counts in `baslat`, reproducing MATLAB's double
  comparison exactly (including the accumulated `ykT + Ts`). Example: had `yokTmax` 0.3 been
  converted to float and compared, it would end at sample 301 instead of 300.
- **IRAM:** `adim()` is in IRAM (`KONTROL_HIZLI`). While it was in flash, cache misses pushed the
  first round to 308 µs, the first probe to 16–28 µs, and the first sample of every packet in PIL
  to ~40 µs. Float division was also removed (the ESP32 FPU has no hardware divide; 1/J_M is
  precomputed).
- **Speed source:** `HIZ_GIRDI` (motor speed supplied from outside) or `HIZ_GOZLEMCI` (w^).
  **Caution:** in the setup of the 42 scenarios `p.fv = Inf`, i.e. in the twin the controller sees
  the motor speed **without error**. The equivalence test therefore runs with `HIZ_GIRDI`. On the
  hardware the speed will come from the observer (the `architecture.md` §4.1 update); this has
  not been tested in the twin yet (below).
- `baslat()` takes ~1 ms because of double computations. It is not called in the 1 kHz task: the
  communication task builds a ready object and the control task copies it.
- Gains: `kp`, `KV`, `KI` come from the config (r_gs 0.50 fixed in the 42 scenarios). The
  angle-dependent table (`tablo_ilk_D.csv`) is not in the code yet; when the target changes it
  will be sent together with the config.

New packets (`protocol.h`): `20` T_KTL_BASLAT (Config → Derived: refC, refF, threshold counts),
`21` T_KTL_ADIM (n ≤ 12 Inputs → n Outputs; n = 1 in PIL). Also, if logging `10` is started with
`yukIter = 0`, the 1 kHz task runs the real algorithm with synthetic input instead of the dummy load.

`p.ktlKayit` was added to `arm_sim.m` (off by default): the input and output of every control
sample are written to `out.ktl`. Regression check: only the date line changed in the
`uncertain_band` and `face_estimator_as5600` logs.

### Open-loop equivalence test (`ctl_equivalence.m`, log `ctl_equivalence_log.txt`)

The twin runs the 42 scenarios with the "INA228 baseline" setup of `current_noise.m` (1 kHz,
AS5600 on the motor shaft, 0.4 ms delay, 0.043° noise, observer torque from the INA228, current
loop 500 Hz, event+probing, yokOrta 0.6, vDurF 10 Hz), with and without friction. The recorded
inputs are fed to the board 12 samples at a time; the board runs with its own state (the twin's
state is not copied).

| | with friction | without friction |
|---|---:|---:|
| discrete decisions (s^, probing phase) identical in all 8000 samples | 42/42 | 42/42 |
| largest \|Δu\| [N m] | 3.4e-7 | 3.2e-7 |
| largest \|Δw^\| [rad/s] | 1.2e-7 | 1.4e-7 |
| largest \|Δd^\| [N m] | 4.3e-8 | 4.4e-8 |
| largest \|Δs_of\| | 2.6e-6 | 2.6e-6 |
| step time on the board mean / p99 / longest [µs] | 3.53 / 4.01 / 9.48 | 3.54 / 4.00 / 9.46 |

The differences are at the level of float rounding (~1e-6 of u's 0.49 N m saturation). The
2.6e-6 in s_of is the float accumulation of the ramp step (0.004).

**In the 1 kHz task (core 1, synthetic input, 10 000 rounds):** step mean 3.66 µs, p99 4.10,
longest 37.7 µs (first round only); period deviation at most 1.7 µs, 0 missed interrupts. 0.4 %
of the budget (~980 µs). Zero CRC errors, sequence skips and junk bytes in the board counters.

### Still open

- ~~**Speed source**~~ **CLOSED (6 November 2026):** `p.vKaynak = 'gozlemci'` was added to the
  twin (`speed_observer.m`, details in `framing.md` "The controller's speed = the observer's w^").
  With w^ (gozW 40 Hz), H7 42/42 and B13 ≤ 0.32° in both twins; the same as with the ideal speed.
  Margin gozW 30–50 Hz. In this mode `ctl_config_pack.m` sends `hizKaynak = 1` (HIZ_GOZLEMCI).
  `ctl_equivalence.m` with `KTL_VKAYNAK=gozlemci` (log `ctl_equivalence_observer_log.txt`): 81/84
  scenarios identical in discrete decisions, |Δw^| ≤ 1.5e-7. The remaining 3 are a single-sample
  tie: in probing `yol <= ykDm·yokOrta`, travel = 165 = 0.6·275 counts. In double radians it
  comes out "not passed", in float counts "passed"; the board brakes 1 ms earlier, everything
  after is the same. Unrelated to speed. **PIL will be run in this mode** (the hardware choice).
- The angle-dependent gain/offset table is not in the code (config per target).

## Step 5: step-locked PIL (2026-11-07)

The twin runs in MATLAB. At every control sample (1 ms) the motor measurement goes to the board
with `T_KTL_ADIM` (n = 1), and the board's u is applied to the twin. The board is inside the loop
but not in real time: the twin waits for the reply (software analogy: instead of a live system,
an integration test that sends each request one by one and waits for its reply).

### Code
- `arm_sim.m`: the `p.ktlDis` hook, `[u, c] = p.ktlDis(kc, sayim, v, uo, ilkSayim)`.
  The MATLAB controller is still computed (**shadow**: it sees the same measurements), then the
  external controller's u is applied to the plant. So at every sample, in closed loop, the board
  and MATLAB are compared with the same input. Only with yuzKes on and n = 1; `out.ktl.uM`
  (shadow u), `out.ktl.kart` (the board's outputs). Without the hook the behaviour is unchanged
  (regression: only the date changed in the `uncertain_band`, `face_estimator_as5600` logs).
- `6_esp32/pil.m`: 42 scenarios × with/without friction, "INA228 baseline" setup,
  `vKaynak = 'gozlemci'` (HIZ_GOZLEMCI on the board). Each scenario runs twice: **reference**
  (MATLAB only) and **PIL**. Both with n = 1 and the same seed: since the encoder noise comes from
  a single `randn` stream, comparing against the 42-wide vector run would not be fair. The board
  is set up at `kc = 1` with `T_KTL_BASLAT` (3 attempts).

### Result (log `pil_log.txt`, 84 scenarios, 672 085 packets)

| | with friction | without friction |
|---|---:|---:|
| H7 PIL / reference | 42/42 / 42/42 | 42/42 / 42/42 |
| worst \|e\| PIL / ref [°] | 0.178 / 0.177 | 0.002 / 0.002 |
| B13 max PIL / ref [°] | 0.324 / 0.324 | 0.296 / 0.296 |
| discrete decisions of board and shadow identical over 8000 samples | 42/42 | 42/42 |
| largest \|u_board − u_shadow\| [N m] | 3.6e-7 | 3.0e-7 |
| largest \|θ_PIL − θ_ref\| [°] | 0.25 | 0.59 |
| round (MATLAB round trip) mean / p99 / longest [ms] | 0.88 / 1.20 / 5.3 | 0.85 / 0.99 / 65 |
| step on the board mean / longest [µs] | 3.46 / 9.40 | 3.48 / 9.27 |
| lost samples | 0 | 0 |

Zero CRC errors, sequence skips and junk bytes in the board counters. ~9 s per scenario (8 s simulated).

**Interpretation.**
- The board's C++ controller makes the same decisions as MATLAB's in closed loop. The u
  difference is at the level of float rounding (the same as the open-loop result in step 4). The
  `yokOrta` probing tie from step 4 did not appear in this run.
- The θ_PIL − θ_ref difference (at most 0.59°, without friction, "impulse" j17–19) is transient
  during the disturbance: while the arm is in the gap, a difference of 1e-7 N m shifts the moment
  of contact by one or two samples. The error over the last 1 s is the same on both sides within
  0.001°. In one scenario (with friction, j20) the number of probes is 1 in PIL and 2 in the
  reference; the result is still the same.
- **Windows/USB stall:** in the first run one reply was delayed by 218 ms. The board had received
  the sample (counters clean); the delay was on the PC side. The 200 ms timeout counted the sample
  as "lost", and the late reply corrupted the next one (the only divergence in that scenario). The
  timeout was raised to 2 s: in a step-locked test the right reaction is to wait. In the final run
  one round took 65 ms, harmless. Since the real-time loop (step 6) will run on the board, these
  stalls do not carry over there; but a real-time command stream from the PC will never be reliable.

Next: step 6 on the ESP32 track (real-time twin on the board); on the research track 5b (drifting
F_c) + the 180° experiment protocol. The site's Status line once 5b is done (5a + 5b + ESP32 together).

## Step 6: real-time twin on the board (2026-11-07)

The plant twin also runs on the board, in the same 1 kHz task as the controller. MATLAB leaves
the loop: it only sets up (`T_KTL_BASLAT` + `T_IKIZ_BASLAT`), waits 8 s and reads the log. A
rehearsal of the timing budget on the real hardware. Software analogy: PIL was an integration
test (send each request one by one, wait for the reply). This step is a load test where the
system runs on its own clock and hands over its log at the end.

### Numerical decision: float + state relative to the target (preliminary measurement, `firmware/twin_benchmark/`, 18502f6)

1 ms = 10 RK4 substeps = 40 f() evaluations. Setup D, target 170°, motor-side PD.

| version | time per ms | deviation from double after 8 s |
|---|---:|---:|
| double, absolute state | 2.1 ms (over budget) | (reference) |
| float, absolute state | ~210 µs | 2e-3 rad: unusable |
| **float, difference state** | ~210 µs (without friction ~104) | **9e-7 rad** |

The ESP32's FPU is single precision only: double is done in software (sin 9.3 µs, tanh 18.6 µs).
An absolute angle (≈ 3.14 rad) is held in float with a step of 2.4e-7 rad. The RK4 increments
are ~1e-7 rad, so at every step the rounding is as large as the increment itself. When the state
is kept as a difference from the target (eφ = φ − θ_ref, eθ = θ − θ_ref, ~0.02 rad) the step
drops to 2e-9 rad. sin θ = s0·cos eθ + c0·sin eθ (s0, c0 from double in baslat). The plant
counterpart of the "angles as differences" rule in the controller (Step 4).

### Code
- `firmware/src/twin.h/.cpp` (plain C++, like control.h): `olc()` produces the control sample's
  measurement (push φ into the delay ring → AS5600: delay gM, noise nM, floor quantisation →
  INA228: average of the oldest tP substeps of the applied torque, delay tG, noise tGur);
  `ilerle(u)` runs the remaining substeps (current loop ua at every substep, push into tBuf, RK4).
  The order matches `arm_sim.m` exactly. The on/off limits of the disturbance are converted in
  baslat to substep indices with MATLAB's double comparison (separately for RK4's three time
  points). No division (inverses in baslat). The hot path is in IRAM (`KONTROL_HIZLI`). The noise
  comes from the board's own RNG (xorshift32 + Box–Muller).
- `main.cpp`: twin mode in the 1 kHz task `olc → Kontrolcu::adim → ilerle`. The communication task
  (core 0) sets up the twin with baslat, and the control task copies it at the start of logging
  (the rtHazir pattern from Step 4). The twin stops when logging ends.
- Log: 8000 samples × (eθ, δ, u: float; s^ + ykF: 1 byte) = 104 kB. Free heap is 330 kB but the
  largest block is ~110 kB, so there is a separate array per field (32+32+32+8 kB). The step time
  goes into the existing timing log (`Kayit`, 80 kB).
- Protocol: `T_IKIZ_BASLAT` 0x22 (uint32 sample count + `ikiz::Ayar` 180 B → `Durum`),
  `T_IKIZ_OKU` 0x23 (18 × 13 B per packet). MATLAB: `twin_config_pack.m`,
  `esp32_twin_read.m`, `twin_verify.m`.
- `twin_verify.m`: the 42 scenarios from pil.m × with/without friction, the same setup (INA228
  baseline, speed = w^). The reference is a MATLAB-only run of the same scenario (n = 1, double).
  B13 is rebuilt from the board's s^/ykF/θ log. The construction was tested on the reference
  against `out.yokKol`: difference 0.

### Result: noise-free (nM = 0), one-to-one comparison (log `twin_verify_log.txt`)

| | with friction | without friction |
|---|---:|---:|
| H7 board / reference | 42/42 / 42/42 | 42/42 / 42/42 |
| worst \|e\| board / ref [°] | 0.177 / 0.176 | 0.002 / 0.002 |
| B13 max board / ref [°] | 0.324 / 0.324 | 0.299 / 0.295 |
| discrete decisions identical over 8000 samples | 15/42 | 20/42 |
| largest \|θ_board − θ_ref\| / at the end [°] | 0.080 / 9.6e-4 | 0.196 / 1.7e-4 |
| 1 kHz step mean / p99 / longest [µs] | 186.5 / 202.6 / 581.0 | 80.7 / 82.2 / 118.1 |
| period deviation max [µs] / missed interrupts | 2.0 / 0 | 2.8 / 0 |

**Interpretation.**
- All outcome criteria are the same (H7, B12, B13 within ~0.01°, error over the last 1 s within 0.001°).
- The discrete decisions diverge at some point in more than half of the scenarios. The source is
  the float vs double difference, not a model error. At j = 1, |u_board − u_ref| stays ≤ 2e-8 N m
  (float rounding) for the first 186 samples, and the θ difference is below the resolution of the
  single-precision log. At sample 187 it jumps to 3.8e-3 N m in a single step: one motor count
  (qM = 5.1e-5 rad) falls on different sides of the `floor` boundary on the two sides, and the
  observer amplifies this one count to KV·Ts·l2·qM ≈ 4e-3 N m. After that the probing phase
  transitions shift by 1 sample: |du| = 0.24 N m = 2·yokA (the push direction is reversed for one
  sample). In PIL (Step 5) the plant was the same double twin, so these flips never happened
  (84/84 identical).
- Timing: twin + controller take 19 % of the budget (with friction; tanhf + expf in every f()),
  8 % without friction. The first round is ~580 µs (libm in flash, cold cache), then p99 ≤ 203 µs.
  0 missed interrupts over 168 × 8000 rounds. There is room for the real sensor drivers (I2C
  ~100–200 µs). If needed, writing tanhf in terms of expf saves ~40 µs (preliminary measurement).

### Result: with noise (nM = the pil.m value, the board's RNG), statistical (log `twin_noise_log.txt`)

| | with friction | without friction |
|---|---:|---:|
| H7 board / reference | 42/42 / 42/42 | 42/42 / 42/42 |
| worst \|e\| board / ref [°] | 0.178 / 0.177 | 0.002 / 0.002 |
| B13 max board / ref [°] | 0.325 / 0.324 | 0.301 / 0.296 |
| largest \|θ_board − θ_ref\| / at the end [°] | 0.34 / 5.8e-3 | 1.73 / 8.5e-4 |
| 1 kHz step mean / p99 / longest [µs] | 188.4 / 203.2 / 696.7 | 82.6 / 86.2 / 122.0 |
| period deviation max [µs] / missed interrupts | 5.4 / 0 | 7.3 / 0 |

Since the noise sequences differ, the discrete decisions diverge from the start (expected). The
criteria are at the same level as the reference. The θ difference (1.7° without friction) is the
difference between two separate noise realisations during the disturbance; at the end it is
within 1e-3°. Box–Muller (logf, sqrtf, sinf/cosf) lengthens the step by ~2 µs.

### Replies stuck on the serial line (found; root cause in the USB / PC path, MATLAB made robust)
What was seen: a reply (or the end of a reply) does not reach the PC before the timeout. As soon
as the PC writes the **next request** it arrives, and since it is taken for the reply to that
request it comes out "corrupt". Software analogy: an old message in a message queue that is only
delivered when a new message arrives behind it.
- First full run (TX buffer 0): in a 66 kB bulk log read, **exactly 384 bytes** were missing 5
  times. The same 384 B with 16 kB chunks too (= 3 × the 128 B UART TX FIFO). So it is not a PC
  buffer overflow. The missing bytes do not arrive on their own within 6 s; they arrive when the
  next request is written.
- Board: `Serial.setTxBufferSize(4096)`. After that no stall was seen in bulk reads over 168
  scenarios, but with small replies (32/48 B) the whole reply stalled 4 times. Writing a single
  0x00 to the board (a "nudge", verified with `copBayt`: the board received the byte) did NOT
  release the stuck reply; a full request does.
- Experiment showing that the board side is clean (`tani4`, a query coinciding with the end of
  logging; stalls 0, 2, 0 times in 3 runs; rare and clustered): the board processed every request
  MATLAB sent (`paketOk` = sent), and after every reply `uart_wait_tx_done` reports that TX has
  drained. The new `Istat.txDurtme` counter (turns the TX interrupt on by hand if TX does not
  drain) is always 0. So the byte left the board's UART; the stall is in the CP2102 bridge, USB
  or the Windows driver / .NET read layer. Pinpointing it would need a USB capture; that is not
  this step's job.
- Robustness on the MATLAB side: `esp32_sync` (send an ECHO with a unique payload, discard
  everything that arrives until its own echo is seen; if the echo also gets stuck, a new echo
  pushes it out). `twin_verify` runs every request through `dene()`: error → sync → retry only
  that request. Bulk reads in chunks of ≤ 2000 samples. If the start reply is lost, it finds out
  from the status (if the run has started, it continues). So an 8 s run is never restarted from
  scratch. In the last two full runs (168 scenarios, ~1860 requests): 2 stuck replies + 1 corrupt
  bulk packet, all recovered by the sync; `txDurtme` 0, CRC / sequence errors 0 in the board counters.
- The "448 B loss seen once" in Step 3 is most likely the same event.
- What it means for the real hardware: the control loop is closed on the board, so it is not
  affected. Telemetry to the PC and commands from the PC, however, must always be protected with a
  timeout + sync (another face of the Step 5 conclusion "a real-time command stream from the PC
  will not be reliable").

Next: step 7 on the ESP32 track (sensor/driver code, when the parts arrive); on the research track
5b (drifting F_c) + the 180° experiment protocol. The site's Status line once 5b is done.

## Addendum (2026-11-21): PIL packet with a time-varying reference

`T_KTL_ADIM_REF` (0x24): payload double reference [rad] + `kontrol::Girdi` (18 B), reply `kontrol::Cikti` (20 B).
The board first runs `Kontrolcu::hedefAyarla(thRef)` (target counts/fraction + the gravity term of the offset mglN/KsN sin thRef),
then `adim()`. The probing band stays tied to the last target from `T_KTL_BASLAT` (the same as p.refYol in the twin).
The old packets are unchanged; the first 4 scenarios of the old PIL give 8/8 with the new firmware, |du| <= 3e-7. Used by:
`simulation/7_comparison/pil_b1_path.m` (B1 c/d), results in `notes/simulation_B1_B3.md`.

## Addendum (2026-11-22): θ* search (kontrol::AyarEk)

The `T_KTL_BASLAT` payload is now 180 B (`Ayar`, old behaviour) or 180 + 24 B (`Ayar` + `AyarEk`: tyBas, tyHiz,
tyMaks, tyF, tyArama). If the extension is present, the board runs the twin's `p.thYildiz` + `p.tyArama` rule: while the
reference is still, if s^ changes twice within ~2 s, the target is shifted at tyHiz (at most tyMaks); `hedefAyarla()`
signals a reference change (the shift is reset). `ctl_config_pack.m` appends the extension itself if p.tyArama is on. The old PIL (pil.m)
gives 84/84 with the new firmware, board–shadow decisions identical, |du| <= 3.6e-7 (no regression). Used by:
`simulation/7_comparison/gaps/pil_gaps.m`, results in `notes/simulation_B1_B3.md` "Gaps".
