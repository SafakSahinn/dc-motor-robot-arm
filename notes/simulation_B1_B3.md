# Simulation B1–B3: comparison with earlier methods and preload

**English** · [Türkçe](simulation_B1_B3.tr.md)

Working notes of the final round of simulations (21–24 November 2026). After this round the project was closed as a simulation study; the hardware stage was not started. Phrases in the notes such as "to be verified on hardware", "paper" and "reviewer" reflect the plan at the time; the closing summary is in section 7 of the README. Literature and patent basis: `literature/expansion_2026-11-21.md` §2.4–2.6.

## B1. Command-based face rules versus the motor-signal-only estimator (2026-11-21)

**Question.** Do the rules in earlier patents (which *assume* the face from the command or the direction of rotation, or from the sign of the torque) already do what our estimator does around 179–181°, i.e. while the gravity preload is close to zero?

**Methods.** All use the same offset table (φ_ref = θ_ref + s·r + mgℓ sin θ_ref / K_s) and the same 0.5 s ramp; only the rule that picks s differs.

| Method | Rule | Source |
|---|---|---|
| Table | s = sign(τ_g) fixed (Toyoda with threshold = 0) | work item 1 |
| Panasonic type | while \|τ_g\| is small s = sign(speed command), when large sign(τ_g) with a linear transition | WO2026074901A1 |
| Toyoda type | s = sign(τ_g), if small the direction of rotation (sign of the motor speed) | JPH07200018A |
| Lenze type | s = sign(torque), with hysteresis (torque zero crossing) | US12259034B2 |
| Proposed | event + probing estimator (canonical setting of `twin_verify.m`) | — |
| Upper bound | the twin's true face (cheating, reference only) | — |

The baseline rules were set up in their own favour: they see the ideal motor speed (ours uses the observer speed); the dead band or hysteresis was swept over three values and the best is summarised (Panasonic, Toyoda kuralV ∈ {0.01; 0.05; 0.2} rad/s; Lenze kuralU ∈ {0.005; 0.01; 0.03} N·m).

**Setup.** Setup D, P–PI r_gs 0.5, 1 kHz, AS5600 on the motor shaft (0.4 ms delay, 0.043° RMS noise), current loop 500 Hz. 7 requests (179–181°) × 2 approach directions × 3 noise seeds = 42 runs per scenario; with friction (F_c 0.04, F_s 0.06 N·m) and frictionless.

| Scenario | Definition |
|---|---|
| base | step to the target from ±1.1° away |
| a1 impulse | at t = 3 s, 0.05 N·m on the arm towards 180°, 20 ms |
| a2 load | for t ≥ 3 s a constant 0.02 N·m on the arm, in the direction that pushes it to the other face (the correct final face changes) |
| b oscillation | for t ≥ 3 s 0.01 N·m on the arm, 1 Hz sine (larger than the gravity torque: the face changes, the command direction does not); final face undefined, B12 only |
| c approach | the reference comes from 5° behind the target on a 2°/s ramp and stops |
| d reversal | the reference overshoots the target by 1.5°, comes back and stops |

Code: `p.yuzKural`, `p.refYol`, `p.dB` in `simulation/arm_sim.m` (off by default; θ and u identical to the old version in five configurations, canonical 42/42). Script `simulation/7_comparison/b1_rule_comparison.m`, log `b1_log.txt`, figure `b1_comparison.png` (`b1_figure.m`).

**Result (H7 passed, base + a1 + a2 + c + d = 210 runs; B12 the average over all scenarios).**

| Method | With friction H7 | With friction B12 | Frictionless H7 | Frictionless B12 |
|---|---|---|---|---|
| Table | 60/210 | 0.36 | 42/210 | 0.22 |
| Panasonic type (best) | 120/210 | 0.55 | 210/210 | 0.96 |
| Toyoda type (best) | 120/210 | 0.51 | 198/210 | 0.84 |
| Lenze type (best) | 120/210 | 0.78 | 210/210 | 1.00 |
| **Proposed** | **210/210** | **0.99** | **210/210** | **0.99** |

Per scenario (with friction):
- **base, c:** Panasonic and Toyoda 30/42. All 12 runs they lose are the four requests where the approach direction is opposite to the gravity face: 180.75 and 181° from below, 179 and 179.25° from above. At rest the arm leans on the gravity face, while the rule assumes the approach face; error 2r ≈ 3.2°. We expected "the two methods are close in c"; they were not, because even in a slow approach the approach direction does not set the resting face.
- **a1 impulse:** Table, Panasonic, Toyoda 0/42. The impulse throws the arm onto the other face; since the command direction does not change, the rule does not correct the face, and the arm stays shifted by 2r. Lenze best 24/42.
- **a2 load:** Panasonic and Toyoda 30/42 only with a suitable dead band, Lenze 42/42 (the load flips the torque sign, and the rule reads that correctly).
- **b oscillation:** B12 Panasonic 0.10, Toyoda 0.10, Lenze 0.75, proposed 0.96.
- **Lenze with friction, base 0/42:** at rest the torque sign is made ambiguous by friction, the rule keeps changing the face, and the arm hunts with 3–6.6° peak to peak (a limit cycle of its own making).
- Proposed: 42/42 in every scenario, B13 (arm motion during probing) at most 0.33°.

**Interpretation.**
1. The evidence for the contribution is in the **with friction** case: the best-tuned baseline rule 120/210, the proposed 210/210. Friction is what decouples the command or torque sign from the gear face; a real gearbox has friction.
2. **In the frictionless case the baseline rules also succeed** (Panasonic and Lenze 210/210). This must be written honestly: without friction the torque sign equals the sign of the gear torque, and a simple rule is enough. The contribution claim must be limited to "a real gear with friction".
3. **The best setting of the baseline rules depends on the plant:** for Panasonic the best dead band is 0.05 rad/s with friction and 0.01 rad/s frictionless; with the wrong setting it drops to 30–54/210. The proposed method gives 210/210 in both cases with a single setting.
4. **The upper bound (instantaneous, stepped true face) frictionless gives 96/210:** when the face is changed instantly without a ramp, with 1 kHz and delay the arm oscillates ±3° (the mean error is small, the amplitude large). Knowing the true face is not enough on its own; a ramped transition is needed. This is a side finding that supports the ramp decision (chosen in work item 3).
5. Answer to a reviewer objection: the objection "earlier methods already do this" does not hold in the with friction case. The earlier rules *assume* the face; the assumption fails at rest, under disturbance and under oscillation.

**Limits.** The baseline rules were rebuilt from the patent texts, not from product code; the threshold and dead band numbers are not in the patents and were chosen by sweeping, in favour of the rule. The results are in the twin; the hardware would be verified in D7.

### B1 PIL: the board's estimator in the new scenarios (2026-11-21)

User decision: try both paths and compare. (1) MATLAB only (the 42 runs/scenario above, vector run). (2) Step-locked PIL: the board's C++ controller (`firmware/src/control.cpp`, event + probing) drives the twin, and the MATLAB controller runs as a shadow with the same measurements. The baseline rules were not written into the firmware; the comparison is on the plant side, and PIL only shows that the proposed method runs the same on the board.

- a2 and b (fixed target): with the existing firmware, `simulation/7_comparison/pil_b1.m`.
- c and d (time-varying reference): in the firmware the target only arrived at initialisation. A new packet `T_KTL_ADIM_REF` (0x24: double reference + measurement, same reply) and `Kontrolcu::hedefAyarla()` (target + the gravity term of the offset) were added; the old packets did not change. `pil_b1_path.m`. With the new firmware the first 4 scenarios of the old PIL were rerun: 8/8, board–shadow decisions identical, |du| ≤ 3e-7 N·m (no regression).

14 runs per scenario (7 requests × 2 directions, seed 1), PIL and MATLAB only (n = 1, same seed) side by side:

| Scenario | Friction | H7 PIL / MATLAB | B12 PIL / MATLAB | Board–shadow decisions identical | Largest \|du\| [N·m] |
|---|---|---|---|---|---|
| a2 load | with friction | 14/14 / 14/14 | 0.996 / 0.996 | 14/14 | 3.8e-7 |
| a2 load | frictionless | 14/14 / 14/14 | 0.996 / 0.996 | 12/14 | 5.0e-3 * |
| b oscillation | with friction | — | 0.959 / 0.959 | 13/14 | 3.9e-3 * |
| b oscillation | frictionless | — | 0.941 / 0.941 | 13/14 | 2.6e-3 * |
| c approach | with friction | 14/14 / 14/14 | — | 14/14 | 3.2e-7 |
| c approach | frictionless | 14/14 / 14/14 | — | 13/14 | 5.5e-4 * |
| d reversal | with friction | 14/14 / 14/14 | — | 14/14 | 4.0e-7 |
| d reversal | frictionless | 14/14 / 14/14 | — | 14/14 | 3.0e-7 |

\* All divergences come from the Windows/USB stall on the PC side: in 896 thousand packets the reply did not arrive within 2 s 5 times, and the board held the last torque for that sample (counted as "lost" in the step-locked setup). CRC, sequence and length errors on the board 0. None of them changed the H7/B12 result of any scenario. Board step mean 3.5 µs, longest ~9 µs (1 ms budget).

**Comparison (two paths).** The board's estimator gives the same result as MATLAB only in all six scenarios: H7 identical, B12 identical to three digits, discrete decisions (face, probing phase) identical sample by sample in runs without losses. So the "proposed 210/210" in B1 is the result not only of the simulation code but also of the C++ code embedded on the board. There is also no difference between the 42-run vector result (path 1) and the single-seed PIL result.

**Next.** Plan and approval for B2 (spring-preloaded twin + angle × preload map).

## B2. Mechanical preload (scissor gear) versus the software estimator: angle × preload map and cost (2026-11-21)

