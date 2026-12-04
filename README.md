# Sensorless Backlash Contact-Face Estimation for a Geared DC-Motor Robot Arm

**English** · [Türkçe](BENIOKU.md)

When a single-joint arm points straight up (≈ 180°), gravity stops pressing the gear teeth together, so it is no longer clear which face of the gear backlash the arm rests on. This project designs an algorithm that estimates that face **using only the motor current and motor angle, with no sensor on the arm**. In the digital twin it passes all 42 test scenarios (a simple current-sign rule passes 20), and it runs on an ESP32.

<p align="center"><img src="assets/face_estimator.gif" width="720" alt="Arm at 180 degrees: the simple rule picks the wrong face and drifts by 3 degrees, the face estimator stays on target"></p>

<p align="center"><i>The arm at 180°, same conditions for both methods. Red: the simple rule that looks at the sign of the current decides on the wrong face at 4.8 s and drifts by ≈ 3°. Blue: the face estimator stays on target. Deviation is drawn 10× larger.</i></p>

> **Status: completed as a simulation study (October–November 2026).** All results come from the digital twin (MATLAB, Simulink, Simscape) and from processor-in-the-loop runs on an ESP32 board. No physical rig was built and no experiments were run on a real gearbox. What worked, where the method fails and what is left open: [Limitations and open work](#7-limitations-and-open-work).

| | |
|---|---|
| **Website** | [safaksahinn.github.io/dc-motor-robot-arm](https://safaksahinn.github.io/dc-motor-robot-arm/): a longer version of this page with the intermediate results from the working notes |
| **Tools** | MATLAB R2026b, Simulink, Simscape (Multibody, Electrical), ESP32 (C++, PlatformIO) |
| **Try it** | one command: `presentation_demo` (see [Run it yourself](#8-run-it-yourself)) |
| **Language note** | File and folder names and the working notes in `notes/` are in English (Turkish versions alongside as `*.tr.md`); code comments and printed output are in Turkish |

## Contents

1. [Problem](#1-problem)
2. [Background: literature and patents](#2-background-literature-and-patents)
3. [Method](#3-method)
4. [Results](#4-results)
5. [Extended evaluation](#5-extended-evaluation)
6. [Digital twin and embedded implementation](#6-digital-twin-and-embedded-implementation)
7. [Limitations and open work](#7-limitations-and-open-work)
8. [Run it yourself](#8-run-it-yourself)
9. [Repository structure](#9-repository-structure)
- [Appendix: base model](#appendix-base-model) · [References](#references)

---

## 1. Problem

The gearbox between the motor and the arm has ≈ 3° of backlash. When the motor reverses, it turns freely through this gap and the arm does not follow: a **dead-zone** nonlinearity.

Because the arm rotates in a vertical plane, the gravity torque $mg\ell\sin\theta$ keeps pressing the gear against one face. It acts like a natural **preload** (much like the bias that removes crossover distortion in a class-AB amplifier):

- **90° (arm horizontal):** the preload is at its maximum and the contact face is known.
- **180° (arm pointing up):** the preload is zero. The arm may rest on either end of the gap. If the controller assumes the wrong face, the arm settles **≈ 3°** away from its target.

<p align="center"><img src="assets/dead_zone.svg" width="470" alt="Gear transfer characteristic: dead zone and preload"></p>

<p align="center"><i>Transfer characteristic of the gear. Gravity moves the operating point out of the dead zone (90°); at 0° and 180° the operating point sits in the middle of the dead zone.</i></p>

<details>
<summary><b>Effect of backlash in the 3D physical model (animation)</b></summary>

<p align="center"><img src="assets/backlash_oscillation.gif" width="560" alt="Backlash oscillation in the Simscape Multibody model"></p>

<p align="center"><i>Simscape Multibody model with the arm at 90°: if the controller feeds back the arm angle, backlash produces a sustained oscillation (≈ 142 ms period). Closing the loop on the motor side removes this oscillation; what remains is the contact-face ambiguity at 180°, which is the subject of this project.</i></p>
</details>

## 2. Background: literature and patents

About 50 papers were read in full (IEEE Xplore, Web of Science, OpenAlex, Semantic Scholar, arXiv) and about 50 patents were screened (Google Patents, Espacenet; English, Chinese and Japanese queries). Notes on every source: [`literature/reading_notes.md`](literature/reading_notes.md); patent and forward-citation search: [`literature/expansion_2026-11-21.md`](literature/expansion_2026-11-21.md).

<p align="center"><img src="assets/literature_groups.svg" width="660" alt="Four groups in the literature and where this work sits"></p>

| Group | What it does | What is missing |
|---|---|---|
| **1 · Oscillation analysis**: Ghaffari 2013 (TMECH), Kollár–Stépán 2002 (CDC) | Shows that preload prevents oscillation and that backlash causes oscillation in an inverted pendulum (180°) | Describes the problem, does not solve it |
| **2 · Observer-based compensation**: DOB / ESO works (Wang 2024, Horng 2006) | Compensates backlash with a disturbance observer | No gravity |
| **3 · Motor-side measurement**: Gebler–Holtz 1998 (IECON), Ruderman–Iwasaki 2016 (TIE), Giovannitti 2022 (JIM) | Estimates backlash or gear torque from motor signals only, with torque pulses or observers | Does not estimate which face the arm rests on |
| **4 · Steady-state correction**: Neubauer 2015 (Mech. Sci.) | Picks the face from the sign of the motor torque and adds an offset to the target | Undefined when torque = 0, i.e. exactly at 180° |

**Patents.** Industry handles the face question either in hardware (spring or scissor gears, a second motor, an output-side encoder) or with rules that *assume* the face from the command: Toyoda 1993 (sign of the gravity torque, else direction of motion), Lenze 2019 (counting torque zero crossings), Panasonic 2024 application (when gravity is small, take the face from the speed direction). None of them estimates the face online from motor signals alone.

**Gap.** No work was found that finds the contact face at zero gravity torque **without an arm sensor, using only motor current and motor angle**. Nothing new was invented: the torque observer and small torque pulse from group 3 are applied where the rule of group 4 breaks down.

| Part | In the literature | In this project |
|---|---|---|
| Motor-side loop + angle-dependent offset table | Known (Neubauer 2015) | Used as the baseline |
| Face estimation at 180° from motor signals only | **Not found** | **Main contribution** |
| Online identification of backlash and gear stiffness | Partly done (Giovannitti 2022) | Out of scope, measured once |

## 3. Method

<p align="center"><img src="assets/solution_block.svg" width="900" alt="Block diagram: offset table, controller, driver, motor, gear backlash, arm; the face estimator infers the face from motor signals and feeds the offset table"></p>

<p align="center"><i>Green block: the contribution (face estimator). Orange block: the source of the problem. The arm angle sensor (dashed) is not in the control loop; it is used only for validation.</i></p>

The motor is commanded to $\varphi_{ref} = \theta_{ref} + s \cdot r + mg\ell\sin\theta_{ref}/K_s$, where $s = \pm 1$ is the face the arm rests on and $r$ is half the backlash. Between 10° and 175°, $s$ follows from the sign of gravity; around 180° the face estimator chooses it:

1. **Event detection:** when the arm hits the other face of the gap, the impact leaves a trace in the motor torque, and a motor-side **torque observer** catches it.
2. **Probing:** if the impact is too small to show up, the motor gives a **small torque push** and checks which face the arm is on (like a ping sent when no reply has arrived).
3. **Soft switching:** when the face changes, the offset changes along a ramp, not as a step.

Requests for exactly 180° are shifted to 179.5° or 180.5° depending on the side the arm comes from: even with a perfectly known face, gravity changes sign at 180° and can drop the arm onto the opposite face. This is a limit of the approach.

## 4. Results

| 42 / 42 | 3° → 0.2° | 0 / 114 | 4 µs |
|:---:|:---:|:---:|:---:|
| scenarios around 180° passed (simple rule: 20 of 42) | steady-state error when the arm was on the wrong face | backlash oscillations in the angle × gain sweep (motor-side loop) | one step of the algorithm on the ESP32 (1 kHz loop) |

<p align="center"><img src="assets/results_42scenarios.png" width="900" alt="presentation_demo output: simple rule versus face estimator in three scenarios"></p>

<p align="center"><i>Output of <code>presentation_demo</code> (realistic conditions: AS5600 on the motor shaft, 1 kHz, sensor delay and noise, friction). Top: deviation of the arm from its target; red simple rule, blue face estimator, dotted lines ±0.5° pass band. Bottom: grey true contact face (from the arm sensor, reference only), blue the estimate.</i></p>

| Study | Outcome |
|---|---|
| Ambiguous band | The arm falls onto the wrong face only within ±1° of 180°. There the torque holding the arm on a face is a tenth of the friction, so looking at the sign of the current does not work |
| Hardware realism | AS5600 on the motor's rear shaft (0.003° on the arm side; the motor's own 0.27° encoder is too coarse), 1 kHz, sensor delay and noise, up to ≈ 20× the INA228 current noise, voltage drive: 42/42 in all cases |
| Robustness | Load and gear stiffness ±20 %, backlash ±10 %, friction ×0.5–1.5 do not change the result on their own |
| Verification | Digital twin cross-checked against the Simscape physical model; algorithm ported to C++ and gives decisions identical to MATLAB on the ESP32 in 84 scenarios |

Success criterion (H7) used throughout: mean error over the last second ≤ 0.5°, maximum error ≤ 1°, arm on the correct face.

## 5. Extended evaluation

In the final round the method was compared with earlier solutions and pushed to its limits on purpose. Details and all numbers: [`notes/simulation_B1_B3.md`](notes/simulation_B1_B3.md). Scripts and logs: [`simulation/7_comparison/`](simulation/7_comparison/).

| Study | Question | Outcome |
|---|---|---|
| **B1** · patent rules | Do the rules from the patents (Toyoda, Lenze and Panasonic types, which *assume* the face from the command or the torque sign) already do this? | With friction, the best-tuned rule passes 120/210, the proposed method 210/210. **Without friction the rules also pass 210/210:** the contribution only holds for a gear with friction. Same result on the ESP32 (PIL) |
| **B1-L** · academic methods | How do published motor-signal-only estimators perform? | With friction: momentum observer 138/210 (186 with its threshold set to the friction level), STA impact detector 71, Neubauer's torque-sign rule 96, proposed 210. Probing does not change the result with the AS5600; it acts as a safety net with a coarse encoder or a wrong initial guess |
| **B2** · mechanical preload | Does a scissor gear make the estimator unnecessary? | Preload does not remove the ambiguity, it moves it to other angles. Small and medium preload is worse than no preload. It only works above ≈ 73 % of the motor's rated torque, and then friction cost breaks it (1041/3888 at μ = 0.5). The estimator without preload: 3879/3888 |
| **B1-M** · unmodelled effects | Do effects missing from the model break the method? | AS5600 nonlinearity and Stribeck shape are harmless (210). Cogging at 0.25 F_c: 186; at 0.5 F_c: 66, and every method collapses. Backlash varying ±40 % with angle: 84. Several medium errors together: 123/210 |
| **B1-G** · joints with near-zero net torque | What happens on a horizontal joint, a counterweighted arm or a spring-balanced arm? | Without a net torque pressing the arm onto a face there is no face to estimate: on a horizontal joint **no method works**. A single motor cannot create the preload by control either (shown numerically). As long as some net torque exists (counterweight, external load) the method works |
| **B3** · wear tracking | Can growing backlash be tracked from motor signals alone? | A slow two-way sweep with the arm hanging down measures the backlash to ±0.05–0.2°. With 50 % more backlash a fixed table passes 3–6/12, the tracked table 12/12. Weak point: friction knowledge; when it is wrong the measurement shuts itself off safely |

<p align="center"><img src="simulation/7_comparison/b1_comparison.png" width="900" alt="B1: patent rules compared with the proposed estimator"></p>

<p align="center"><i>B1: patent rules and the proposed face estimator in the twin, with and without friction.</i></p>

## 6. Digital twin and embedded implementation

The digital twin was built as four separate models that were checked against each other: a MATLAB script (`arm_sim.m`), a Simulink block model, a Simscape physical model (including the motor's electrical side) and a Simscape Multibody 3D model. The commands below are run from `simulation/simulink`.

### 6.1 Mechanical structure (Simscape Multibody, 3D)

<p align="center"><img src="assets/mb_3d_view.png" width="560" alt="Simscape Multibody 3D view: motor housing, rotor, arm and tip mass"></p>

<p align="center"><i>Motor housing, rotor (motor angle φ), 15 cm arm and tip mass; gravity points down. Angle convention: 0° hanging, 90° horizontal, 180° straight up. The backlash sits between the rotor and the arm joint.</i></p>

`open('mb_arm_model.slx')` opens the model; `mb_animation(5)` runs it in Mechanics Explorer (needs the MATLAB desktop).

<details>
<summary><b>Block diagram of the Multibody model</b></summary>

<p align="center"><img src="assets/mb_arm_model__top.png" width="900" alt="mb_arm_model block diagram"></p>

<p align="center"><i>Bottom: the 3D mechanism (world frame, two revolute joints for rotor and arm, rotor disc, arm, tip mass, housing). Middle, green: the 1D mechanical network (gear backlash, damping, torque sources) linked to the 3D world. Top right: the discrete-time controller with sensor model, and the load block.</i></p>
</details>

### 6.2 Physical model (Simscape)

<p align="center"><img src="assets/sm_arm_model__top.png" width="900" alt="sm_arm_model: Simscape physical model"></p>

<p align="center"><i>Green lines are mechanical connections: rotor inertia JM, gear backlash <b>dis</b> (hard stop: gap + gear stiffness + contact damping), arm inertia JL, friction and damping bM / bL, angle sensors. Controller and load (gravity torque) blocks on the right.</i></p>

`open('sm_arm_model.slx')`

### 6.3 Electrical side (Simscape, voltage drive)

<p align="center"><img src="assets/sm_motor_model__top.png" width="900" alt="sm_motor_model: Simscape model with the motor's electrical circuit"></p>

<p align="center"><i>The same model with the motor circuit: blue lines are electrical (source → current sensor → DC motor with winding resistance, inductance and back-EMF). Bottom right: the driver (DRV8874 voltage drive with current limit) and noisy current measurement (INA228 model).</i></p>

`open('sm_motor_model.slx')`

### 6.4 Block model (Simulink)

<p align="center"><img src="assets/arm_model__top.png" width="820" alt="arm_model: Simulink block model"></p>

<p align="center"><i>Plant (two inertias + backlash + gravity), sensor (quantisation, delay, noise) and controller are separate blocks. It uses the same equations and solver as the script.</i></p>

`open('arm_model.slx')`

### 6.5 The models agree

<p align="center"><img src="assets/overlay.png" width="900" alt="Script, Simulink and Simscape time responses overlaid"></p>

<p align="center"><i>Script, Simulink and Simscape responses overlaid in two test conditions. Bottom row: Simulink minus script is exactly zero; Simscape minus script is at most 0.89° (at the end of 8 s, during a sustained oscillation) and 0.029°.</i></p>

### 6.6 Virtual identification experiment

<p align="center"><img src="assets/D3_Ks.png" width="900" alt="Identification run in the twin: arm sweep, gear deflection and deflection versus torque"></p>

<p align="center"><i>An identification experiment designed for the rig, run in the twin: the arm sweeps slowly from 20° to 160°, the gear deflection (φ − θ) changes with the gravity torque, the slope gives the gear stiffness and the offset gives the backlash. With realistic sensors the stiffness is recovered within ≈ 1 %. Friction, backlash and contact damping identification were checked the same way.</i></p>

### 6.7 ESP32 implementation

The controller, observer and face estimator were ported to C++ ([`firmware/src/control.cpp`](firmware/src/control.cpp)) and run at 1 kHz on an ESP32 (≈ 4 µs per step). In processor-in-the-loop mode the board runs in lockstep with the MATLAB twin over a serial protocol ([`simulation/6_esp32/`](simulation/6_esp32/)): in 84 scenarios the board and MATLAB make identical decisions. The twin itself was also run on the board in real time (42/42, 19 % of the loop budget).

### 6.8 Hardware architecture (designed, not built)

<p align="center"><img src="assets/architecture_hardware.svg" width="900" alt="Hardware architecture: power and mechanical path, sensing, control and logging"></p>

<p align="center"><i>Top row: power and mechanical path (adapter → DRV8874 → INA228 → motor → backlash coupling → arm shaft → arm). Middle row: sensing, AS5600 on the motor's rear shaft (what the controller sees), TMP117 temperature, AS5600 on the arm shaft (validation only). Bottom row: ESP32 1 kHz control loop and PC.</i></p>

## 7. Limitations and open work

The project was closed at the end of November 2026 as a **simulation study**. No hardware was ordered and no experiments were run on a real gearbox, so every result below comes from simulation and has not been confirmed on a physical rig.

**What was achieved**
- **Problem defined and measured:** with the arm straight up (or straight down) the gravity preload vanishes; a wrong face leaves a ≈ 3° steady-state error; the ambiguous band is ±1° around 180°.
- **Literature and patent search:** no published method estimates this face online from motor signals alone. The gap narrowed but did not close.
- **Face estimator** (event detection + probing + soft switching): 42/42 and 210/210 in the twin with friction; best patent rule 120/210, best published estimator 186/210.
- **Embedded implementation:** C++ port running at 1 kHz on an ESP32, identical decisions to MATLAB.
- **Digital twin:** script, Simulink and Simscape models agree; identification experiments were tested in the twin.
- **Additional method:** a full-sweep probe that tracks backlash growth (wear) from motor signals (B3).

**Where it fails or is limited**
- **No gain without friction:** on a frictionless gear the simple torque-sign rule also works perfectly. The contribution is limited to gears with friction.
- **Exactly 180° cannot be corrected:** even with a known face the arm can drop onto the other face, so requests are shifted to 179.5° / 180.5°.
- **Joints with zero net torque:** on a horizontal or fully balanced joint nothing presses the arm onto a face, so there is no face to estimate. A single motor cannot create the preload by control.
- **Sensitive to friction knowledge:** overestimating friction by 1.5× drops the result from 210/210 to 159/210.
- **Unmodelled effects:** strong cogging (≥ 0.5 F_c) breaks every method; several medium errors together lower the result to 123/210.
- **Mechanical preload is no fix either:** a scissor gear only works with a very large preload (≥ 73 % of rated torque), and its friction cost then degrades the result.

**Not done**
- The physical rig and the identification and 180° experiments. Whether the simulation results hold on a real gearbox is unknown.
- A scenario in which the scissor-gear preload relaxes over time.
- Online adaptation of the contact threshold in B3, proposed as the fix for friction sensitivity.
- Always approaching the target from the same direction on horizontal or balanced joints. Proposed, not tested.

**Assessment.** Research does not always end with a clean positive result. Here the method solves a narrow but real corner case (a gear with friction, arm pointing up) in simulation, and the same simulations show clearly where it does not help. Without physical validation the results should be read as a design study.

## 8. Run it yourself

**Requirements:** MATLAB (tested with R2026b). `presentation_demo` needs no extra toolbox. Opening the models needs Simulink and Simscape (plus Simscape Multibody).

**Step 1: get the code**

- **ZIP:** green **Code** button → **Download ZIP** → extract. The folder is called `dc-motor-robot-arm-main`.
- **Git:**
  ```bash
  git clone https://github.com/SafakSahinn/dc-motor-robot-arm.git
  ```

**Step 2: run the demo in MATLAB**

```matlab
cd(fullfile(getenv('USERPROFILE'), 'Downloads', 'dc-motor-robot-arm-main', 'simulation', '5_planning'))
presentation_demo
```

Adjust the path to where you extracted the code, or browse to `simulation/5_planning` in the **Current Folder** panel and type `presentation_demo`.

> **Windows note:** "Extract all" often creates a nested folder (`dc-motor-robot-arm-main\dc-motor-robot-arm-main\...`). If `cd` fails, add the folder name twice.

**Expected output** (≈ 10 s; the script prints in Turkish):

```text
=== Yüz kestirici gösterimi: 42 senaryo, AS5600 + 1 kHz + gecikme + gürültü, sürtünmeli ikiz
  Basit yöntem (akımın işareti)    : 20 / 42 senaryo geçti   (en kötü kalıcı hata 3.24°, 3 s)
  Yüz kestirici (olay + yoklama)   : 42 / 42 senaryo geçti   (en kötü kalıcı hata 0.21°, 3 s)
```

"Basit yöntem" is the simple current-sign rule, "Yüz kestirici" the face estimator. A six-panel figure like the one in [Results](#4-results) opens.

**Other entry points**

| What | File | How |
|---|---|---|
| Demo (above) | [`simulation/5_planning/presentation_demo.m`](simulation/5_planning/presentation_demo.m) | `presentation_demo` (writes no files) |
| Regenerate the README animations | [`simulation/5_planning/presentation_animation.m`](simulation/5_planning/presentation_animation.m) | `presentation_animation` (≈ 1 min, overwrites files in `assets/`) |
| Regenerate the other README figures | [`simulation/readme_figures/`](simulation/readme_figures/) | `model_screenshots`, `overlay_data` + `python overlay_plot.py`, `ident_figure`; `b1_figure` in `7_comparison/`, `mb_frames` in `simulink/` |
| Digital twin core | [`simulation/arm_sim.m`](simulation/arm_sim.m) | `edit ../arm_sim.m` |
| Simulink / Simscape models | [`simulation/simulink/`](simulation/simulink/) | `open('../simulink/sm_arm_model.slx')` |
| Extended evaluation (B1–B3) | [`simulation/7_comparison/`](simulation/7_comparison/) | scripts and `*_log.txt` result logs |
| ESP32 firmware | [`firmware/`](firmware/) | PlatformIO project |

> The research scripts (`face_estimator`, `mode1_estimator`, the B1–B3 sweeps) take long and overwrite their log files. Use `presentation_demo` for a quick look.

## 9. Repository structure

```
dc-motor-robot-arm/
├── README.md, BENIOKU.md      # this page (English / Turkish)
├── docs/                      # project website (GitHub Pages; figures copied into docs/img)
├── assets/                    # figures and animations used in the README
├── simulation/                # simulation
│   ├── arm_sim.m              # digital twin: two inertias + backlash + gravity + control + sensors
│   ├── setup_options.m        # rig parameter sets (rig 'D' is used throughout)
│   ├── parameters.m           # base physical parameters
│   ├── classify_regime.m      # classifies a run (settled, oscillating, drifting)
│   ├── 5_planning/            # face estimator: ambiguous band, upper bound, estimator, robustness, demo
│   ├── 6_esp32/               # serial protocol, processor-in-the-loop, on-board twin
│   ├── 7_comparison/          # extended evaluation B1–B3 (patents, literature, preload, wear)
│   ├── readme_figures/        # scripts for the remaining README figures
│   └── simulink/              # Simulink / Simscape / Multibody models and cross-checks
├── firmware/                  # ESP32 C++ code (controller, observer, face estimator, protocol)
├── notes/                     # working notes (English + Turkish *.tr.md): framing, architecture, ESP32, test protocol, B1–B3
├── literature/                # search queries, search summaries, reading notes, patent search
└── matlab/, latex/, figures/  # base model (appendix)
```

---

## Appendix: base model

<details>
<summary>The starting point: a nonlinear state-space model of a single-joint arm driven directly by a DC motor (no gearbox)</summary>

Motor values are taken from the example motor in the CTMS tutorials [1]. The angle $\theta$ is measured from straight down: $\theta = 0$ hanging, $90^\circ$ horizontal, $180^\circ$ straight up.

![Physical sketch](figures/model_schematic.png)

**States, input, output:** $x_1 = \theta$ (arm angle), $x_2 = \dot\theta$ (angular velocity), $x_3 = i$ (winding current), $u = V$ (motor voltage), $y = \theta$. Three states, one input, one output: SISO, nonlinear (because of $\sin\theta$), time-invariant.

**Equations of motion** (motor equations from [1], gravity term as in Hespanha's inverted pendulum [2]):

$$J\ddot\theta = K i - b\dot\theta - mg\ell\sin\theta, \qquad J = J_m + m\ell^2, \qquad L\frac{di}{dt} = V - R i - K\dot\theta$$

**State-space form:**

$$\dot x_1 = x_2, \qquad \dot x_2 = \frac{K x_3 - b x_2 - mg\ell\sin x_1}{J}, \qquad \dot x_3 = \frac{u - R x_3 - K x_2}{L}, \qquad y = x_1$$

| Parameter | Meaning | Value |
|---|---|---|
| $J_m$ | rotor inertia | 0.01 kg·m² |
| $b$ | friction coefficient | 0.1 N·m·s |
| $K$ | motor constant ($K_t = K_e$) | 0.01 N·m/A |
| $R$, $L$ | winding resistance, inductance | 1 Ω, 0.5 H |
| $m$, $\ell$ | tip mass, arm length | 0.05 kg, 0.1 m |
| $J$ | total inertia $J_m + m\ell^2$ | 0.0105 kg·m² |

Numerically: $\dot x_2 = 0.952\,x_3 - 9.52\,x_2 - 4.67\sin x_1$ and $\dot x_3 = 2\,u - 2\,x_3 - 0.02\,x_2$. Holding the arm horizontal needs $mg\ell/K \approx 4.9$ A, i.e. ≈ 4.9 V at standstill, well within a 12 V supply.

![Block diagram](figures/model_block_diagram.png)

**Linearisation at 90°.** The equilibrium is $x^{eq} = (\theta_0, 0, 4.9\sin\theta_0)$ with $u^{eq} = 4.9\sin\theta_0$ V. At 90° the only state-dependent Jacobian term, $-4.67\cos x_1$, vanishes:

$$A = \begin{bmatrix} 0 & 1 & 0\\ 0 & -9.52 & 0.952\\ 0 & -0.02 & -2\end{bmatrix}, \qquad B = \begin{bmatrix} 0\\ 0\\ 2\end{bmatrix}, \qquad C = \begin{bmatrix} 1 & 0 & 0\end{bmatrix}$$

The eigenvalues are $0$, $-9.52$ and $-2.00$: at this point gravity no longer pulls the arm back.

**Open-loop simulation.** With the constant equilibrium voltage (4.905 V), the arm released from 80° creeps towards 90°, released at 90° stays there, and released from 100° drifts away, makes a full turn and comes back to 90° (450°). Like a marble on the edge of a table, a constant voltage cannot hold the arm at 90°; feedback is needed. Since the real rig has a gearbox, this model was then extended to the two-inertia model with backlash used in the main project.

![Open-loop response](figures/model_open_loop.png)

```matlab
cd matlab
open_loop      % ode45 open-loop simulation + eigenvalues
animation      % 2D arm animation -> figures/model_animation.gif
```
</details>

## References

1. B. Messner, D. Tilbury, R. Hill, *Control Tutorials for MATLAB and Simulink*, "DC Motor Speed: System Modeling", University of Michigan.
2. J. P. Hespanha, *Linear Systems Theory*, Princeton University Press, 2009.
3. Neubauer, Gattringer, Müller, Steinhauser, Höbarth, "A two-stage calibration method for industrial robots with joint and drive flexibilities," *Mechanical Sciences*, 6, 191–201, 2015.
4. M. Ruderman, M. Iwasaki, "Sensorless torsion control of elastic-joint robots with hysteresis and friction," *IEEE Trans. Ind. Electron.*, 63(3), 1889–1899, 2016.
5. M. Ruderman, L. Fridman, "Model-free sliding-mode-based detection and estimation of backlash in drives with single encoder," *IEEE Trans. Control Syst. Technol.*, 28(2), 812–818, 2020.
6. D. Gebler, J. Holtz, "Identification and compensation of gear backlash without output position sensor in high-precision servo systems," *IECON '98*, vol. 2, 662–666, 1998.
7. Giovannitti, Nabavi, Squillero, Tonda, "A virtual sensor for backlash in robotic manipulators," *J. Intelligent Manufacturing*, 33, 1921–1937, 2022.
8. A. Ghaffari, E. Mohammadiasl, "Calculating the frequency of oscillation for servo axes distressed by clearance or preloading," *IEEE/ASME Trans. Mechatronics*, 18(3), 2013.
9. Patents: Toyoda JPH07200018A (1993), Lenze US12259034B2, Comau US11602838B2, KUKA DE102017211549A1, Panasonic WO2026074901A1.

Full list with reading notes: [`literature/reading_notes.md`](literature/reading_notes.md).

---

**Şafak Şahin** · 2026
