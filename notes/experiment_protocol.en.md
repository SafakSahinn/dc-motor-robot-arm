# Experiment protocol: system identification and oscillation boundary (hardware)

**English** · [Türkçe](experiment_protocol.md)

This document turns the identification methods tested in the digital twin (`simulation/simulink/`, README item 4.3) into an ordered list of experiments to run on the hardware. The method, simulated accuracy and rationale of each experiment are in the README; this file only says **what to do, with which settings, and when a recording counts as valid**. The analysis scripts are the same as in the simulation; only the input changes, from simulation output to a firmware recording (`measurement_read` → `K` format).

The numbers are the simulated values of setup D (J_M = J_L = 0.0036 kg·m², K_s = 10 N·m/rad, 2r = 3°, mgl = 0.24 N·m). They will differ on the hardware, so the "expected" columns are only a rough sanity check.

## 0. Common settings

| Item | Setting | Reason |
|---|---|---|
| Loop and logging | 1 kHz, logging **without decimation** (every sample): t, θ_L (arm AS5600 raw, I²C-1), φ (AS5600 on the motor's rear shaft, with turn counting; 0.0029° on the arm side), Hall count (cross-check), v̂, u, V (from the PWM duty cycle), i | In 4.3 a 5 ms log corrupted K_m and J_M by 4–13 % (README 4.2 correction) |
| Speed estimation | **Observer** (two-line Euler update), the same in every experiment | The boundary depends on the estimator (README side question: difference +0.05–0.10, period −0.15). The period method is not used |
| Controller | P–PI (k_p = r_gs²·K_s/K_V, K_V, K_I the same as in simulation) | r_gs axis as defined by Ghaffari |
| Driver mode | **Mode 1 (voltage), in every experiment** | No fast current loop is needed: identification is just as accurate in mode 1 (README 4.3, 4e). Current is only logged |
| Metadata | Firmware version, gains, mode, estimator, temperatures, tip mass | The simulation is set up identically |

**Note (6 November 2026):** φ is now read from the AS5600 on the motor's rear shaft (previously the Hall encoder, 0.27° on the arm side). The twin accuracies of D1–D5 were found with Hall quantisation; with a finer φ they are expected to be the same or better, but they were not rerun in the twin. The face estimator experiments around 180° are D7, in §5 (8 November 2026).

## 1. Order of experiments

Ordered by dependency: each experiment uses the results of the earlier ones. D1–D2 with the arm removed, D3–D4 with the arm mounted, D5 with the motor locked, D6 is the main experiment.

| # | Setup | What is done | Duration × repeats | Output | Accuracy in simulation | Script |
|---|---|---|---|---|---|---|
| D0 | Calibration | Items 1–3, 8 and 11 of `architecture.en.md` §5: Hall encoder direction and counts/turn, turn counting of the motor AS5600 (no slip relative to Hall) and its within-turn linearity table, configuration of both AS5600s (SF = 11, FTH and HYST off), current measurement calibration, loop timing (both I²C buses together), current (torque) limit | — | Sensor scales, I_limit | — | — |
| D1 | Arm removed | Mode 1, open loop, voltage sine 0.25 Hz (equivalent to u = 0.4 N·m, ≈ 9.8 V amplitude) | 9 s × 3 | K_m, R_a, J_M, b_M, F_c | K_m 0.05 %, J_M 0.5 %, b_M 1.4 %, F_c 1 % | `km_estimate.m`, `ident_JM.m` |
| D2 | Arm removed | Mode 1, open loop, torque sine equivalent to 0.1 N·m (V = R_a·u/K_m), 0.02 Hz | 36 s × 3 | F_s | 1–2.5 % | `ident_Fs.m` |
| D3 | Arm mounted | The arm starts at rest at 90°. P–PI r_gs 0.8, mode 1, sine on the reference 90° ± 70°, 0.05 Hz | 21 s × 5 | K_s, mgl, AS5600 zero θ₀ | K_s 0.5–1 %, mgl 0.1 %, θ₀ 0.05° | `ident_Ks.m`, `ident_mgl.m` |
| D4 | Arm mounted | The arm starts hanging at 0°. P–PI **r_gs 0.5**, mode 1, sine on the reference 0° ± 60°, 0.05 Hz | 21 s × 5 | r (half backlash width) | 0.2 % | `ident_r.m` |
| D5 | Motor gear **locked** | The controller brings the arm to 90°, the motor gear is pinned to the frame, the motor is switched off. A light downward tap on the arm; θ_L for 0.6 s after the tap | 10 taps | c_s, J_L | c_s 3.5 %, J_L 0.5 % | `ident_cs.m` (lock) |
| D6 | Arm mounted, main experiment | Angle × r_gs sweep, 3 initial deviations at each point (0.2 / 1 / 5°), mode 1 | See §3 | Critical r_gs(θ₀) | — | `architecture.en.md` §4.2 sweep script |
| D7 | Arm mounted, 179–181° | Face estimator: 42 scenarios × 3 repeats + passive comparison | See §5 | H7, B12, B13 | 42/42 in the twin | `twin_verify.m` criteria |

Identification total (D1–D5): ≈ 30 minutes of recording, setup excluded.

## 2. Validity criterion of each experiment

A recording that does not meet its criterion is discarded and repeated.

- **D1:** at least 50 windows (100 ms) with |φ̇| > 2 rad/s per window. The J_M difference between two repeats must not exceed 2 %.
- **D2:** at least one breakaway in each direction (two counts ≤ 50 ms apart). The F_s difference between repeats must not exceed 3 %. Isolated counts before breakaway (creep) should be fewer on the real gear than in simulation; if there are many, the detection window is reviewed.
- **D3:** the gear must stay on the same face throughout the sweep. Check: δ_m = φ − θ_L against mean(τ_g) is a single straight line. The up and down sweeps are fitted separately and averaged (the direction-dependent error has opposite signs).
- **D4:** while |θ| > 10°, δ_m − τ_g/K_s must sit in two separate horizontal clusters (the two gear faces). Samples between the clusters (wrong face) mean the gear is rattling: lower r_gs. In simulation with r_gs 0.8, 7 % of the samples were on the wrong face and the r error was 1.4–5 %.
- **D5:**
  - θ_L peak to peak ≤ 25 AS5600 counts (the gear must not leave contact, ±mgl/K_s = ±1.4°).
  - The envelope must be exponential. If it decays linearly, there is Coulomb friction in the arm bearing and the c_s formula is invalid (not tested in simulation).
  - Is the lock rigid? J_L = K_s/ω_n² (K_s from D3) assumes that the locking pin and the shaft do not flex. If the pin flexes, the spring becomes "gear + pin" in series, ω_n drops and J_L comes out too large. So J_L is compared with an independent estimate from geometry (scale + CAD). If they differ by more than 5 %, J_L is taken from geometry.
  - c_s is also computed in a way that does not depend on stiffness: c_s + b_L = 2σ·J_L (σ is the envelope exponent of the damped sine fit). If the lock is rigid, this equals 2√(K_s·J_L)·ζ.
- **D6:** class (`classify_regime`, last 5 s) and amplitude at every point; boundary definition as in simulation (class ≥ 3 and A > 0.5°, for any initial deviation).

## 3. Main experiment (D6) and comparison

1. The twin is set up with the results of D1–D5 (measured values in place of the "identified" set in `ident_verify.m`).
2. The twin predicts the critical r_gs at every angle of D6. In simulation this prediction missed the true boundary by at most one sweep step (0.05).
3. On the hardware the sweep is done within ±0.15 of the predicted boundary, in steps of 0.05 (shortens the sweep).
4. Criterion: predicted − measured boundary. On the same data the Ghaffari (gravity-free) prediction and the proposed DF prediction are also compared (`architecture.en.md` §4.4).
5. **A single run near the boundary cannot be trusted.** In simulation, just above the boundary (r_gs 1.45) the amplitude differed by 20 %; in one set a 1° initial deviation died out while another oscillated. Three initial deviations at every point are mandatory.

## 4. Open points to close before the hardware

1. ~~Mode 3 current loop (D2–D5).~~ **Closed (2026-11-02).** Mode 3 in the simulation (10 kHz, IPROPI → ADC) had no hardware counterpart. D2–D5 were rerun in simulation with mode 1: K_s 0.5–1 %, r 0.2 %, c_s unchanged, F_s 1–2.5 % (README 4.3, 4e). No fast current loop is needed.
2. ~~**Current measurement.**~~ **Closed (2026-11-06).** An INA228 measurement model was added to the twin (`current_noise.m`, framing work item 5a): a 0.54 ms window, 0.1 ms delay and noise ≤ 0.02 N·m (≈ 20× the expected value) do not change the result. The current zero is taken before every experiment (an offset of ±0.02 N·m breaks it).
3. ~~**Speed estimation.**~~ **Closed (2026-11-06).** The observer speed (w^) gave the same result as the ideal speed in 42 scenarios in the twin (`speed_observer.m`); it was written into the firmware as `HIZ_GOZLEMCI` and verified on the board to match the twin exactly (`notes/esp32.en.md` steps 4–6).
4. **Locking part for D5.** A pin or clamp that fixes the motor gear to the frame must be added to the materials and the mechanical design. The lock must hold the motor gear tightly enough that it cannot turn, without loading the arm. **Proposal (awaiting approval):** a radial hole in the motor-side hub of the coupling; an M3 pin through a printed holder attached to the frame. The arm side stays free.
5. **Position of the mechanical stop.** `architecture.en.md` §3 says "below 0° and above 180°"; since D7 works at 179–181°, the stop cannot be exactly at 180°. **Proposal (awaiting approval):** stops at −15° and 195°, software limits at −5° and 190°.
6. ~~**Face estimator in mode 1.**~~ **Tested and decided (2026-11-08).** The motor's electrical side was added to the twin (`p.motorElk`; verified against Simscape `sm_motor_model`). 42 scenarios in mode 1 (framing work item 5c): 42/42 under nominal conditions and with INA228 error, also 42/42 with winding heating (R_a ×1.25). Summed over the realistic model-error corners it is 6 scenarios short of torque input (320 / 326 / 336). The loss comes from back-EMF damping: mode 2, i.e. back-EMF compensation with the observer's ŵ (V = R̂_a·u/K̂_m + K̂_m·ŵ), recovers it. **Decision (2026-11-08, approved):** D7 is run in mode 1 (the same drive as D1–D6). When the driver code is written, a mode 2 (ŵ) option is added to the firmware (K̂_m·ŵ added to V; today the control layer only outputs the torque command u). If the wrong face is seen at 179/181°, D7 is repeated in mode 2. There is no mode 3 option (item 1).

## 5. D7: face estimator around 180° (hardware test of Contribution 1)

The hardware counterpart of the 42 scenarios in the twin (`framing.en.md` work items 3 and 5). Done after D1–D6, because the estimator and the offset table use r, K_s, mgl, F_c and J_M measured by D1–D4.

### 5.1 Settings

| Item | Setting | Reason |
|---|---|---|
| Control | Motor-side P–PI (r_gs 0.5) + offset table φ_ref = θ + s^·r + mgl·sin θ / K_s, offset ramped over 0.5 s on a face change | Setup in the twin (work item 3) |
| Estimator | Event + probing, board parameters identical to the twin: observer 40 Hz, `tauEsik` 0.015, `yokA` 0.12, `yokEsik` 0.04, `yokOrta` 0.6, `vDurF` 10 Hz, probing band ±1° | Tuned estimator (work item 3, 1 kHz tuning) |
| Known values | r, K_s, mgl, J_M: measured in D1–D4. **F̂_c = 0.9 × measured F_c**, F̂_s as measured | Overestimating F̂_c breaks probing, underestimating it is harmless (work items 4–5b) |
| Target shift | Requests for exactly 180° are shifted to 179.5° / 180.5° depending on the side the arm comes from | User decision (a), H7 definition |
| Current | INA228 zero before every run (0.5 s average with the motor off) | An offset of ±0.02 N·m breaks it (work item 5a) |
| Warm-up | 5 min warm-up motion before starting the runs; TMP117 motor housing temperature in every run's metadata | F_c drifts with temperature; the drift alone is safe, but combined with model errors the margin narrows (work item 5b) |
| Driver mode | Mode 1 (voltage) from §0; fallback mode 2 (back-EMF compensation with the observer's ŵ) | Mode 1 gives 42/42 under nominal conditions; only at the large model-error corners does back-EMF damping lose a few scenarios, and mode 2 recovers them (framing 5c, §4/6; approved 2026-11-08) |

### 5.2 Scenarios

7 requests (179; 179.25; 179.75; 180; 180.25; 180.75; 181°) × 2 approach directions × 3 disturbances = 42 scenarios. Each run lasts 8 s.

- **Approach direction:** the controller first stops the arm 1.1° below (from below) or above (from above) the request, waits 2 s, then the request is applied as a step. Same as the `p.adim = ±1.1°` start in the twin.
- **Disturbance 1, none:** the step only.
- **Disturbance 2, impulse:** 3 s after the step, a known tap on the arm in the direction away from 180°. The impulse in the twin is 0.05 N·m for 20 ms (half a period of a 25 Hz sine), i.e. an angular impulse of ≈ 0.6 mN·m·s. **Proposal (awaiting approval):** a small pendulum striker hanging on a string at the arm tip (e.g. a 5 g ball) is released from a known angle; the impulse is computed from m·v·ℓ, and in the first trials the release angle is adjusted so that the peak deviation seen by the arm AS5600 matches the twin. A hand tap is not repeatable, so it is not used. The moment of impact is marked in the log from the jump in motor current.
- **Disturbance 3, wrong initial face:** nothing mechanical is needed; the estimator's initial s^ is given to the firmware wrong (−s₀). Same as `p.yuz0 = −s₀` in the twin.

### 5.3 Logging and criteria

Logged in addition to the fields in §0: s^, the ramped face in the offset, probing phase, w^ and d^ (observer). All of them are already in the board's `Cikti` packet (`firmware/src/control.h`). The event decision is not a separate field: a sample where s^ changes outside probing (phase 0) is an event.

| Criterion | Definition | Measured by | Measurement resolution |
|---|---|---|---|
| H7 | Mean arm error over the last 1 s ≤ 0.5°, maximum ≤ 1°, B12 satisfied | Arm AS5600 (I²C-1), θ₀ from D3 | 0.088° (0.5° ≈ 6 counts) |
| B12 | The face the gear rests on during the last 1 s is correct: the sign of δ = φ − θ_L, while \|δ\| ≥ r | φ motor AS5600, θ_L arm AS5600 | ≈ 0.09° in δ (sufficient relative to r ≈ 1.5°) |
| B13 | Arm motion ≤ 0.5° during probing and the following 0.3 s (in scenarios without impulse) | Arm AS5600 | 0.088°; at most 0.43° was found in the twin, so the margin is small: evaluated together with AS5600 noise |

### 5.4 Repeats and comparison

- Each scenario 3 repeats: 126 runs × (8 s + ≈ 5 s preparation) ≈ 30 min. The 42 runs with impulse are triggered by hand.
- **Success:** the twin gives 42/42; on the hardware the target is 42/42 in every repeat. A scenario that fails is rerun in the twin built with the D1–D5 values, with the same seed, and the two recordings are put side by side: does the difference come from the model or from the hardware?
- **Comparison row (evidence for Contribution 1):** the same 42 scenarios are also run with the passive estimator (sign(u) at rest). In the twin with friction it gives 20/42; if it is also clearly worse on the hardware, that shows event + probing is necessary.
- **Drift test:** D1 is briefly repeated (1 repeat) at the start and at the end of the 126 runs; the drift of F_c within the session is measured and compared with the safe range of work item 5b.
