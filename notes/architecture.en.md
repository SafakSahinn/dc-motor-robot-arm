# Hardware and software plan (draft)

**English** · [Türkçe](architecture.md)

Stage 2 of the working notes. Derived from the framing (`framing.en.md`). The "Reason" columns say which research need each component comes from. Details of the part choices are in `../donanim/tasarim_kararlari.md`; models, quantities and prices in stage 3 (bills of materials).

## 1. What the framing asks of the hardware

| Research need | Hardware and software counterpart |
|---|---|
| Measure the boundary in the θ₀ × gain plane (B1, B2) | Absolute arm angle sensor; gain changed in software; automatic sweep script |
| Show that the oscillation comes from backlash (θ_d) | Two sensors: motor encoder and arm angle; θ_d = θ_M − θ_L (θ_M is the motor angle referred to the arm side, i.e. rotor angle / N) |
| Three different setups (B4) | Interchangeable tip mass; coupling with adjustable backlash (0 / 1.5 / 3 / 5°; 0° to measure the motor's own backlash) |
| One-to-one comparison with Ghaffari (B1) | Two controllers selectable in software: PID and Ghaffari's P–PI structure |
| Source separation (L, B5) | Adjustable friction shoe; artificial quantisation in software (dropping bits) |
| Balancing (H, B7) | Extension of the arm to the other side of the shaft and a counterweight |
| Repeatability and uncertainty (B6) | Logging of motor current and temperature; logging of loop timing; starting at the same motor temperature |
| Model parameters | System identification experiments: R, k_t, J_M, b, F_C, K_s, 2r, dead zone |

## 2. System architecture (hardware and signals)

![Hardware and signal block diagram](../assets/architecture_hardware.svg)

**Components and their rationale**

| Block | Choice (balanced list) | Role | Reason |
|---|---|---|---|
| Motor | JGB37-520 12 V 1:30 with encoder | Drive; its gearbox is one source of backlash | The simulation was done with this class; because of the torque limit ω_c ≈ 30–45 rad/s (`simulation/motor_jgb37.m`) |
| Driver | DRV8874 | Turns PWM into motor voltage; hardware current limit | Stall current (2.3 A) is above the TB6612's limit; the current limit protects the motor in the oscillation experiments |
| Supply | Mean Well 12 V 3 A | Motor power | Low ripple; the ripple of a cheap adapter goes straight into torque |
| Control unit | ESP32-DevKitC | Control loop, sensor reading, data streaming | Hardware encoder counter, 20 kHz PWM, single-precision FPU; enough for 1 kHz |
| Motor-side measurement | **AS5600 at the motor's rear shaft end** (diametric magnet, filter SF = 11, I²C-0) + the motor's Hall encoder (quadrature, PCNT) | θ_M: the only position the controller and the face estimator see. AS5600 12 bit × N = 30 → 0.0029° on the arm side; multi-turn counting in software. The Hall encoder (0.27°) stays on the same shaft: cross-check of the turn count and backup | The face estimator needs the motor-side position measured to ≈ 0.02° or finer; the 0.27° Hall encoder does not meet that (`framing.en.md`, work item 3). Differentiating the arm speed destabilises the loop (simulation) |
| Arm-side measurement | Second AS5600 at the end of the arm shaft + diametric magnet, filter SF = 11, **I²C-1** | θ_L (absolute); **validation and reference only**, it does not enter the final controller. Both AS5600s have the same address (0x36), so they are on separate buses; 400 kHz is enough for the validation sensor. In the twin and in the experiment it measures θ_d and gives the upper bound for compensation (`framing.en.md`, sensor decision) | Absolute angle: θ₀ is found again in every experiment. The default filter gives 2.2 ms delay; with SF = 11 it is 0.286 ms |
| Current | INA228 (I²C-0) | Torque estimate (k_t·i); monitoring heating and saturation | Current RMS is the limiting factor in the oscillation experiments |
| Temperature | TMP117 × 2 (separate bus I²C-1, 400 kHz) | Winding resistance and friction depend on temperature | Repeatability (B6). TMP117 supports at most 400 kHz, so it is not on the fast bus |
| Mechanics | Adjustable coupling, Ø8 steel shaft, 2 × 608 bearings, frame, arm, weights, friction shoe | Knobs for backlash, gravity and friction | The framing's three independent knobs: 2r, mgℓ, F_C |

**Total backlash** = the motor's own gear backlash + coupling backlash. The motor backlash is measured during system identification with the 0° (backlash-free) coupling part; the other coupling settings add to it. A cheap gearbox may have 1–3° of backlash of its own. In that case the smallest total backlash is limited by the motor's, and the setups are reported as "motor + 1.5 / 3 / 5°".

### Electrical connections and safety

- **Common ground:** the adapter's negative terminal, DRV8874 GND and ESP32 GND meet at a single point. The USB ground also connects to this point through the computer; to avoid a ground loop the wires are kept short and star-connected.
- **Encoder supply:** the Hall encoder is powered from 3.3 V so that its outputs go straight into the ESP32. If it does not work at 3.3 V, it is powered from 5 V and a level shifter is added to the outputs. This will be confirmed from the datasheet or by measurement.
- **I²C buses:** I²C-0 (motor AS5600 0x36, INA228 0x40) at 1 MHz; I²C-1 (arm AS5600 0x36, TMP117 0x48 / 0x49) at 400 kHz. Since the AS5600's address is fixed, the two sensors are on separate buses; no multiplexer or AS5600L is needed. The pull-up resistors on the Adafruit boards are checked separately on the two buses; on the fast bus the wiring is kept short.
- **Motor supply:** an additional electrolytic capacitor at the DRV8874's VM input, as the board recommends. The current limit is set to ≈ 2 A with the board's resistor.
- **Emergency stop:** a switch on the 12 V line that can be cut by hand (independent of software). Software side: current, angle and temperature limits, and stopping the motor when communication is lost.
- **Pin plan** will be drawn up in stage 5 (hardware preparation).

## 3. Mechanical structure

```
  side view (the arm rotates in a vertical plane)

   AS5600 ⟵ [magnet]┄[Hall disc]┄[motor + 1:30 gear]──(coupling: tongue + slot, 0/1.5/3/5°)──[shaft Ø8]══(bearing)═══(bearing)══[magnet] ⟶ AS5600
                                                                                             │
                                                                                     [friction disc + felt shoe, screw-adjusted]
                                                                                             │
                                                                          counterweight ◄────┼────► arm 15 cm ──► tip mass (0/20/50 g)
```

- **Coupling:** from the motor shaft (6 mm D) to the arm shaft (Ø8). The angular gap between tongue and slot is 0 / 1.5 / 3 / 5°, set with interchangeable 3D-printed parts.
- **Arm shaft:** supported in the frame by two 608 bearings. It separates the arm load from the motor shaft, so the motor's own bearings do not carry a bending load.
- **AS5600 (arm, validation):** at the end of the arm shaft, axially aligned with the magnet. Calibration: at a few angles against the motor-side AS5600 (with the backlash held pressed in one direction).
- **AS5600 (motor, control):** at the motor's rear shaft end. A Ø6 diametric magnet is centred on the shaft axis ≈ 5 mm back, on a printed extension fitted to the hub of the Hall encoder's multipole ring magnet; the sensor board sits in a holder attached to the motor's rear cover (air gap 0.5–3 mm). Reason for the extension: since the ring magnet's pole pitch is ≈ 3 mm, its field dies out quickly along the axis (to roughly a few thousandths at 5 mm; calculated, not verified), so it does not disturb the AS5600. Whether the diametric magnet affects the Hall sensors is checked during assembly with counts/turn. If it does, the Hall disc is removed; since the Hall encoder is only a backup, the method is not affected (the cross-check of the turn count is lost, the wrap-around in software still works). Access to the rear shaft and the size of the Hall disc hub will be measured when the motor arrives; the holder will be drawn accordingly.
- **Arm:** aluminium flat bar; a threaded weight slot at the tip, a counterweight slot on the other side of the shaft (H).
- **Friction shoe:** a disc fixed to the shaft and a felt shoe pressed onto it with a screw. Adds friction independent of angle (scenario L).
- **Safety:** a mechanical stop that prevents going below 0° and above 180°; angle limit in software.
- **No unwanted backlash:** the measured backlash must come only from the motor gear and the coupling. The arm–shaft joint uses a clamping hub or two set screws bearing on a flat. The magnet is glued to the shaft. The motor side of the coupling fits the D-section shaft without play. Any extra backlash shows up in the measurement at the coupling's 0° setting.
- **Axis alignment:** the motor shaft and the arm shaft must be coaxial. Misalignment causes binding in the coupling and friction that varies with angle. An alignable mounting bracket is used for the motor.
- **Rigidity:** the first resonance of the frame and the arm must be well above the expected oscillation frequencies (≈ 5–20 Hz) (target ≥ 100 Hz). Otherwise frame vibration mixes into the backlash oscillation. The frame is made from aluminium profile or thick plate. The resonance is checked after assembly with an impact test (logging the AS5600 and motor current).

## 4. Software architecture

![Software and data flow diagram](../assets/architecture_software.svg)

### 4.1 Firmware (ESP32)

| Task | Detail |
|---|---|
| Loop | 1 kHz, from a hardware timer. Control is pinned to one core, Wi-Fi off. Loop time and latency are written into every packet. |
| Reading | Hall encoder: PCNT (glitch filter on; 16-bit counter overflow tracked in software). Motor AS5600: I²C-0 1 MHz, every loop (≈ 50 µs); arm AS5600: I²C-1 400 kHz, every loop (≈ 120 µs; with the ESP32's second I²C controller, without blocking the control path). On both, SF = 11, FTH off and HYST off are written at start-up and verified by reading back; the RAW ANGLE is read (hysteresis acts like a dead zone in the sensor and blinds the face estimator). **Multi-turn counting (motor):** in every loop Δ = raw − previous is wrapped into [−2048, 2048) and the turn counter is updated. This requires the motor to turn less than half a turn between two readings: top speed 333 rpm × 30 ≈ 167 rev/s → 0.17 rev/sample at 1 kHz (a factor of 3 margin). On a read error or a skipped sample the turn count is rebuilt from the Hall count (Hall gives 44 counts per motor turn, so there is no turn ambiguity). INA228: I²C-0, conversion time and averaging set for 1 kHz, every loop or 500 Hz. TMP117: I²C-1 400 kHz, 10 Hz. |
| Estimation | θ_M (from the motor AS5600, referred to the arm side), θ_L, ω_M, θ_d = θ_M − θ_L; face estimator (torque observer, event + probing, settings from the twin: `framing.en.md` work item 3, "AS5600 on the motor shaft" addendum). **Note (6 November 2026):** the speed estimation discussion below was for the 0.27° Hall encoder; with the motor AS5600 one count is 0.0029° on the arm side and the step of the successive difference is ≈ 0.05 rad/s. **Speed estimation is critical:** since one encoder count is 0.27° on the arm side, the successive difference method at 1 kHz gives steps of 4.7 rad/s. The speeds during oscillation are of order ≈ 1 rad/s, i.e. below one step. First method: successive difference + 50 Hz first-order filter (the same as the simulation's realistic model; the filter adds ≈ 3 ms delay). Second method: measuring the time between encoder edges with a hardware timer (the ESP32 MCPWM capture unit); much better at low speed. Whichever method is chosen is kept fixed, written into every log and entered into the simulation model as is, because the boundary is sensitive to this setting. |
| Controller A: PID | u = K_p e + K_i ∫e − K_d ω_M; e = θ₀ − θ_L. Gains from ω_c: K_p = J ω_c², K_d = 1.4 J ω_c, K_i = K_p ω_c / 4 (same as the simulation). Anti-windup: the integral is frozen while the output is saturated. The driver dead zone is not compensated, because compensation changes the oscillation boundary; the dead zone is identified and entered into the model. |
| Controller B: P–PI | Ghaffari 2013 structure: outer position loop (k_p), inner speed loop (k_v, T_i), speed from the motor encoder. For a one-to-one comparison with Ghaffari's r_gs definition. |
| Options | Gravity feedforward on/off; feedback from the arm or the motor angle (ready for extension O); artificial quantisation (L). Note: the feedforward does not change the torque passing through the gear (the gravity load is still carried by the gear), so the natural preload does not disappear; it only takes load off the integral term. So it is kept off in the main experiments and its effect is tested separately. |
| Safety | Software current limit (below the DRV8874's hardware limit), angle limit, motor housing temperature threshold, stopping the motor when communication is lost |
| Commands | θ₀, controller and gains, experiment duration, step amplitude, logging rate, mode |
| Log packet | Timestamp, θ_M (motor AS5600 turns + raw), Hall count, θ_L raw, current, PWM duty cycle, the face estimator's ŝ and probing phase, loop time; temperatures at 10 Hz. ≈ 26 bytes × 1 kHz ≈ 26 kB/s (below 921600 baud ≈ 92 kB/s). |

### 4.2 Experiments and data collection (computer)

The computer side is written in MATLAB (serial communication with `serialport`). The simulation and analysis are already in MATLAB; no separate language is set up.

- **Sweep script:** for each (setup, θ₀, gain, repeat):
  1. Moves the arm to θ₀ − 5°.
  2. Applies the step command.
  3. Records for 10 s.
  4. Lets the motor rest; moves on to the next experiment when the temperature returns to its starting value.

  Since one experiment takes ≈ 15–30 s, 1080 experiments amount to about 5–9 hours of automatic operation; it is split into several sessions.
- **Metadata:** in every file the setup (tip mass, coupling backlash, friction shoe, counterweight), controller, gains, θ₀, temperatures, firmware version.
- **Classification (automatic, last 5 s):** no oscillation or damped / one-sided LC / two-sided LC / unstable or saturated. Criteria: θ_L amplitude, whether θ_d touches the backlash edges, dominant frequency, current saturation. Same definitions as the classes in the simulation.
- **Boundary extraction:** at each θ₀, the gain interval where the class changes → critical gain and uncertainty interval.

### 4.3 Models

| Model | Purpose | Status |
|---|---|---|
| System identification models: motor electrical (R, k_t), mechanical (J_M, b, F_C), gear contact (K_s), backlash (2r), driver dead zone, driver current (torque) limit | Simulation and DF parameters | Experiment recipes in the literature (Yamada 2016, Malik 2009) |
| Numerical simulation: two masses + backlash + gravity + Stribeck friction + quantisation + discrete time + sensor delay (AS5600 filter 0.286 ms and I²C read time) | "Exact" reference; regime separation | Exists (`simulation/`); motor-side AS5600 delay and noise added with `p.gM`, `p.nM` (`face_estimator_as5600.m`); to be updated with identified parameters |
| Ghaffari / symmetric DF | Gravity-free reference prediction (the comparison in B1) | Reproduced in 4a (`simulation/4a_ghaffari/`): full DF and frictionless simulation match exactly; the fit with friction required a torque limit |
| Two-input DF | Proposed prediction | To be derived in 4b |
| Exact piecewise-linear solution (Kollár / Esbrook method) | Reference in the regime where the DF breaks down | If needed |

### 4.4 Control methods

- **Main experiments:** fixed-gain PID and P–PI. The goal is not to improve the controller but to measure and predict the boundary.
- **Reference comparison:** the gravity-free Ghaffari prediction and the proposed prediction on the same data.
- **Extension (once the main contribution holds):** angle-dependent feedback blending (O). The "feedback source" option in the firmware is ready for it.

## 5. Calibration and subsystem tests (summary of stage 5c)

> **Update (2026-11-02):** items 4–7 (backlash, friction, J_M and b, K_s) have been replaced by recipes tested in the digital twin: `experiment_protocol.en.md` (D1–D5, plus c_s, F_s, mgl and J_L). For speed estimation the observer was chosen instead of the two methods in §4.1 (`simulation/simulink/README.md`, speed estimation side question). The list below applies to the calibration items (1–3, 8–11).

1. Verification of Hall encoder direction and counts/turn (1320 on the arm side); direction and turn counting of the motor AS5600 compared with the Hall count (no slip over a few hundred motor turns).
2. The configuration of both AS5600s (SF = 11, FTH and HYST off) is verified by reading back. Linearity of the motor AS5600: with the motor turning at constant speed, the within-turn harmonics of the angle are extracted (the error from magnet misalignment that repeats every turn) and corrected with a table. Zero and linearity of the arm AS5600: at a few angles against the motor AS5600, with the gear held pressed in one direction.
3. INA228 calibration: with a known resistor; cross-check with the DRV8874 CS output.
4. Backlash measurement: the difference between the two edges of θ_d, at a few angles (Yamada 2016 recipe); first the motor's own backlash with the 0° coupling, then each coupling setting.
5. Dead zone and friction: slow ramp and one-way constant-speed experiments.
6. J_M, b: step and free run-down response (arm removed and mounted).
7. K_s: with the arm held pressed, using small torque steps.
8. Loop timing: measurement of jitter and I²C time at 1 kHz.
9. Speed estimation: comparison of the two methods (successive difference + filter, edge timing) at a known constant speed.
10. Frame and arm resonance: impact test; verification that the first resonance is ≥ 100 Hz.
11. Current and torque limit: the DRV8874's hardware current limit and the software limit in the firmware are measured with the INA228 on a locked rotor; torque limit = k_t · I_limit (k_t from the identification in step 1). The same value is used in the simulation and in the DF; the driver setting and the measured limit are written into the experiment logs.

**Why a separate step?** In the reproduction of Ghaffari 2013 (4a, `simulation/4a_ghaffari/tabla_sonuclar.md`), the paper's match between simulation with friction and experiment (2–3 %) was only reached after adding a motor torque limit that the paper never mentions: with an unlimited model the error is 18–20 %, with Tmax ≈ 360 N·m it is 3.9 %; if the limit is too low (≤ 40 N·m) the oscillation disappears completely. So the torque (current) limit directly sets the amplitude and frequency of the limit cycle. In this work the DRV8874's ≈ 2 A limit will play the same role; a default value must not be entered into the model without measuring it.