**Question.** Industry (Toyoda 1993, Lenze 2019, Panasonic WO2026074901A1) chose to fix backlash in software. To what extent does mechanical preload (the advisor's example: a spring-loaded second gear) remove the face ambiguity on our rig, and at what cost? The advisor's gear is only an example; the goal is to show the limit and the cost of the mechanical solution in numbers.

**Model** (`arm_sim.m`, `p.onYuk`, off by default). One-sided scissor gear: main half A, hard contact (K_s) at δ = +r. The spring-loaded half B presses the pinion against A from the other face with preload τ_p. B's spring K_p = 0.1 K_s = 1 N·m/rad; when 2r is compressed, B seats on A's stop (K_s at δ = −r).

τ_s = max(K_s(δ−r) + c_s δ̇, 0)[δ>r] − max(τ_p + K_p(r−δ), 0) + min(K_s(δ+r) + c_s δ̇, 0)[δ<−r]

The static curve is monotonic:
- τ > −τ_p: arm on face A, no backlash, stiffness K_s + K_p.
- −τ_p − 2rK_p < τ < −τ_p: the torque passes through the soft B spring.
- Smaller τ: B seats on its stop.

Friction cost of the preload: F_c, F_s += μ_p τ_p. There is no source figure for our gear; μ_p ∈ {0; 0.25; 0.5} is swept (0.5 ≈ the upper end of "friction up to 2×" in Roozing 2025). `p.taupFn` (preload relaxing over time) is ready for B3. Extra logging `p.kayitEk` (motor speed, current, voltage). Regression: against the HEAD version in five configurations (canonical event+probing, table, ust_sinir, mode 1, passive) the θ and u difference is 0; with taup = Kp = 0, the flag switched on is also identical.

**Setup.** B1 canonical setting: D, P–PI r_gs 0.5, 1 kHz, AS5600 on the motor shaft (0.4 ms delay, 0.043° RMS noise), current loop 500 Hz.

| Axis | Values |
|---|---|
| Target angle | 90–357.5°, step 2.5° (108 angles; 180 = straight up, 360 = straight down) |
| τ_p | {0; 0.03; 0.06; 0.12; 0.18; 0.24; 0.36; 0.48} N·m. 0 = gearless, pure backlash. mgℓ = 0.24, F_s = 0.06 |
| Approach direction × seed | 2 × 3 |
| Base friction × μ_p | {with friction, frictionless} × 3 |
| Scenarios | Generalisation of B1; disturbance in the direction that pushes the arm from its resting face to the other: base, a1 impulse, a2 load 0.02, a2 load 0.06, b oscillation, c approach, d reversal |

In total 6 environments × 7 scenarios × 3 controllers, ~200 thousand runs.

Controllers:
- **Gear + table:** the offset is the inverse of the gear's static curve. τ_p, K_p, r, K_s, mgℓ are known; the external load is not. The best estimator-free code that can be written for a preloaded gear; at τ_p = 0 it is the B1 table.
- **Estimator:** event+probing, canonical setting. It does not know the preload; its meaningful row is τ_p = 0.
- **Upper bound:** the twin's true face, only at τ_p = 0.

H7 here is a position criterion: mean |e| over the last 1 s ≤ 0.5° and largest ≤ 1°. Since a wrong face gives ~3° error, it covers the face check. Total, 6 scenarios excluding b: 3888 runs.

The cost is in a separate script: motorElk 3 (current loop, DRV8874 limit, 12 V). Profiles P1 30° step, P2 30° ramp (10°/s), P3 c approach. Angles {135, 200, 225, 270}° × 2 directions × 3 seeds.

Code `simulation/7_comparison/b2/`:
- `b2_setup.m`, `b2_map.m` (6 parallel processes, 42 parts), `b2_merge.m` → `b2_log.txt`
- `b2_cost.m`, `b2_cost_summary.m` → `b2_cost_log.txt`
- `b2_figure.m` → `b2_map.png`, `b2_gearless.png`, `b2_cost_friction.png`, `b2_cost_frictionless.png`

**Result 1: map (H7 / 3888).**

| Controller | τ_p | With friction μ_p 0 | μ_p 0.25 | μ_p 0.5 | Frictionless μ_p 0 | μ_p 0.25 | μ_p 0.5 |
|---|---|---|---|---|---|---|---|
| Gearless + table (B1) | 0 | 3726 | 3726 | 3726 | 3720 | 3720 | 3720 |
| **Gearless + estimator** | 0 | **3879** | **3879** | **3879** | **3873** | **3873** | **3873** |
| Upper bound | 0 | 3888 | 3888 | 3888 | 3843 | 3843 | 3843 |
| Gear + table | 0.03 | 3639 | 3642 | 3639 | 3636 | 3636 | 3642 |
| Gear + table | 0.06 | 3606 | 3591 | 3591 | 3603 | 3609 | 3612 |
| Gear + table | 0.12 | 3561 | 3528 | 3492 | 3522 | 3558 | 3555 |
| Gear + table | 0.18 | 3411 | 3384 | 3072 | 3396 | 3402 | 3405 |
| Gear + table | 0.24 | 3636 | 3636 | 3105 | 3642 | 3639 | 3615 |
| Gear + table | 0.36 | 3888 | 3528 | 2289 | 3888 | 3888 | 3006 |
| Gear + table | 0.48 | 3888 | 3276 | 1041 | 3888 | 3849 | 2088 |

**Interpretation.**
1. **Preload does not remove the ambiguity, it moves it (the counterpart on our rig of Verl–Engelberth 2018).** The loss band is around the static face change θ* (mgℓ sin θ* = −τ_p). As τ_p grows it moves from 180° and 360° towards 270° (horizontal) (figure `b2_map.png`, black lines). The width of the band matches the estimate |mgℓ sin θ + τ_p| < d; d is the unknown external load. Example, with friction, a2 0.06: at τ_p 0, 165–195°; at τ_p 0.12, 195–250° and 292.5–342.5°.
2. **Second loss mechanism: the soft spring region** (not foreseen beforehand). At angles where τ_g < −τ_p the arm sits on the B spring. Its stiffness is K_p = 1 N·m/rad, so a 0.02 N·m load shifts it by 1.1°. At τ_p 0.18 this region is 228.5–311.5°; with a2 0.02, 232.5–307.5° is lost. This is why small and medium preload is worse than gearless: 3411–3642 at τ_p 0.03–0.24, gearless table 3726.
3. **For the mechanical solution to hold, τ_p > mgℓ + d_max is needed.** Here 0.24 + 0.06 = 0.30; τ_p 0.36 and 0.48 give 3888/3888 with no friction cost (μ_p 0). So the preload must be chosen larger than the arm's largest gravity torque plus the unknown load. This is far larger than the industrial rule of "10–30 % of rated torque" (Steinle 2025): for us, 73 % of the rated torque (0.49) and above.
4. **The friction cost breaks this.** At μ_p 0.25, τ_p 0.48 gives 3276; at μ_p 0.5, τ_p 0.36 gives 2289 and 0.48 gives 1041. The losses are steady-state position errors caused by friction: μ_p 0.25, τ_p 0.48, a2 0.02, e ≈ +0.58°; μ_p 0.5, τ_p 0.48, base, mean |e| 1.2°. With base friction and μ_p > 0, no preload reaches the gearless estimator's 3879; the best is 3642.
5. **Gearless estimator:** with friction 3879/3888, frictionless 3873/3888; table 3726/3720. The estimator's preloaded rows (0–1710 at τ_p > 0) are meaningless: the model assumes symmetric backlash and does not know the preload. It is only noted that "if software and mechanical preload are to be used together, the estimator must know the preload".

**Honest gaps of the estimator (not seen in B1's 179–181° window).**
- **Around straight down (360°):** probing is only in the |θ_ref − 180°| ≤ 1° band. In c approach at 357.5° the arm stays in the gap (e +2.5°, 3 runs). In a2 0.06 at 347.5° the event mode does not catch the face change (e −1.9°, 6 runs). 360° is the second point where the gravity torque is again zero; the probing band should be applied there too.
- **Frictionless at 175° and 185°, a2 0.02:** a 7.2° peak-to-peak limit cycle in 12 runs. The load almost balances gravity. Without friction it looks like face hunting between the estimator and the controller; the cause should be examined separately.
- b oscillation at 180° in 6 runs (does not enter the H7 total; in B1 too the final face was undefined).

**Result 2: cost** (`b2_cost_log.txt`, average of 24 runs; E = energy drawn from the driver, over the motion window).

| With friction, P2 ramp 30° | RMS current motion [A] | RMS current hold [A] | E [J] | H7 |
|---|---|---|---|---|
| Gearless + estimator | 0.494 | 0.483 | 10.07 | 24/24 |
| Gear τ_p 0.36, μ_p 0 | 0.498 | 0.483 | 10.02 | 24/24 |
| Gear τ_p 0.36, μ_p 0.25 | 0.563 | 0.488 | 15.18 (+51 %) | 24/24 |
| Gear τ_p 0.36, μ_p 0.5 | 0.709 | 0.635 | 23.50 (+133 %) | 15/24 |
| Gear τ_p 0.48, μ_p 0.5 | 0.805 | 0.690 | 27.11 (+169 %) | 9/24 |

Same trend with the frictionless base: at τ_p 0.36, E goes from 8.89 → 12.15 J (μ_p 0.25) and 19.23 J (μ_p 0.5). At τ_p 0.48, μ_p 0.5, H7 is 3/24 in P1 and P2. At μ_p 0 the preload has no current or energy cost: the internal force does not load the motor torque. The cost comes entirely from preload-dependent friction; Du 2025 and Roozing 2025 show that it really exists. Most of the energy is the copper loss of holding against gravity (the same in every environment), so the relative increase during motion is larger than the table suggests. Also, at angles around θ* (e.g. 200°, τ_p 0.06) a 1–1.6° peak-to-peak oscillation appears in the spring region (`b2_cost_*.png`, bottom row).

**Contribution to the chain of evidence.** (4th link) On our rig, mechanical preload:
- (i) at small/medium values moves the ambiguity, and because of the soft spring region is even worse than the gearless table;
- (ii) holds only once τ_p > mgℓ + d (~73 % of rated torque);
- (iii) at that value, if there is preload-dependent friction, motion energy rises by 51–169 % and the position error comes back.

The gearless estimator gives 3879/3888 on the same map.

**Limits.**
- μ_p, K_p and the "preload friction is linear" assumption were chosen by sweeping, not from a source.
- The one-sided scissor gear model is a representative; electrical (dual-motor) preload was not modelled separately.
- The cost was measured at 4 angles.
- The Simscape cross-check was done with the arm-side feedback controller (the Simulink control block has no motor-side offset or estimator). The map itself was not run in Simscape.
- Hardware in D7.

**Simscape cross-check** (`simulation/simulink/verify_b2.m`, `sm_model_build(..., 'ideal', true)`, `block_load_preload.m`).
- Setup: contact A and the −r stop in a Simscape Hard Stop; the torque of arm B from the same torque sources as gravity and friction.
- Cells: 5 angles × τ_p {0.06; 0.24; 0.48} × μ_p {0; 0.5} × disturbance {none, 0.05 N·m 1 Hz}.
- Result: regime class identical in 60/60 cells, amplitude and frequency difference < 1 % in the oscillating cells, largest |Δθ| 0.03°.
- At 200° / τ_p 0.06 (soft spring region, just beyond θ* = 194.5°), arm-side feedback gives a 2.5 Hz cycle with 1.43° amplitude. The same in both models, and it does not change when the step size is reduced 4 times. This shows that the spring region leads not only to load-induced shift but also to a limit cycle on its own (the source of the τ_p 0.06 peak in the cost figures).
- Note: in the first run the spring stiffness took the wrong value because in `sim_param` it had the same name as the PID gain `S.Kp` (22/60). Fixed as `S.KpB`; the results are from the corrected run.

## Gaps: probing region and θ* target shift (2026-11-22)

**Question.** Can the runs the estimator (gearless) lost in B2 be closed by widening the probing region?

**Diagnosis** (`simulation/7_comparison/gaps/gaps_diagnosis.m`, log `gaps_diagnosis_log.txt`). All the losses are where the net static torque (gravity + external load) is small:

| Loss | Net torque [N·m] | What happens |
|---|---|---|
| with friction a2 0.06, 347.5° (6 runs) | +0.008 | the load moves the arm to the other face; event mode does not see it (d^ 0.040, within the friction interval), no probing |
| c approach 357.5°, direction −1 (both environments, 6 runs) | −0.0105 | the arm hangs towards 360° in the gap, s^ wrong, no probing |
| frictionless a2 0.02, 175/185° (12 runs) | ±0.0009 | face hunting, 7.24° cycle |

(The b oscillation losses at 180° do not enter the H7 total anyway: in b the final face is undefined.)

**Tried.** `p.yokBolge` in `arm_sim.m` (default `'180'`, old behaviour; regression in 5 configurations θ and u difference 0, canonical 42/42):
- A `'180+360'`: the ±`yokBant` (1°) band also at 360°.
- B `'tork'`: the 180 band OR, at rest, |d^| ≤ FsN + `yokTorkEsik` (equivalent of 1°/2°/3°). d^ is the observer's gear torque estimate (it already includes gravity and load).

Scripts `gaps_compare.m` (5 parallel processes, ~5 min), `gaps_merge.m` → `gaps_log.txt`.

| Variant | B2 with friction (3888) | B2 frictionless (3888) | B1 with friction / frictionless (210) |
|---|---|---|---|
| 180 (old) | 3879 | 3873 | 210 / 210 |
| 180+360 | 3879 | 3873 | 210 / 210 |
| torque 1° | 3738 | 3877 | 210 / 210 |
| torque 2° | 3743 | 3877 | 210 / 210 |
| torque 3° | 3735 | 3874 | 210 / 210 |

**Result: neither solution closed the gaps.**
1. A changed nothing: there is no 360° on the grid, and the nearest, 357.5°, is outside the ±1° band.
2. Frictionless, B only closed 357.5° c (3 runs). With friction, probing spread to 150–210° and 330–357.5° (friction interval 0.06 N·m) and **lost 141 runs** (e 0.5–1.3°, App ~2°; probing moves the arm, B13 at most 0.22° → 3–4°).
3. The 175/185° cycle and 347.5° a2 0.06 persist even with probing. These are not "face unknown" but cases where the net torque is too small to press the arm onto a face: like 180° without load, an unknown constant load balances gravity and creates a new zero-torque point (θ*). At 180° the method solved this with a target shift (ε = 0.5°); at θ* it does not.

**θ* target shift (user decision: try it, if it fails write it up as a limit).** A generalisation of the ε = 0.5° rule at 180°: at a target with small net torque, shift the target by at most 0.5°. `p.thYildiz` (+ `p.tyArama`) in `arm_sim.m`, off by default, regression 0 difference.

- **Oracle test** (`gaps_ty_single.m`, log `gaps_ty_single_log.txt`; 175°, frictionless, 0.02 load): shifting the target by 0.275° with knowledge of the load (net torque = mgl sin 0.5°) removes the cycle completely (App 7.24° → 0.11°, e −0.16°). The idea is right.
- **With load estimation (`thYildiz`)**: the load is estimated from the filtered d^ and the required shift is computed. It did not work (shift −0.13°, App 6.66°): while the cycle runs, the arm's mean angle deviates ~0.7° from the target, and this spoils the load estimate that much.
- **Search (`tyArama`)**: while the reference is still, if s^ changes twice within ~2 s (face hunting), the target is shifted at 0.25°/s (in the direction of sign(n0) of the net torque; at most 0.5°; if it hunts for another 1 s at the end, once in the other direction), and held when the hunting stops. At 175° and 185° the cycle disappeared with a 0.035° shift (App 0.18°).

| Variant | B2 with friction (3888) | B2 frictionless (3888) | B1 with friction / frictionless (210) | B13 max |
|---|---|---|---|---|
| 180 (old) | 3879 | 3873 | 210 / 210 | 0.22° / 0.23° |
| θ* estimate | 3879 | 3873 | 210 / 210 | 0.22° / 0.23° |
| **θ* search** | **3879** | **3885** | **210 / 210** | 0.22° / 0.23° |

**Result.** The search closed the 175/185° cycle (12 runs) and did not break any other run (including B1; B12 0.990 / 0.987). The shift only kicks in during face hunting; in the other runs the controller is the same as before.

**Remaining limits (to be written up in the paper), 12 of 7776 runs in total:**
1. **With friction, 347.5° + 0.06 N·m load (6 runs):** the load overcomes gravity and moves the arm to the other face; the net torque +0.008 N·m is within the friction interval (±0.06). Event mode cannot tell d^ from friction; so probing is not triggered afterwards either (yokPer = Inf, s^ did not change). The arm stays shifted by 2r (e −1.9°).
2. **Approaching 357.5° from above (3 runs in each environment):** 360° is a stable equilibrium; the arm hangs towards 360° in the gap, and since it does not bear on the gear, neither events nor d^ show anything (e +2.5°). Extending the probing band to ±1° at 360° has no effect on the grid (357.5° is outside the band); wide probing based on net torque breaks the with friction case (above).
- Common point: both are cases where the net torque is small relative to friction and the arm either does not load the gear, or loads it in a way the motor side cannot distinguish. An observability limit of an estimator working from motor signals only.

**PIL (board).** The search rule was moved into `firmware/src/control.cpp` (`kontrol::AyarEk`, `notes/esp32.md`). `gaps/pil_gaps.m`, 16 runs (175/185° 0.02 load frictionless and with friction, 347.5° 0.06 with friction, B1 base 179.25/179.5/180.75° in both environments):

- H7 PIL 14/16, MATLAB 14/16 (the two lost are 347.5°: a limit on the board too).
- 175/185° frictionless: no cycle on the board either (App 0.17–0.18°, e ±0.08°).
- Board–shadow discrete decisions identical 16/16, largest |du| 4.6e-7 N·m, 0 losses, board error counters 0.
- The old PIL (`6_esp32/pil.m`, 84 runs) gives 84/84 with the new firmware, decisions identical, |du| ≤ 3.6e-7 (no regression).
- Note: in the 179.5° frictionless run without load the search also kicked in once (−0.05°); H7 was not affected.

---

## B1-L. Comparison with motor-signal-only estimators from the literature, and robustness (2026-11-22)

**Why.** All baselines in B1 are patent rules. This answers the reviewer question "why didn't you compare with the observer/estimator methods in the literature?". Because of the publication goal, every possible objection was also tested separately (below, "Reviewer questions").

**Rebuilt methods** (`arm_sim.m`, `p.yuzKes`, off by default; regression in 9 configurations θ and u difference 0):
- **L1 `momentum`:** the torque part of the virtual sensor of Ruderman–Iwasaki 2016 *TIE*. Generalised momentum observer r = L(J_M w − ∫(u − b_M w + r)), r → −d. Gear torque = −r − sign(ŵ)·F_cN (while moving). Face = sign, hysteresis threshold. Speed: encoder difference (as in the paper) or the observer ŵ.
- **L2 `sta`:** Ruderman–Fridman 2019 *TCST*, model-free super-twisting differentiator (equations 5–6), k2 = 1.1 L, k1 = 2.028 √k2. The PDF text reads "k1 = 2.028 k2"; for the units to work, the root sign must have been lost in text extraction. The paper applies the method offline on a recording; here the online rule is: |e| > threshold and sgn e = −sgn ŵ (sudden deceleration) → face = sgn ŵ. **L2 + excitation:** step S1 of the paper, U sin(2πft) for 1 s at rest in the 180° band, integral frozen, at most 3 times.
- **L3 `edilgen`:** the rule of Neubauer 2015 *Mech. Sci.*, s = sign(u) at rest.
- **Ablation `olay`:** our estimator without probing.

**Scripts.** `7_comparison/b1_literature_baseline.m` (B1 scenarios/criteria; `B1L_SOGUK`: initial belief reversed, `B1L_MOMEK`: large thresholds for L1), `b1l_summary.m`, `b1d_robustness.m` (`B1D_SURT`: fine sweep of friction knowledge), `b1d_summary.m`, `b1l_sta/sta_detection.m`. Logs: `b1l_log.txt`, `b1ls_log.txt`, `b1lm_log.txt`, `b1d_log.txt`, `b1dS_log.txt`, `b1l_sta/sta_detection_log.txt`. Check: the `olay+yok` row reproduced B1 exactly (210/210, B12 0.989 / 0.985); STA settings that never trigger give 60/210 = the fixed table rule in B1.

**1. Main table** (H7 / 210, base+a1+a2+c+d, 3 seeds; baselines with the best setting in their favour):

| Method | Grid | With friction | Frictionless |
|---|---|---|---|
| L1 momentum | L {30,100,300} × threshold {0.005..0.03} × speed {difference, ŵ} | 138 (base 0/42, App 6.6°: face hunting) | 210 |
| L1, threshold ≥ F_s (`b1lm`) | threshold {0.045..0.15} | 186 (best threshold = F_s = 0.06) | 210 |
| L2 STA | L {10,30,100,300} × threshold {3,10,30} q_M | 71 | 49 |
| L2 STA + excitation | 4 STA settings × U {0.03, 0.06, 0.12} × f {2, 5} Hz | 22 | 46 |
| L3 sign(u) | – | 96 | 210 (hunt 376) |
| event (ablation) | – | 210 | 210 |
| event+probing (ours) | – | 210 | 210 |
| event+probing + θ* search | – | 210 (B12 0.990) | 210 (0.987) |

- L1 with speed from the encoder difference gives hundreds of face changes per second in the AS5600 noise at L = 100–300 (hunt 229–1242). Calm with ŵ.
- A large threshold raises L1 to 186, but only if F_s is known (the best threshold is exactly F_s). Our difference is not only a large threshold: F_c while moving, the ±F_s interval at rest, and persistence (N_per). The remaining difference is in base and a1 (30/42 vs 42/42).

**2. Cold start (initial belief reversed, `b1ls`).** event 210, event+probing 210, L1 best 163, lenze 168, panasonic 108, toyoda 60, sign(u) 126, STA 69, STA+excitation 45 (with friction). Frictionless, the patent rules and L1 give 210, STA ≤ 56. The arm starts from the middle of the gap and the contact event in the first motion corrects the wrong belief.

**3. Why L2 does not work: detectability (`sta_detection`).** Criterion: max|e| within ±10 ms of the impact / the 99th percentile of samples ≥ 50 ms away from transitions (no threshold, in favour of the estimator).
- Positive control (the example in §III-D of the paper; m2, stiffness and damping are not given in the paper and were assumed): the peak is distinct only with hard contact (√(k/m1) = 7500 rad/s) + 0.1 ms sampling + no quantisation (44×, 3.6×). At 750 rad/s, or 1 ms, or 12-bit quantisation, the ratio is ≈ 1.
- Our plant (√(K_s/J_M) = 52.7 rad/s): 3 scenarios × 2 friction settings × Ts {0.1, 1} ms × {12, 16, 20} bits × noise, median of the ratios 0.6–1.8; a single outlier 11.6 (20 bits, 0.1 ms, noise-free, single impact). With the AS5600 + 1 kHz it cannot be distinguished under any condition.
- Interpretation: STA's assumption is "the impact is an impulse-like disturbance". The soft gear (K_s = 10 N·m/rad) and the arm falling slowly through the gap at 180° stop the impact from being an impulse; at 1 kHz the discrete STA's own chattering (≈ k2·Ts²) sets the floor. The paper itself leaves "sensitivity to low sampling and quantisation" to future work; this result is the answer to that question for our plant.

**4. Robustness (`b1d`, `b1dS`), H7 correct / reversed start, plant with friction:**

| Condition | event | event+probing | L1 (L100 e0.06 ŵ) | lenze 0.03 | sign(u) |
|---|---|---|---|---|---|
| AS5600 (canonical) | 210 / 210 | 210 / 210 | 186 / 210 | 120 / 168 | 96 / 126 |
| encoder 0.017° | 180 / 204 | 207 / 210 | 183 / 180 | 117 / 165 | 102 / 123 |
| encoder 0.068° | 165 / 138 | 198 / 210 | 189 / 198 | 114 / 162 | 105 / 129 |
| J_MN × 0.8 / × 1.2 | 210 / 210, 210 / 204 | 210 / 210 both | ≈ 186 / 210 | same | same |
| friction knowledge × 0 | 114 / 126 | 155 / 168 | 144 / 138 | – | – |
| × 0.25 | 131 / 143 | 180 / 168 | 144 / 138 | – | – |
| × 0.5 | 198 / 210 | 210 / 210 | 144 / 138 | – | – |
| × 0.75 | 210 / 210 | 210 / 210 | 160 / 160 | – | – |
| × 1.1 | 210 / 204 | 210 / 210 | 186 / 210 | – | – |
| × 1.25 | 210 / 185 | 210 / 210 | 186 / 210 | – | – |
| × 1.5 | 165 / 160 | 159 / 138 | 198 / 192 | – | – |
| × 2 | 38 / 36 | 41 / 22 | 210 / 197 | – | – |
| frictionless plant, knowledge 0.04/0.06 | 4 / 6 | 52 / 29 | 210 / 210 | – | – |

In the frictionless plant (encoder rows) event and event+probing are always 210; L1 117–198, 84 at 0.068°.

**Findings.**
1. **Literature baselines:** with a gear with friction at 180°, none of them reaches 210 (best L1, knowing F_s, 186). With a frictionless gear L1 and the patent rules also give 210, so the contribution is again in the gear with friction (same result as B1).
2. **The contribution of probing is not visible with the AS5600**, neither in the B1 scenarios nor in the cold start (consistent with the old `5_planning/face_estimator_as5600`: there too event alone gave 42/42, only 38/42 at 0.017°). The contribution is **with a coarser encoder and a wrong start**: at 0.068°, event 165 / 138, event+probing 198 / 210. In the paper probing should be presented as "a safety net against a cheap encoder and a wrong start", not as mandatory with the AS5600.
3. **Friction knowledge is the main hardware risk.** The event+probing window: 0.5–1.25 times the true friction (210 with both starts). Overestimation is more dangerous (× 1.5: 159 / 138, × 2: 41 / 22): the friction interval swallows the true gear torque, no event ever forms, and probing's contact threshold (−F_cN) cannot see contact either. Underestimation is harmless down to × 0.5. **F_c and F_s should be measured before the experiment and given to the estimator on the low side (≈ 0.75 ×).** L1's fixed large threshold is more robust to this uncertainty (210 at × 2) but stays at 186 in the canonical case; combining the two approaches (e.g. threshold = max(F_s interval, fixed floor)) is an open option, not tried.
4. A ±20 % error in J_M has no effect.

### Reviewer questions and answers (for the work, not for the report)

1. **"There is no comparison with estimators from the literature."** There is: L1 (Ruderman–Iwasaki 2016), L2 (Ruderman–Fridman 2019, with and without excitation), L3 (Neubauer 2015), with grids in their favour, with the same sensors, and also with a cold start.
2. **"You set up STA wrong."** Positive control: in the paper's example, with hard contact + fast sampling, the peaks are distinct; in our plant they are not at any resolution/sampling. Why: soft gear + slow landing at 180° + 1 kHz. Limit: in the positive control, m2/stiffness not given in the paper were assumed.
3. **"The only difference of the event mode is a large threshold."** L1 was given thresholds above F_s: the best is 186/210 (threshold = F_s), event 210.
4. **"Probing is unnecessary."** With the AS5600, yes, it does not change the result in the scenarios tested. It is needed with a coarse encoder and a wrong start (0.068°: 138 → 210). This should be written honestly.
5. **"Will it work on real hardware?"** The simulation has AS5600 quantisation + noise + delay, INA228 measurement, a current loop, Coulomb + static friction; the estimator makes the same decisions as MATLAB on the ESP32 board in PIL. Not in the model: nonlinear tooth contact stiffness, position-dependent friction, motor cogging torque, friction changing with temperature. The largest known risk is friction knowledge (item 3): window −50 % / +25 %. Not yet tested: position-dependent/varying friction, cogging, Stribeck. (23 November update: tested in B1-M. Cogging ≥ 0.25 F_c and r known 40 % wrong are the main risks. AS5600 harmonic error and the Stribeck shape are harmless. Details in the B1-M section.)
6. **"Neubauer dropped the topic after 2015; maybe because it could not be solved."** On record: Neubauer has no robotics publications after 2017 and moved to transport/logistics (OpenAlex, `literature/expansion_2026-11-21.md`). The group (Gattringer, JKU Linz) continued backlash calibration in 2017. Their goal was industrial robot calibration; avoiding zero-torque poses was enough for them, so they had no need to solve the problem. There is no evidence for the claim "they dropped it because they could not solve it", nor for the opposite; only the facts are written. The Ruderman line continues to work on backlash, so the field is not abandoned; our gap (face at zero torque) has not been closed.
7. **"What if there is no result?"** The simulation side has already given results. Even if the estimator does not work on the hardware, the comparison itself (patent rules, literature methods, cost of preload, STA being inapplicable with a low-cost sensor, the friction knowledge window) is a publishable contribution; but the main claim is narrowed accordingly.
8. **"The motor side cannot see the output position inside the backlash (observability)."** (An objection seen in a blog post during the 23 November additional search, `literature/expansion_2026-11-21.md` §2.7.) We do not estimate the continuous position inside the gap but the discrete contact face. The face only changes in torque-transmitting transitions, and these transitions leave a trace in the torque observer on the motor side (event). In the only case that leaves no trace (zero gravity, no torque transmitted), probing actively queries the face. Observability is achieved by active, not passive, sensing.

## B1-M. Robustness under effects not in the model (2026-11-23)

**Why.** The worry "will it blow up on real hardware?" (round 61). B1-D tested known uncertainties (encoder, friction knowledge, J_M). Here plant and sensor effects the estimator knows nothing about are tested. Goal: measure the risk before ordering parts, and write the go/no-go criteria of the identification experiment in numbers.

**Method.** Four plant/sensor options, off by default, were added to `arm_sim.m` (under the heading "Model dışı etkiler", unmodelled effects). Regression against the old version (9c2379a) in 9 configurations, θ and u difference 0.
- cogging: `cogA sin(12 N φ + faz)` is added to the motor torque. 0.004 / 0.01 / 0.02 N m on the arm side (= 0.1 / 0.25 / 0.5 F_c), 0.13 / 0.33 / 0.67 mN m on the motor shaft.
- Stribeck shape: in the plant v_s 0.01 or 0.2 rad/s (default 0.05), F_s/F_c 1 or 2 (default 1.5). The estimator knows 0.04/0.06.
- position-dependent friction: friction × (1 + a sin(Nφ + faz)), once per shaft turn, a = 0.2 / 0.4 / 0.6.
- angle-dependent backlash: r(θ) = r (1 + b sin(r_K θ + faz)). r_K = 1 output gear eccentricity, r_K = 6 pinion assumption. b = 0.2 / 0.4. The estimator and the offset know r_N = r as a constant.
- AS5600 harmonic error: E sin(ψ + f1) + E/2 sin(2ψ + f2) is added to the shaft angle measurement. E = 0.25° / 0.5° / 1° (the system INL in the datasheet, ±1° without magnet displacement).
- combined: cogging 0.25 F_c + a 0.4 + b 0.2 (r_K 1) + E 0.5°.

The phases depend on the seed. Setup, scenarios and the H7 criterion as in B1-D (AS5600 canonical, 5 scenarios × 14 × 3 seeds = 210, correct/reversed start). The only difference: the final face is read from the sign of the gear torque. With r varying, the old delta ≥ r criterion is misleading (column "d" in the log; in the check row the two are equal). Script `simulation/7_comparison/b1m_unmodeled.m`, summary `b1m_summary.m`, log `b1m_log.txt`.

**Worst cell for event+probing (plant × start, /210):**

| Effect | mild | medium | severe |
|---|---|---|---|
| cogging (0.1 / 0.25 / 0.5 F_c) | 210 | 186 | 66 (115 in the frictionless plant) |
| Stribeck (v_s 0.01 / 0.2; F_s/F_c 1 / 2) | 210 / 210 | 210 | 183 (F_s/F_c 2) |
| position-dependent friction (a 0.2 / 0.4 / 0.6) | 210 | 201 | 190 |
| r(θ), r_K 1 (b 0.2 / 0.4) | 185 | 84 | |
| r(θ), r_K 6 (b 0.2 / 0.4) | 210 | 84 | |
| AS5600 harmonic (0.25° / 0.5° / 1°) | 210 | 210 | 210 |
| combined medium | with friction 123, frictionless 182 | | |

Comparison (same worst cell): momentum (L1) worse in every condition (117 even in the check). lenze 120 in the check, slightly better than event+probing under severe cogging and combined frictionless (81 / 190), equal under r(θ) b 0.4 frictionless (84). All methods degrade under the same effects. In no condition does a baseline clearly beat the estimator.

**Type of failure** (event+probing, |e| mean over the last 1 s): |e| > 1.5° wrong-face trace, 0.5–1.5° position shift, |e| ≤ 0.5° but e_max > 1° oscillation.
- **r(θ) b 0.4:** almost all failures are shifts (frictionless 0/252 wrong-face traces, mean |e| 0.6°; with friction 3/141). **The estimator finds the face correctly.** The offset table, however, uses r_N, so the arm sits shifted by (r − r_N). So the problem is not face estimation but the table's knowledge of r. At r_K 1, r(θ) is almost constant around θ ≈ 180°, so this is really the case "r known up to 40 % wrong". If r is known within ±20 % there is no problem (210 frictionless).
- **cogging 0.25 F_c (with friction):** of 40 failures, 24 are wrong-face traces and 12 shifts. Cogging masks the separation of the gear torque from the friction interval (the event comes either late or wrong). At 0.5 F_c every method collapses, even in the frictionless plant (mostly shift + oscillation: cogging pulls the motor into a detent, and position control cannot reach that precision).
- **position-dependent friction and F_s/F_c 2:** few, mixed (half wrong-face traces). Behaves like a local violation of the friction knowledge window (B1-D, 0.5–1.25×).
- **AS5600 harmonic error has no effect up to 1°.** The error on the shaft side is divided by 30 after the gear (≤ 0.033° on the arm side), and the event looks at the speed/torque trace, not at the absolute angle.
- **combined medium (with friction 123):** effects that are harmless or mild one by one give a clear degradation together (69 wrong-face traces, 73 shifts). The largest share is most likely the combination of cogging 0.25 F_c (186 alone) and r ±20 % (185 alone). Leave-one-out was not tried.

**Draft go/no-go criteria** (to be measured in the identification experiment; all on the arm side and for the B1 scenarios):

| Measured | Go | Caution (needs a measure) | Stop / change hardware |
|---|---|---|---|
| Backlash r and its variation with angle | r_N within ±20 % of the true r, at every angle (or an r(θ) map in the offset) | ±20–40 % without a map: an r(θ) map should be measured and put into the offset table (B1-M addendum: the shift disappears completely) | (no stop needed; with the map at ±40 % it stays at 192–194 in the plant with friction) |
| Cogging amplitude | ≤ 0.2 F_c (≲ 0.27 mN m on the motor shaft; B1-M addendum: 0.125–0.2 all 210) | 0.2–0.25 F_c (186 at 0.25, sharp edge) | ≥ 0.5 F_c: change the motor or compensate cogging (not tried) |
| Position-dependent friction variation | ≤ ±40 % | ±40–60 % | not measured (> ±60 %) |
| F_s/F_c ratio | ≤ 1.5 (1 is safe too) | ≈ 2: retune the choice of F_sN | |
| F_c, F_s knowledge (B1-D) | 0.5–1.25 × true | | > 1.25× |
| AS5600 angle error | ≤ 2° (shaft; 208 at 2°, B1-M addendum) | | > 2° not tried |

**Limits.** (1) Each effect separately, the combination tested at a single point. (2) Cogging single harmonic and 12 periods per shaft turn. The real motor's period and amplitude should be measured. (3) r_K = 6 is an assumption (the last stage ratio is unknown). (4) For the AS5600, magnet displacement above ±1° was not tried.

**Open questions (for the user):** (a) If r(θ) is known (offset with an r_N(θ) map), does the shift disappear? That would be direct evidence for the claim "the problem is in the table, not in the estimator". (b) Leave-one-out under the combined condition: which effect dominates? (c) AS5600 2° (magnet displacement). (d) Fine sweep of cogging 0.1–0.25 F_c. Cogging compensation would be a new method; it is not entered without asking.


### B1-M addendum. Runs for the open questions (2026-11-23, round 66)

**Change.** In `arm_sim.m`, `p.rN` can now take one value per simulation (1 × n) (`sOf.*rN`). Regression against 59421c6 in 9 configurations, θ and u difference 0. Also, an r_N = r·1 vector gives exactly the same result as the scalar. Script `b1m_unmodeled.m` (`B1M_EK=1`, prefix `b1mE`), summary `B1M_ONEK=b1mE b1m_summary`, failure type in a new permanent script `b1m_failure_type.m`, log `b1mE_log.txt`. Setup as in B1-M: 5 methods, two plants, two starts, seed-dependent phase.

**(a) r(θ) map in the offset.** r_N = r (1 + b sin(r_K θ_target + faz)), i.e. the table reads the true r(θ) at the target angle. This is an approximation: sufficient at steady state since θ ≈ target, while during transitions the table uses the r at the target.

| event+probing, worst cell /210 | no map (B1-M) | with map |
|---|---|---|
| r_K 1, b 0.2 | 185 | 210 |
| r_K 1, b 0.4 | 84 | 194 (frictionless 210) |
| r_K 6, b 0.2 | 210 | 210 |
| r_K 6, b 0.4 | 84 | 192 (frictionless 210) |

With the map **the shift disappears completely** (shift 0/420, in every condition). All 27–28 remaining failures at b 0.4 in the plant with friction are wrong-face traces, mean |e| 1.9–2.1°. This directly confirms the claim "the r(θ) failure in B1-M comes not from the estimator but from the offset table's knowledge of r". The small remaining share is specific to the plant with friction: a ±40 % variation in r changes the event window (the time the gear spends in the gap). Tolerable as a single effect.

**(b) Combined medium, leave-one-out** (event+probing, worst cell /210; combined: with friction 123, frictionless 182):

| Effect removed | with friction | frictionless |
|---|---|---|
| cogging 0.25 F_c | **186** | 210 |
| position friction a 0.4 | 169 | 182 |
| r(θ) b 0.2 | 155 | 210 |
| AS5600 0.5° | 127 | 185 |

**The dominant effect is cogging.** Removing it raises 123 to 186 in the plant with friction. This value is at the same level as the 186 obtained with cogging alone. Next come position-dependent friction and r(θ). The AS5600 error's share is negligible (123 → 127). In the frictionless plant removing position friction changes nothing (182), because there is no friction to multiply. This is also a check. There the degradation is caused by cogging and r(θ) together: removing either gives 210. Failure type (with friction): with cogging removed, 21 wrong-face traces, 16 shifts; with r(θ) removed, 54 wrong-face traces, 34 shifts.

**(c) AS5600 harmonic 2°** (E1 2°, E2 1°; magnet displacement): event+probing 208/210. In the plant with friction there are 2 wrong-face traces with the reversed start in scenario d. Frictionless 210. Since the shaft error is divided by 30 after the gear, 2° also counts as no effect. Comparison: momentum 126, lenze 111.

**(d) Fine sweep of cogging** (0.125 / 0.15 / 0.175 / 0.2 F_c): event+probing 210/210 in both plants. The event method drops to 203 at 0.2 F_c in the plant with friction. The 0.25 F_c value in B1-M was 186. So **the threshold is between 0.2 and 0.25 F_c and the edge is sharp.** The go threshold was raised from 0.1 to 0.2 F_c (≈ 0.27 mN m on the motor shaft).

**Go/no-go table updated** (the r, cogging and AS5600 rows in the table above). The main risk ranking for the hardware is now: (1) cogging, must be measured, must be ≤ 0.2 F_c; (2) if r varies by more than ±20 %, an r(θ) map must be measured and put into the table; (3) combined effects. Cogging and r, each safe on its own, together break even the frictionless plant, so cogging and r(θ) should be measured together in the identification experiment.

**Limits.** The map is read at the target angle (approximate during transitions). For the combination only a single point and single removal were tested; no pairwise interaction sweep. Cogging still single harmonic.


## B1-G. Joints with near-zero net torque (2026-11-23, round 67)

> **Sign error fixed (2026-11-24, round 68).** In the first runs (065880c, abf9117, 84af864) the a1 impulse and the a2 constant load were applied in the `-s0` direction. In the arm equation the disturbance enters as `+d` and the static gear torque is `mgl sin θ − d`, so `-s0` pressed the arm onto its face. In B1-M the sign was `+s0`. The script was fixed (c7b6373). All B1-G batches (1, 2a, 2a-ε, 2b, 3) were rerun with the fixed script (one chain, 10 parallel MATLABs). The tables and interpretations below are from the new run. The base, c and d scenarios have no disturbance, and their numbers came out the same within noise (±1–2).

**Why.** All B1 scenarios were on the vertical arm: gravity presses the arm onto a face everywhere except around 180°. The extension plan (approved by the user, order 1 → 2a → 2b → 3) asks about joints where the net static torque is close to zero at every angle: horizontal joint, counterweight, spring balancing, external disturbance.

**Common setup.** As in B1-M: 5 methods, plant with friction and frictionless, 3 seeds, AS5600 canonical, P-PI, INA228 torque measurement, observer speed. Scenarios base / a1 impulse / a2 constant load / c approach / d reversal. A sixth method was added: the **probing at every angle** variant of event+probing (`yokBant = pi`, the band covers every target). In the default variant the band is 180° ± 1°. Script `simulation/7_comparison/b1g_net_torque.m` (`B1G_SEN`, `B1G_PARCA`/`B1G_NPAR`), summary `b1g_summary.m` (`B1G_ONEK`).
- **Criterion (new):** |e| ≤ 0.5° and e_max ≤ 1° (last 1 s), and in addition the estimator's final face (`o.yuzSon`) must equal the sign of the plant's true gear torque over the last 1 s. If no gear torque occurred in the last 1 s (arm free in the gap), the face is undefined: it does not count as H7 and is counted separately in the log as "contactless".
- **`yokTorkEsik`** fixed at 0.0042 N m (mgl sin 1° of setup D's vertical arm). It is only used in `yokBolge = 'tork'` mode, and neither variant is in that mode. But since its default drops to 0 when mgl = 0, it was fixed at the B1 value to leave no ambiguity.

### Scenario 1. Horizontal joint (mgl = 0)

mgl = 0 in the plant, and the estimator also knows mglN = 0. No code change. Targets 45 / 120 / 180 / 270°, ± approach (8 targets). Initial belief: correct = direction of the first motion (the motor pushes the arm that way). Impulse and constant load opposite to the first face. Cell /120 (5 scenarios × 8 × 3 seeds). Log `b1g1_log.txt`.

| H7 /120 (correct / reversed) | with friction | frictionless |
|---|---|---|
| event | 24 / 24 | 24 / 24 |
| event+probing | 25 / 24 | 24 / 26 |
| event+probing every angle | 24 / 24 | 24 / 28 |
| momentum | 24 / 24 | 24 / 24 |
| lenze | 24 / 24 | 24 / 24 |
| passive | 24 / 0 | 24 / 24 |

**All methods pass only in a2 (constant load): 24/24. The other four scenarios fail almost completely.** Most failures are "contactless": 96–137/240 in the plant with friction, 167–192/240 frictionless (excluding passive). In contactless runs the position criterion almost never holds: only 7 of 1599 contactless runs have |e| ≤ 0.5°. e spreads to ±3° (≈ ±2r) and is still changing within the last 1 s. The a2 load is `+s0`, i.e. opposite to the first contact face. Since the arm is free in the gap before the load arrives, no "face flip" is seen in the disturbance window: the load presses the arm directly onto the −s0 face and every method finds this face. The passive method's a2 result in the plant with friction depends on the initial belief. In the first (wrong-sign) run it passed only with the "reversed" start, now only with the "correct" one: when the direction of the load changed, which start agrees with the load also changed.

**Why (single-run trace, event+probing, with friction, 45°, correct start).** The motor stops at the target. The arm, however, moves back and forth from one face to the other inside the gap like a free mass: e between 0.4° and 3°, period about 4 s. In the last 4 s the contact fraction is 1.4 %, and the estimator does not change the face even once. The same holds in the frictionless plant. The reason is that the plant has only viscous bearing friction on the arm side: bL = 1e-4 N m s/rad, with J_L a time constant of about 36 s. Coulomb friction is only on the motor side. With no torque pressing the arm onto a face, a gear impact throws the arm back and the arm remains almost undamped.

**Interpretation.** Here the problem is not face estimation but the absence of a face to observe. If the arm does not rest on a face, no information on the motor side can give the arm's position in the gap. This is the limiting case of the observability objection (reviewer question 8). The differences between methods are at noise level. Probing at every angle does not help either: probing asks "contact or gap?", but while the arm floats freely, either answer becomes invalid within a few seconds. a2 passing shows the opposite: when a small but persistent torque (0.02 N m ≈ 0.5 F_c) presses the arm onto a face, every method (including passive) is correct at every target. The passive method's different behaviour in the frictionless plant (only 8 contactless, but 132 position failures, mean |e| 1.07°) comes from the method itself: the choice s^ = sign(u) keeps pushing the arm onto a face and creates a chattering contact.

**Conclusion (scenario 1).** On a horizontal joint these estimators are meaningless on their own. A persistent torque pressing the arm onto a face is needed. This torque can come from mechanical preload (B2, scissor gear), or from control: holding the motor with a constant torque difference large enough to keep the arm resting on a face. The latter is a new method, outside the plan, and was not tried without asking. **Model limit:** Coulomb friction on the arm side (bearing) is not in the plant. In a real joint the arm stops somewhere instead of oscillating in the gap. Then too the arm stays not on a face but at some position in the gap, and the error can reach 2r. The conclusion does not change, but the form of the failure does (constant shift instead of oscillation). Testing this requires adding arm-side friction to the plant. That is a code change and outside the plan. (Done with the user's approval, below in scenario 1b.)

### Scenario 1b. Horizontal joint + arm bearing friction (2026-11-24, round 69)

**Code.** `p.FcL` and `p.FsL`, off by default, were added to `arm_sim.m` (FsL defaults to FcL). Smoothed Stribeck friction enters the arm equation in the same form as on the motor side: (FcL + (FsL − FcL) e^−(θ'/v_s)²) tanh(θ'/v_eps). The same v_s and v_eps are used. The estimator does not know about it. Regression against e375aa7: in 9 configurations θ and u difference 0, and an explicit `FcL = 0` is also identical. Scenario `B1G_SEN=1b`, prefix `b1g1b`, log `b1g1b_log.txt`.

**FcL values:** 0.001 / 0.004 / 0.01 N m, i.e. 2.5 / 10 / 25 % of the motor-side F_c. FsL = 1.5 FcL, the same F_s/F_c ratio as on the motor side. Rationale: the friction of a small ball bearing in the arm bearing is of order 10⁻³ N m. The upper value represents a sealed or greased bearing and stays at half the a2 load (0.02 N m), so a2 can still press the arm onto a face. Everything else as in scenario 1.

**Prediction confirmed: the arm does not oscillate, it stops somewhere in the gap and the error reaches up to 2r.** With the event-based methods the arm is at rest over the last 1 s in 240/240 runs (e_max − |e| ≤ 0.05°). The number of contactless runs is as large as in scenario 1 or larger: 144–192/240 in the plant with friction, 176–192/240 frictionless. In runs at rest but contactless, |e| spreads between 0 and ≈ 2r. The upper end is 2.79° with friction, 2.99° frictionless (2r = 3°), mean 0.9–1.5°, runs exceeding the limit (0.5°) 96–144/192. The form of the failure changed (constant shift instead of oscillation), the conclusion did not.

| H7 /240 (both starts) | FcL 0.001 w/ fric. | frictionless | FcL 0.004 w/ fric. | frictionless | FcL 0.01 w/ fric. | frictionless |
|---|---|---|---|---|---|---|
| event | 48 | 48 | 48 | 48 | 72 | 48 |
| event+probing | 48 | 48 | 48 | 48 | 72 | 50 |
| event+probing every angle | 48 | 48 | 48 | 48 | 72 | 64 |
| momentum | 48 | 48 | 96 | 48 | 144 | 48 |
| lenze | 72 | 48 | 192 | 48 | 225 | 48 |
| passive | 140 | 68 | 168 | 52 | 190 | 93 |

(48 = a2 only, as in scenario 1: the persistent load presses the arm onto a face.)

- **The event-based methods are not rescued.** At FcL 0.01 with friction only c (approach) with the "correct" start rises to 24/24. In these runs the arm stops in contact (which face it stops on was not examined separately). Probing at every angle slightly reduces the error in runs at rest (FcL 0.004 frictionless largest |e| 2.97° → 1.74°), but hardly changes H7.
- **The command-based methods (lenze, passive) and momentum gain in the plant with friction as FcL grows.** Lenze 225/240 at FcL 0.01. A single-run trace (FcL 0.004 and 0.01, base, 45°, correct start; lenze versus event) shows the mechanism. As the integrator leaning on motor friction slowly discharges, u changes sign (+0.06 → −0.03 → −0.06 N m). Lenze flips s^ at u < −0.03. The offset shifts by 2r, the motor crosses the gap and bears on the other face (δ = −1.02 r and −1.05 r). What holds the arm on this face is **the stiction of the arm bearing**: τ_s = −0.0056 N m (FsL 0.006) and −0.012 N m (FsL 0.015). The result is a persistent contact and a correct face, e 0.06–0.18°. The event estimator stays at s^ = +1 in the same situation. The motor cannot overcome F_s and stops at δ = 0.86 r, without contact. e 0.22° passes the position criterion but the face is undefined, so it does not count as H7. Since the event threshold (`tauEsik` 0.015 N m) is above or equal to FsL, the contact torque that arm friction can carry never appears to the estimator as an "event".
- **This gain is unfounded.** What Lenze does is in fact a spontaneous "preload by control": the motor rests the arm on a face and the arm friction provides the reaction. This only works if the bracing torque stays below FsL. FsL is unknown and changes over time. With a frictionless motor (u goes to zero at steady state) it never forms: lenze there gives 48/240 at every FcL. Passive's low H7 in the frictionless plant comes from the criterion: in runs at rest and contactless |e| is only 0.02–0.11°. The arm sits at the target but there is no gear torque, so the face is undefined.

**Conclusion (scenario 1b).** Arm-side friction does not change the verdict of scenario 1: on a horizontal joint there is no net torque pressing the arm onto a face, and face estimation is meaningless on its own. Friction only changes the form of the failure. The arm does not float, it stops somewhere in the gap, with a steady-state error between 0 and 2r, on average about r. The apparent success of the command-based rules in the plant with friction comes from an accidental preload leaning on arm friction. This foreshadows the limit of preload by control: with a single motor, the reaction to a bracing torque can only come from a torque on the arm side (friction, load, gravity).

### Scenario 2a. Counterweight (mgl × 0.1 and × 0.05)

In the plant mgl is 0.1 and 0.05 times that of D's vertical arm (0.024 / 0.012 N m, i.e. 0.6 and 0.3 times F_c; the torque is within the friction interval at every angle). The mglN known to the estimator in three cases: correct, × 0.5, × 1.5. No code change. Targets and scenarios as in scenario 1. Initial belief by the B1 rule: correct = sign(sin target), at 180° the direction of the first motion. Impulse and load in the +s0 direction: the impulse knocks the arm off its face, the load tries to flip the face (0.02 N m). Two runs were made: exact 180° target (`b1g2a_log.txt`), and with B1's 180° ε rule, i.e. target 180 − 0.5·Y (`B1G_EPS=1`, `b1g2ae_log.txt`). Cell /120.

| With ε rule, H7 /120 (correct / reversed) | ×0.1 w/ fric. | ×0.1 frictionless | ×0.05 w/ fric. | ×0.05 frictionless |
|---|---|---|---|---|
| event | 93 / 97 | 98 / 96 | 91 / 96 | 96 / 96 |
| event+probing (both variants identical) | 92 / 97 | 98 / 96 | 94 / 96 | 96 / 96 |
| momentum | 98 / 95 | 85 / 90 | 97 / 84 | 90 / 88 |
| lenze | 66 / 66 | 96 / 96 | 72 / 58 | 96 / 96 |
| passive | 30 / 51 | 91 / 90 | 35 / 61 | 96 / 96 |

(mglN correct. The ×0.5 and ×1.5 rows are the same within ±3. With an exact 180° target, event and event+probing give 90–96 in every cell, so the ε rule gains nothing here either.)

**Broken down by target** (event+probing, both starts, mglN correct):
- **45 / 120 / 270°: 180/180, in every plant, at both mgl, with or without the ε rule.** Even though gravity is as small as 30 % of F_c, it is enough to press the arm onto a face. The friction is on the motor side and does not hold the arm. The estimator also finds this face correctly. Contactless runs are almost nonexistent (0–3/240).
- **At these angles the a2 load really flips the face, and the estimator catches every flip.** The load is 0.02 N m, the static gear torque mgl sin θ − 0.02·s0. At mgl × 0.05 (0.012 N m) the load is larger than gravity at every angle: at 45 / 120 / 270° the true face changes in the disturbance window in 6/6 runs, and 6/6 are H7. At mgl × 0.1 (0.024 N m) it only flips at 45° (0.017 < 0.02). At 120° (0.021) and 270° (0.024) gravity holds against the load, the face does not change, again 6/6 H7. The a1 impulse (50 ms) never flips the face at these angles: the arm is knocked off, but gravity brings it back to the same face.
- **180°: only a2 (constant load) passes, 12/60.** There gravity is zero, so the load presses the arm onto its own face as in scenario 1. Base, a1, c and d give 0/6 at 180°. The ε rule does not help (7–14/60), and in the plant with friction it even drops a2 from 6 to 3–5. At mgl × 0.1 the torque given by a 0.5° shift is 0.024 · sin 0.5° ≈ 2·10⁻⁴ N m, i.e. 0.5 % of F_c. Too small to press the arm onto a face. In B1 (full mgl) the same shift gave 0.0021 N m. The failures are wrong face (11–46/60) or position error, mean |e| 1.2–2.3°.
- **The estimator's mgl error (±50 %) does not change the result.** The mgl·sin θ / K_s term in the offset is negligible at such small mgl. The face decision does not use mgl either.
- **The probing-at-every-angle variant is identical to event+probing here.** Outside 180° the face is already correct, so probing changes nothing. At 180°, as in scenario 1, there is no persistent face, so the answer of the probe does not hold.
- The command-based methods (lenze, passive) get worse in the plant with friction: when gravity stays within the friction interval, the sign of u no longer shows the face. The event-based estimator is not affected, because it accounts for the friction interval.

**Conclusion (scenario 2a).** On a counterweighted arm the estimator works as long as there is a net torque pressing the arm onto a face. Even if this net torque changes sign because of a load, the new face is found (a2). This torque can be as small as 30 % of F_c (the smallest value tried; the lower limit was not swept), because only on the arm side is there no holding friction. The failure, as in scenario 1, is confined to the point where the net torque vanishes (here 180°). The "dead band" around this point widens as mgl shrinks. Roughly, at angles where |mgl sin(θ − 180°)| ≲ a few 10⁻³ N m the face does not hold. The width of this band in angle was not measured.

### Scenario 2b. Spring balancing (residual torque ε sin 2θ)

**Code.** `p.yayE`, off by default, was added to `arm_sim.m`. −yayE·sin 2θ is added to the arm's equation of motion. Regression against 4f4c889: in 9 configurations θ and u difference 0, and an explicit `yayE = 0` is also identical. The sign check holds too: with mgl = 0 and yayE 0.04, the static gear torque is +0.040 at 45° and −0.040 at 135°. Plant mgl = 0. The estimator knows mglN = 0 and does not know about the residual (this term is not in the offset table).

**ε values:** 0.5 / 1 / 2 F_c = 0.02 / 0.04 / 0.08 N m. Rationale: the peak of the residual should be below, equal to and above the friction interval, so we can see whether it holds the face against friction. The targets are the same (45 / 120 / 180 / 270). For sin 2θ, 45° and 120° are at or near the peak. 180° is a **stable** zero: the residual acts like a spring pulling the arm back. 270° is an **unstable** zero: the residual pushes the arm away. Initial belief sign(sin 2·target), at a zero the direction of the first motion. Log `b1g2b_log.txt`.

**By target** (event+probing, two starts × 5 scenarios × 3 seeds = /30 per target-direction):

| | 45° / 120° | 180° (stable zero) | 270° (unstable zero) |
|---|---|---|---|
| 0.5 F_c with friction | 24 / 30 | 15 | 3 |
| 0.5 F_c frictionless | 24 / 30 | 29 | 6 |
| 1 F_c with friction | 30 / 30 | 24 | 6–7 |
| 1 F_c frictionless | 30 / 30 | 30 | 6 |
| 2 F_c with friction | 24 / 24 | 24 | 20–21 |
| 2 F_c frictionless | 30 / 30 | 30 | 6 |

- **At the peak angles (45 / 120): complete at 1 F_c; at 0.5 F_c only a2 is lost at 45° (0/6).** The same result as 2a: if there is a net torque pressing the arm onto a face, the estimator works. The loss at 0.5 F_c shows the converse: the residual's value at 45° (0.02 N m) exactly equals the a2 load (0.02 N m), the net static torque vanishes and the arm falls into the situation of scenario 1. The estimator stays on the wrong face in 6/6 runs. At 120° the residual is 0.017 N m and the load is larger: the face really flips in 6/6 runs and 6/6 are caught. At 1 F_c the load stays below the residual, so the face does not flip at the peak angles.
- **At 2 F_c the remaining loss at 45 / 120 comes not from the face but from the offset table.** The offset does not know the gear deflection caused by the residual torque (yayE sin 2θ / K_s). At 2 F_c this is 0.08/10 rad = 0.46°. The shift measured in the base scenario is −0.46° at 45° and +0.40° at 120°, i.e. exactly this value. In the frictionless plant the shift stays just below the 0.5° limit and all runs pass (mean |e| 0.43 / 0.38°). In the plant with friction, depending on the approach direction, scenario c or d crosses the limit (6/30 lost, all "position", face correct). As with r(θ), the problem is in the table's knowledge. It can be removed if the residual is measured and added to the table. (Tried and removed: below, "2b addendum".)
- **The stable zero (180°) mostly passes**, completely or nearly so in the frictionless plant. When the arm drifts from the target, the restoring residual presses it towards the motor. In the plant with friction, with small ε (0.5 F_c) it drops to half (15/30, 9 contactless).
- **The unstable zero (270°) almost always fails: 3–7/30, only a2 (constant load) passes.** The constant load stops the hunting by pressing the arm onto a face. Single-run trace (event+probing, frictionless, 1 F_c): the arm hunts between the faces. At seconds 1, 2, 3, 5 and 8, e is +1.0 / −1.4 / +1.8 / +2.5 / −3.3°, with δ at ±r each time. The estimator usually finds the final face correctly, but the arm does not stop at the target. This is the same phenomenon as the θ* "face hunting" in B1 (180° on the vertical arm). The only exception is 2 F_c with friction (20–21/30): there friction may be stopping the hunting. This was not verified.
- **Probing at every angle** reduces the number of "wrong face" cases at 0.5–2 F_c with friction (66 → 26, 12 → 1, 11 → 3). Most of these runs shift to a "position" error, and the H7 total only rises slightly (+6, +3, +9 out of 240; most of the gain at 270°, from 20–21 to 23–27 at 2 F_c).

**Conclusion (scenario 2b).** On a spring-balanced arm the deciding factor is the type of the zero. At a stable zero (restoring residual) the estimator works. At an unstable zero the arm hunts and no method solves this. If an external load exactly cancels the residual (a2 at 45° at 0.5 F_c), a peak angle also turns into a zero. At the peak angles, as the residual grows (≥ 2 F_c), the residual's deflection term must go into the offset table.

#### 2b addendum. The residual's deflection term in the offset (2026-11-24, round 69)

**Code.** `p.yayEN`, defaulting to 0, was added to `arm_sim.m`: the spring residual known to the estimator. yayEN·sin 2θ_ref / K_sN is added to the offset. Since the static gear torque is mgl sin θ + yayE sin 2θ, this is the deflection term that sits next to the mgl term. The term is used in the `yuzKes` and `yuzKural` offsets, in the reference that changes with `refYol`, and in the θ* shift. Regression against 1395a71: difference 0 in 9 configurations, and an explicit `yayEN = 0` is also identical. Pre-check (frictionless, 2 F_c, base): final shift at 45° −0.457° → +0.0015°, at 120° +0.402° → +0.0014°. Scenario `B1G_SEN=2bN`, prefix `b1g2bN`, log `b1g2bN_log.txt`. The yayEN known to the estimator in three cases like mglN in 2a: correct, × 0.5, × 1.5. Everything else as in 2b.

**Prediction confirmed: at 2 F_c in the plant with friction, the 6/30 "position" loss at 45 / 120° closes** (event+probing, /30 per target-direction):

| 2 F_c | 45° / 120° w/ fric. | mean \|e\| | 45° / 120° frictionless | mean \|e\| |
|---|---|---|---|---|
| no yayEN (2b) | 24 / 24 | 0.42 / 0.36° | 30 / 30 | 0.43 / 0.38° |
| yayEN correct | 30 / 30 | 0.12 / 0.11° | 30 / 30 | 0.02 / 0.02° |
| yayEN × 0.5 | 30 / 30 | 0.20 / 0.16° | 30 / 30 | 0.20 / 0.18° |
| yayEN × 1.5 | 30 / 30 | 0.26 / 0.24° | 30 / 30 | 0.25 / 0.22° |

- **A yayEN off by ±50 % is also enough.** The remaining shift is half the error (0.5 × 0.46 ≈ 0.23°) and stays within the 0.5° limit. In the plant with friction |e| does not go below 0.12°: the remainder is the position error left by motor friction, of the same order at 1 F_c (0.12°).
- **At 1 F_c and 0.5 F_c H7 does not change**, because there the deflection term (0.23° and 0.11°) was already below the limit. Only |e| shrinks (1 F_c frictionless 0.19 → 0.02°). At 0.5 F_c the a2 loss at 45° (24/30) stays as it was. That loss comes not from the offset but from the net torque vanishing (above).
- **180° and 270° do not change** (180° with friction 15 / 24 / 24, 270° 3 / 6–7 / 20–21; numbers the same as 2b within ±1). sin 2θ is zero there, and the term adds nothing to the offset. The face hunting at the unstable zero is not an offset problem.

**Conclusion (2b addendum).** On a spring-balanced arm the loss at the peak angles came entirely from the offset table. If the residual's amplitude is roughly known (±50 %), the table closes it. The problems at the zeros (270° hunting, the case where a2 cancels the residual) are not solved by the offset.

### Scenario 3. External disturbance on a joint with small net torque

**Setup.** The plant is the counterweighted arm of 2a: mgl × 0.05 and × 0.1 (0.012 / 0.024 N m), the estimator knows mglN correctly. Base scenario only, the disturbance starts at t = 3 s. Two types of disturbance:
- **dA, sine:** lasting 2 s, 1 / 5 / 25 Hz, amplitude 0.005 / 0.01 / 0.02 / 0.05 N m (0.12 / 0.25 / 0.5 / 1.25 times F_c).
- **dB, constant load:** 0.005 / 0.01 / 0.02 N m, from t = 3 s to the end.

The disturbances act in the +s0 direction, i.e. pulling away from the face gravity presses onto. Targets 45 / 120 / 180 / 270°, ± approach. Cell /24 (8 targets × 3 seeds). Log `b1g3_log.txt`, with the `b1g3_summary` detail table at the end.

**Question.** Does the disturbance flip the face, and if so, does the estimator catch it? The detail table leaves out the 180° targets (/36: 2 starts × 6 target-directions × 3 seeds) and gives four numbers:
- **flip:** in the disturbance window (3–5 s) the true gear torque took both signs.
- **persistent:** the final face is opposite to the first face.
- **catch:** in runs with a persistent flip, the estimator's final face is correct.
- **H7:** the usual criterion.

**Sine disturbance (dA): flips the face only temporarily, the estimator recovers in every case.**
- If the amplitude is larger than the gravity pressing the arm (mgl sin θ, 0.008–0.012 at × 0.05, 0.017–0.024 N m at × 0.1) and the frequency is 1–5 Hz, the face flips in the window. At × 0.05 this happens at 0.02 and 0.05 N m, at × 0.1 only at 0.05 N m. 36/36 in most cells. The exceptions are near the threshold: at × 0.05, 5 Hz, 0.02 N m, 33 with friction, 0 frictionless. At × 0.1, 5 Hz, 0.05 N m, 24 frictionless. At 25 Hz there is no flip at any amplitude: the arm's inertia filters out the disturbance.
- When the disturbance ends, gravity brings the arm back to the first face. No sine run has a persistent flip.
- **Event and event+probing give 36/36 H7 in every sine cell**, with or without a flip, in both plants. Momentum 33–36. Lenze and passive drop in the plant with friction: lenze 24–36 at × 0.05, passive 18–36 at × 0.05 and 9–36 at × 0.1. This comes from the same reason as in 2a: when gravity stays within the friction interval, the sign of u does not show the face.

**Constant load (dB): if larger than gravity it flips the face persistently, and the event-based estimator catches it.**

| dB (N m) | mgl × 0.05: persistently flipped /36 | caught (event / event+probing) | mgl × 0.1: persistent /36 | caught |
|---|---|---|---|---|
| 0.005 | 0 | – | 0 | – |
| 0.01 | 12 (45° only) | w/ fric. 6/12, frictionless 12/12 | 0 | – |
| 0.02 | 36 | 36/36, in both plants | 12 (45° only) | 12/12, in both plants |

- The load flips the face only where it exceeds mgl sin θ, i.e. at the expected threshold. At × 0.05, 0.01 N m only exceeds it at 45° (0.0085 < 0.01 < 0.0104). At × 0.1, 0.02 N m only exceeds it at 45° (0.017 < 0.02).
- Event and event+probing catch every persistent flip. **The only exception is a case very close to the threshold:** × 0.05, dB 0.01, 45°, plant with friction, catch 6/12. There the new net torque is 0.01 − 0.0085 = 0.0015 N m, i.e. 4 % of F_c. The other 6 runs miss H7 (H7 30/36). In the frictionless plant the same cell is 12/12.
- The command-based and momentum methods are worse with persistent flips. Example × 0.05, dB 0.01, frictionless: momentum 3/12, lenze 0/12. × 0.1, dB 0.02, frictionless: momentum 0/12. Passive 27/36 at 0.02 N m in the plant with friction.
- **At 180° only a constant load rescues the arm.** In the sine runs the 180° targets never pass (0/12; across all sine cells of event, event+probing and the every-angle variant only 1 run passes). A constant load, even at its smallest value (0.005 N m ≈ 0.12 F_c), gives 12/12 H7 with event+probing and 6–12/12 with event. This is the same as the a2 result in scenarios 1 and 2a: a persistent torque creates the face by itself at the zero point.
- The probing-at-every-angle variant is identical to event+probing here too.

**Conclusion (scenario 3).** A disturbance flips the face only when it exceeds the net torque pressing the arm. Fast (25 Hz) disturbances are filtered by inertia. Temporary flips (sine) do not disturb the estimator: when the disturbance ends the face comes back, and the event-based estimator is complete in both plants. Persistent flips (constant load) are also caught. A loss appears only at the threshold case where the new net torque is a few percent of the friction interval, in the plant with friction. This is the same as the general conclusion of B1-G: the estimator finds the face as long as there is one, and fails as the net torque that sets the face approaches zero.

### Preload by control: the limit with a single motor (2026-11-24, round 69; no code)

**Question.** The conclusion of scenario 1 suggested two solutions: mechanical preload (B2), or the motor bracing the arm onto a face with a constant torque difference. The latter was to be tried on the horizontal joint and at the zeros of 2a/2b (180°, 270°).

**Why it does not work with a single motor.** As long as the arm stays at rest, the arm equation makes the gear torque equal to the net external torque on the arm: τ_s = mgl sin θ + yayE sin 2θ − d, to which the stiction of the arm bearing can add at most ±FsL. The motor acts only through the gear. At the zeros the net external torque is zero, so the steady-state gear torque is limited to |τ_s| ≤ FsL. If the motor braces the arm onto a face with a larger torque, the arm accelerates and leaves the face. So with a single motor a persistent preload can only be set up if something gives the arm a counter-torque: gravity, an external load, or arm friction. At a zero only the last remains.

**Evidence (scenario 1b).** The Lenze rule's 192–225/240 in the plant with friction is an accidental preload that stays within this limit: the contact torque holding the arm is −0.0056 and −0.012 N m, limited by FsL (0.006 / 0.015). With a frictionless motor (u goes to zero at steady state) this contact does not form.

**Decision (user, 2026-11-24).** The work stays single-motor. Dual-motor electrical preload (a torque difference between two pinions, the dual-motor anti-backlash in the literature) needs a second motor, i.e. a hardware change, so it is out of scope. The way to remove backlash at the zeros remains mechanical preload (B2). The lesson for a single-motor system: face estimation is only meaningful while the net external torque is not small relative to the friction interval. The zeros must either be defined as regions to avoid or require mechanical preload.

#### Scenario 1d. Deliberate bracing against arm bearing stiction (2026-11-24, round 70)

**Question.** The only option left within the limit above (B): do the lenze effect from 1b on purpose. When the motor stops, brace the arm onto the face the estimator believes with a small τ_d, and let the stiction of the arm bearing (FsL) provide the reaction. The user said "let's make sure", so it was swept regardless of expectation.

**Code.** `p.dayama` (τ_d), off by default, was added to `arm_sim.m`; it only works with `yuzKes` on. Region: the net static torque known to the estimator |mglN sin θ_ref + yayEN sin 2θ_ref| ≤ `p.dayEsik` (0.0042 N m). On a horizontal joint that means every target. When the motor first stays at rest for `dayBekle` (0.5 s) (outside probing), bracing is switched in over a 0.5 s ramp and stays. s_of·τ_d/K_sN (extra spring compression) is added to the offset and s_of·τ_d as feedforward to the torque. A pure torque push was not used: the motor's own Coulomb friction (0.04 N m) is far above τ_d (≤ 0.018 N m), so the motor would never move. Because it is feedforward, the integrator does not fight the bracing. Regression against 5e76556: difference 0 in 9 configurations. An explicit `dayama = 0` is identical, and targets outside the region (arm D, 175/185°) are identical with bracing on. Scenario `B1G_SEN=1d`, prefix `b1g1d`, log `b1g1d_log.txt`. No lenze, because bracing only exists in the `yuzKes` methods.

**Sweep.** FcL 0.004 and 0.01 (FsL = 1.5 FcL). τ_d / FsL ratios 0.25 / 0.5 / 0.8 / 1.2 (FsL known correctly). Also, at ratio 0.8, the estimator's FsL × 0.5 and × 2 (true ratio 0.4 and 1.6). Plus FcL = 0 (frictionless bearing), assuming FsLN 0.006 and 0.015. In total 14 conditions × 5 methods × 2 plants × 2 starts × 5 scenarios × 3 seeds. Comparison baseline 1b (no bracing).

**H7 /240 (both starts together), baseline 1b → bracing ratio 0.25 / 0.5 / 0.8 / 1.2 / (0.8; FsLN × 0.5) / (0.8; FsLN × 2):**

| | event | event+probing every angle | passive |
|---|---|---|---|
| FcL 0.004 w/ fric. | 48 → 48 / 48 / 48 / 48 / 48 / 48 | 48 → 64 / 72 / 72 / 72 / 72 / 72 | 168 → 168 (all) |
| FcL 0.004 frictionless | 48 → 48 (all) | 48 → 48 (all) | 52 → 84 / 135 / 139 / 145 / 120 / 170 |
| FcL 0.01 w/ fric. | 72 → 69 / 49 / 48 / 48 / 59 / 48 | 72 → 72 / 72 / 72 / 72 / 72 / 63 | 190 → 207 / 203 / 188 / 183 / 207 / 176 |
| FcL 0.01 frictionless | 48 → 48 (all) | 64 → 64 / 64 / 63 / 48 / 64 / 48 | 93 → 163 / 186 / 199 / 179 / 171 / 180 |

Event+probing lies between event and the every-angle variant. Momentum is the same as 1b in every condition (96 / 48 / 144 / 48).

- **Bracing does not help the event-based methods.** The number of contactless runs barely changes with the ratio (144–192/240). The mean |e| rises slightly as the ratio grows (FcL 0.004 with friction, event 1.10 → 1.14°). Why (`b1g1d_direction.m`, `b1g1d_direction_log.txt`): in **all** contactless runs of the event and event+probing methods (with friction 2363 and 2296, frictionless 2631 and 2627), the arm stops **ahead of** the believed face: e·s^ > 0, mean |e| 1.0–1.15°. As the motor slows down, the arm slides forward in the gap on its own inertia and stops there by bearing friction. Since the motor can only push, bracing towards the believed face cannot bring the arm back. On the way to the target it just makes contact and pushes the arm a bit further. Pre-trial (FcL 0.01, event, 45°, with friction): at ratios 0 / 0.25 / 0.5 / 0.8 / 1.2 / 2, e = 0.22 / 0.26 / 0.29 / 0.34 / 0.41 / 0.54°, τ_s always 0. In these runs the correct face is the other one: the arm is beyond the target, and only a motor coming from the other face could push it back to the target.
- **The only winner is passive, and only with a frictionless motor.** Passive picks s^ = sign(u). When the arm runs ahead, the integrator flips the sign of u, s^ moves to the other face, the motor crosses the gap and catches the arm from the other face, and the bracing holds it there. Contactless runs drop from 183 → 7–108/240, and H7 rises from 52 → 84–170 and 93 → 163–199. But "wrong face" stays at 35–88/240. With a motor with friction, passive was never contactless anyway, the loss is wrong face. There bracing moves H7 within ±20.
- **The expected "the arm escapes when τ_d > FsL" was not seen.** Ratio 1.2 and FsLN × 2 (true ratio 1.6) are not clearly different from 0.8. Since bracing is position-based, it limits itself: the motor is held at the target, and if the arm overcomes stiction it only slides until the spring relaxes. This slide is (τ_d − τ_s)/K_s ≤ 0.024/10 rad, i.e. at most 0.14°. So not knowing FsL does not break the method. The problem is that the method is working on the wrong face to begin with.
- **FcL = 0 (frictionless bearing):** nothing holds the arm, and it floats as in scenario 1. The results scatter within ±24 of scenario 1 in mixed directions (e.g. with friction, event 48 → 48 and 41, frictionless 48 → 48 and 72). In some conditions contactless runs turn into "position" failures (24–61), with no lasting improvement.

**Conclusion (scenario 1d).** Deliberate bracing against arm stiction does not rescue a single-motor horizontal joint. The reason is not the expected one (τ_d exceeding FsL). Position-based bracing turned out robust to FsL. The real problem is that the estimators do not know the face the arm stops on: on the way to the target the arm slides ahead of the believed face in every run, and since the motor holds the arm only by pushing, bracing on the wrong face never catches the arm. Bracing produces contact only when added to the method that already picks the face from the sign of u (passive) and with a frictionless motor, but the wrong-face rate stays high. This confirms in numbers the verdict of "Preload by control: the limit with a single motor": at the zeros, single-motor control cannot establish a persistent and reliable face. Practical lesson: on a horizontal or balanced joint, the target should always be approached from the same direction and the arm stopped at the target (one-way approach). That is a method separate from bracing, not tried here.

## B3. Backlash tracking (wear) with a full traverse probe (2026-11-24, round 71)

**Question.** If the r known to the offset table grows over time (wear), can it be tracked from motor signals alone? With what accuracy, in how many measurements, and with what effect on the hold error? (Second paper candidate. Competitors §F: Giovannitti 2022, gravity zero-crossing impulse at constant speed; Ruderman–Yamada–Fujimoto 2018, a deliberate LC with a relay. Ours is a slow two-way traverse between tasks, hanging straight down; it corrects the offset table online while the controller is running.)

**Why a new probe.** The old probe braked once the motor had travelled `yokD` (0.5°), i.e. it measured only the face, not 2r.

**Code** (`arm_sim.m`, all off by default, separate regression at each step: in 9 configurations θ and u difference 0, identical when the new flag is explicitly off):
- `p.rFn` (a34ac91): in the plant r(t) = r·rFn(t). The B spring of the scissor gear, the contact edge in the analysis and the ofsetYuz upper bound also use r(t).
- `p.rOlc` (34a570a): full traverse. The controller freezes. With a slow path follower (0.1 rad/s, PD 10 Hz, feedforward FcN) the motor goes first to the believed face, then to the other face, then back to the first face, comes back half the first traverse and is left in the middle. Contact: the gear torque estimate in the push direction, with the Stribeck friction model subtracted, exceeds 0.01 N·m. In addition the motor must have exceeded 0.8·v_R and 0.03 s must have passed since then. 2r̂ = average of the two traverses (travel − (τ_a + τ_b)/K_sN). "Consistent" if |travel_a − travel_b| ≤ 0.75°.
- `p.rGun`, `p.rNKahin` (e802c56) and the plausibility gate `p.rGunKapi` (next commit): 'mutlak' (absolute) rN += 0.5(r̂ − rN); 'fark' (difference) rN = rN0 + D, where D is the exponential average of the change relative to the first measurement. Only a measurement that is consistent and whose innovation (absolute: r̂ − rN, difference: r̂ − r̂₀ − D) is ≤ 0.3 rN is written. Oracle rN = the true r(t).

**Single-run traces (360° and 180°, fixed target; scratchpad, not in the repo).**
- **Why 360°:** at 180° the arm is unstable and falls during the traverse (e −4°/+5.9°, aborts). The suggestion in the plan was confirmed.
- **At 360° the only thing holding the arm in place is the stiction of the arm bearing FsL.** The restoring stiffness of gravity, mgℓ ≈ 0.24 N·m/rad, is very small next to the gear stiffness K_s = 10. When the contact torque exceeds FsL, the motor drags the arm by (threshold − FcL)/mgℓ. The measurement is shortened by this arm motion (negative bias).
- **FcL = 0:** the arm is a free pendulum in the gap (±0.8°, ~1.3 Hz, bL very small, does not die out). r̂ bias +0.33°, decreasing as r grows.
- **Threshold and speed:** a threshold of 0.005–0.0075 produces false contacts in the noise. v ≤ 2v_s gives false contacts from stick–slip, v = 0.2 drags the arm. Chosen 0.01 N·m / 0.1 rad/s.
- **Consistency:** the two-way traverse shows from the motor alone that the arm did not slip. Example: in an outlier measurement with an error of −0.87°, |travel_a − travel_b| = 2.64°.

**Task cycle** (`7_comparison/b3_r_tracking.m`, `b3_summary.m`, `b3_figure.m`; logs `b3_main_log.txt`, `b3_sens_log.txt`, `b3_180_log.txt`; figure `b3_r_tracking.png`). B1 canonical setting (D, P–PI r_gs 0.5, 1 kHz, AS5600 on the motor shaft, INA228, event+probing). 16 s cycle: 5 s wait at 0° (measurement), 4 s hold at 45° and at 120°. T = 80 s, 5 cycles, one measurement per cycle. Wear starts in the 2nd cycle and is linear to the end: r 1.5° → 1.875° (A = 0.25) or 2.25° (A = 0.5). Criterion: e = mean over the last 1 s of each hold; the last two cycles (75–100 % of the wear); H7 = |mean e| ≤ 0.5° and largest ≤ 1°; 3 seeds × 2 holds × 2 cycles = 12. In the first attempt the hold was 2 s; since the P–PI had not settled there, even the wear-free baseline came out at −0.06…−0.5°, so it was raised to 4 s.

**Result 1: main sweep, A = 0.5** (mean |e| over the last two cycles [°], H7/12).

| Plant (motor friction, FcL) | fixed rN | absolute | difference | oracle |
|---|---|---|---|---|
| fric., 0 | 0.43, 6 | 0.07, **12** | 0.30, 12 | 0.16, 12 |
| fric., 0.004 | 0.45, 6 | 0.17, **12** | 0.06, 12 | 0.15, 12 |
| fric., 0.01 | 0.47, 6 | 0.11, **12** | 0.28, 10 | 0.12, 12 |
| frictionless, 0 | 0.61, 3 | 0.12, **12** | 0.43, 9 | 0.001, 12 |
| frictionless, 0.004 | 0.58, 3 | 0.28, **12** | 0.25, 12 | 0.02, 12 |
| frictionless, 0.01 | 0.56, 6 | 0.21, **12** | 0.15, 12 | 0.04, 12 |

At A = 0.25 fixed rN is already 12/12 (|e| 0.13–0.30°): a 25 % growth of r does not break H7. The update still lowers |e|: absolute 0.02–0.27°, difference 0.03–0.23°.

**Interpretation.**
1. **Absolute mode gives 12/12 in every plant.** Fixed rN 3–6/12. It recovers most of the error from the growing r.
2. **The remaining error has two sources.** (i) Lag: one measurement per cycle and K = 0.5. At the end of the simulation rN − r = −0.2…−0.4°; ~0.15° of this is wear after the last measurement. (ii) Measurement bias: in the frictionless plant the oracle gets down to ~0.02° while absolute stays at 0.2–0.28°. In the plant with friction, bias and friction residue can cancel by chance, and absolute sometimes comes out better than the oracle (0.07 < 0.16). This should not be counted as a merit of the method.
3. **Difference mode only helps if the measurement bias is independent of r.** At FcL = 0 the bias shrinks as r grows, so it is bad (9/12). A single bad reference measurement can also spoil the whole run (first run before the gate, with friction + FcL 0.004: 8/12). **Default recommendation: absolute.**
4. **Arm motion (evaluation only, true θ):** on average per probe 0.2–0.3° (FcL 0.01), 0.55–0.6° (FcL 0.004, motor with friction), 0.8–1.0° (FcL 0). The probe measures "by leaving the arm inside the gap", not "without moving the arm". Since 0° is an off-task wait point this is acceptable, but it must be stated clearly in the paper.

**Result 2: sensitivity** (A = 0.5, with friction, FcL 0.004; absolute / difference, H7/12; in the same plant fixed 6, absolute 12).
- **INA228 noise 0.005 N·m:** 10 / 12. Torque noise increases the number of false contacts, but the gate keeps it limited.
- **FcN × 1.25:** contact is never found, 15/15 aborted → 6 / 6. A safe failure, rN stays fixed.
- **FcN × 0.75 and AS5600 noise × 3:** the torque estimate exceeds the threshold all the time, r̂ ≈ 0 (false contact). Since both directions are wrong in the same way, the consistency test does not catch it. **Without the gate**, absolute mode pulled rN to zero (|e| 1.9°, 0/12). **With the gate** no measurement is written → 6 / 6 (falls back to fixed).
- **Motor quantisation × 4:** half the measurements are inconsistent, 3/17 written → 8 / 8.
- **K_sN × 0.5 / × 2:** the baseline breaks too (cycle 1 |e| 0.4–1.2°), 0–3/12. The gravity term of the offset (mgℓ sin θ / K_sN) is wrong. This is a sensitivity of the table, not of r tracking; the τ/K_sN correction in the measurement is small.
- **Conclusion:** the weak point of the method is FcN. The contact threshold of 0.01 N·m is of the same order as a 0.01 error in the friction estimate. The gate prevents disaster, but it also shuts off tracking. On the hardware FcN should be identified first, or the threshold adapted online (e.g. by taking the torque estimate in the middle of the free traverse as zero; not tried).

**Result 3: measurement at 180°** (A = 0.5, absolute / difference). With friction + FcL 0.004: 14/21 probes aborted, H7 6 / 5. With friction + FcL 0.01: 12 / 12. Frictionless + FcL 0.004: 12 / 12, but 6 aborted and arm motion 0.8°. 360° is equal or better in every plant.

**Chain of evidence / paper core.** A slow two-way full traverse between tasks, hanging straight down, using only the encoder and current:
- measures r with an accuracy between ±0.05° (frictionless motor) and −0.1…−0.2° (motor with friction) in a plant with arm bearing friction;
- gives a reliability indicator from the motor alone (two-way consistency + innovation gate);
- when r grows by 50 %, brings H7 back from 3–6/12 to 12/12.

**Limits.**
- The measurement needs an off-task wait at 0°.
- One measurement per cycle.
- High sensitivity to FcN.
- Without arm bearing friction the arm oscillates in the gap, and the bias depends on r.
- The τ_p (scissor preload) relaxation scenario was not run (below).
- No hardware.

**Open: τ_p relaxation (the plan's second scenario, postponed).** With a scissor gear, the traverse probe gets stuck on τ_p at the first contact (the B spring blocks the free travel). Measuring τ_p would need a torque ramp probe (the torque at the moment the motor starts to slide freely ≈ τ_p + friction) and a scissor table mode that works with refYol and uses τ̂_p online (`b2_gear_offset` in B2 only works at a fixed target, with `p.ofset`). A separate subtask.
