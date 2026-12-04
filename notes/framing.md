# Framing, scope and constraints

**English** · [Türkçe](framing.tr.md)

Stage 1 of the working notes. **Current framing: section 0, subsection "CURRENT FRAMING DECISION (5 November 2026, evening)": motor-side loop + offset table + face estimation around 180° from motor signals only (main contribution).** The rest of section 0 (angle-dependent gain scheduling) was archived by that decision. Sections 1–8 are the original framing (24 October): the boundary prediction analysis is no longer the goal itself but a tool for component 1, so it stays valid.

Choice and rationale of the original framing: `framing_adaylari.md`. Literature: `../literature/final_survey_2026-10-24.md` (original framing), `../literature/control_survey/targeted_survey_2026-11-05.md` and `../literature/reading_notes.md` (current framing).

## 0. Framing update (5 November 2026): from analysis to design

### Why it changed

The original framing **predicted** the oscillation boundary. In a review with the advisor we concluded that the real value of knowing the boundary is to **use** it: if the boundary is known, the controller can be tuned in advance for the angle the arm is at, so that the oscillation never starts. The weight shifted from analysis to design. The DF + digital twin analysis (4a–4b, sections 6 and 7) was not dropped; it became the tool that produces the tuning table.

### Current main question

In a single-motor joint with gear backlash under gravity, if the controller gain and the observer bandwidth are scheduled in advance from the angle-dependent value of the gravity preload (mgℓ·sin θ₀), can backlash-induced self-excited oscillation be prevented at all operating angles, without a load-side sensor, with a faster response than the best fixed-gain tuning?

### Three components

| # | Component | Role | Status |
|---|---|---|---|
| 1 | **Controller and observer scheduled in advance by angle.** Gain and DOB/ESO bandwidth are chosen from a table according to the gravity preload at θ₀. The table is derived from the DF map and verified in the digital twin. | Main contribution | No direct competitor found in the literature (below) |
| 2 | **Detection of oscillation onset from motor-side signals only** (motor current + encoder, no load-side sensor). Safety net if the scheduling misses (model error, wear). | Support | Many precedents, not new on its own; positioned as detection of a self-starting LC at a fixed target |
| 3 | **Embedded implementation at 1 kHz on an ESP32.** | Application | — |

The AS5600 arm angle sensor stays on the rig but is used **for validation only**; the controller does not see it.

### Sensor decision: is θ_d measured or estimated? (5 November 2026)

The measure chosen for 180° is **backlash compensation**: the controller tracks the angle difference between motor and arm (θ_d = θ_M/N − θ_L) and, when the torque direction has to change, jumps the motor quickly to the other face of the gap, shortening the time the arm is free. This needs θ_d. Options:

| Path | Where θ_d comes from | Pro | Con |
|---|---|---|---|
| (i) Measure | AS5600 + motor encoder | Easy, direct | The "no arm sensor" claim and H6 fall; the motor encoder is 0.27° on the arm side, 3° backlash ≈ 11 steps |
| (ii) Estimate | Motor current + encoder only (observer: gear torque ≠ 0 in contact, ≈ 0 in the gap) | Large contribution; consistent with component 2, H6, Dai 2026 and Ruderman–Iwasaki 2016 | Hard; estimation error can spoil the compensation |
| **Middle path (chosen)** | In the twin, first (i), then (ii) | (i) becomes an upper bound: if compensation does not fix 180° even with perfect θ_d, (ii) is never started; if it does, the loss of (ii) is measured against (i) | One extra step of work |

**Why the middle path:** the idea itself is tested cheaply before starting the hard part (estimation), and the final controller keeps its "no arm sensor" claim. (i) stays only as a **reference** in the twin and in the experiment; it does not enter the final controller.

**Second decision that comes with it: the position loop moves to the motor side.** Until now the twin computed the position error from the arm angle (`arm_sim.m`, `thm = olc(x(3,:), p.qL)`); this contradicted the principle "the controller does not see the arm". If the controller is not to see the arm, the position error must also be computed from θ_M/N. This may change the 180° problem (while the arm tips over in the gap the controller does not react, but the arm stops at one end of the gap instead of at the target, a steady-state error ≤ ±b/2). An option, off by default, will be added to `arm_sim.m` and `study_180.m` rerun with it; the compensation will be designed on top of that.

**First result (5 November 2026, `../simulation/5_planning/study_180_motor.m`, `position_source_compare.m`): when the position loop moves to the motor side, the backlash oscillation disappears in the twin and a steady-state error appears instead.** P–PI, 0–180° × r_gs 0.20–0.70, initial deviation 1°:

| Position source | Oscillating cells | Steady-state arm error |
|---|---|---|
| Arm (old, ideal) | 10 / 114 (all at 0° and 180°) | ≈ 0 (at most 0.27°) |
| Motor (ideal) | 0 / 114 | mean 2.25°, at most 2.89° (at 90°) |
| Motor (0.27° quantised encoder) | 3 / 114 (only small irregular ones at r_gs 0.20) | mean 2.16°, at most 2.88° |

`study_180_motor.m`: at 180° no oscillation for r_gs 0.15–0.70 and all three initial deviations (previously only at ≈ 0.15). The steady-state error is predictable: ≈ r + m g l sin θ / K_s (half the backlash + gear deflection), ≈ 0 at 0° (gravity holds the arm in the middle of the gap), −1.5° at 180° (the arm tips onto one face and rests there). Interpretation: when the backlash is **outside** the feedback loop, no limit cycle forms; this is a known trade-off in the backlash literature (load-side feedback → accuracy but LC risk; motor side → stability but an error as large as the backlash).

**Important inconsistency:** the "3.5× faster" and "oscillation-free over 10–170°" results on the site were obtained with arm-side feedback (with the controller seeing the AS5600); the "0 arm-side sensors" claim did not hold for those results.

**Offset table tried (5 November 2026, `../simulation/5_planning/offset_table.m`).** Motor-side P–PI, motor target φ_ref = θ_ref + sign(sin θ_ref)·r + m g l sin θ_ref / K_s (`arm_sim.m`, `p.ofset`). 0–180° × r_gs 0.3/0.5/0.7, 63 cells, none of them oscillates:

| Table | 10–170° steady-state error (mean / max) | 180° |
|---|---|---|
| No offset | 2.43° / 2.88° | −1.54° |
| Full model, ideal encoder | 0.000° / 0.000° | **+3.07°** |
| Full model, 0.27° encoder | 0.13° / 0.27° (one encoder step) | +3.21° |
| r 20 % wrong | 0.30° / 0.31° (error ≈ Δr, constant) | +3.38° or −0.31° |
| K_s 20 % wrong | 0.15–0.23° / 0.23–0.34° (largest at 90°) | +3.07° |

- 0°, 5° and 175° are also corrected; at 0° no offset is needed at all (the arm stays in the middle of the gap).
- **180° is the only open point:** the preload is zero and which face the arm tips onto depends on the dynamics. When the table assumes the wrong face the error becomes 2r ≈ 3°, i.e. worse than no offset. Here knowing which face the arm rests on (the sign of θ_d) is really needed; this is the single but concrete use for estimating θ_d.
- Accuracy is set by identification: the r error passes directly into the steady-state error, the K_s error scaled by sin θ. So online identification of r and K_s from motor signals is a natural next step.
- Not yet tested: motor-side feedback + offset with friction; load change (if m g l is unknown).

**Open decision (the user's):** the framing should be reconsidered in light of this finding. Gain scheduling was justified as a way to prevent the backlash LC; with motor-side feedback that oscillation does not exist in the twin anyway. The options were presented to the user in text.

**Fallback:** if (ii) turns out much harder than expected, or inaccurate enough to spoil the compensation, we can return to (i); the framing then becomes "compensation with an arm sensor", and H6 and the "no arm sensor" claim fall. If the motor-side position loop spoils the success at 0–170°, we return to arm-side feedback and state this difference openly in the write-up.

### Scope decision: backlash-induced oscillation

Armstrong and Amin (1996, *Automatica*) prove the following: if static friction (stiction) is present, in a position controller with integral action (PID, or an ESO/DOB carrying equivalent integral action) stick–slip oscillation is a possible motion **for every gain setting that ensures stability**; the DF cannot predict it reliably either. Therefore:

- The main contribution focuses on **backlash-induced** oscillation. Its boundary depends on angle (gravity preload) and can be prevented by scheduling.
- **Friction-induced** stick–slip oscillation is not addressed with gain scheduling. A known measure for it (integrator dead band or integrator reset) is added as a separate layer and kept the same in both controllers (fixed and scheduled). This keeps the comparison fair.
- Component **L** of the original framing (source separation by angle sweep) is therefore even more important: the success of scheduling cannot be measured without telling whether an oscillation seen in the experiment comes from backlash or from friction.

### Angle range: 0–180° included (decision of 5 November 2026)

The first gain table worked without oscillation in the digital twin at 10–170° (`../simulation/5_planning/tablo_ilk.m`). At exactly 180° (arm straight up), however, the preload is zero and the equilibrium is unstable; there every gain with r_gs ≥ 0.20 oscillates, and only a narrow window remains at ≈ 0.15 (`study_180.m`). 5° away (175°) the arm is calm up to 0.55. **Decision: 0° and 180° stay in scope.** An additional measure on top of scheduling will be investigated for 180° (first candidate: integrator dead band or reset; the same mechanism as the friction layer). If no measure is found, 180° is reported as "a limit of the method".

**First measure tried, it did not work at 180° (5 November 2026, `../simulation/5_planning/deadband_180.m`, `tablo_surtunme.m`).** Two options, off by default, were added to `arm_sim.m`: `p.Iolu` (the integral freezes while |e| < Iolu) and `p.Isifirla` (z = 0 when the error changes sign). Results:
- **180°:** dead band (0.25 / 0.5 / 1.0°) and reset, with or without friction, did not widen the oscillation-free window; without friction the dead band even lost the single calm gain (0.15). Interpretation: the oscillation at 180° does not come from integral build-up but from the arm tipping over under gravity while it is free in the gap (inverted pendulum + dead zone); a measure that acts on the integrator does not reach this mechanism. That 175° is calm up to 0.55 shows that a few degrees of gravity preload are enough.
- **Friction (Fc 0.04, Fs 0.06 N m):** without the layer, the table gave small irregular oscillations (stick–slip hunting; amplitude 0.03–0.08° scheduled, 0.06–0.17° fixed, i.e. 1–2 AS5600 steps) at 12 angles in 10–170°, the fixed setting at 18 angles. With a 0.25° dead band the scheduled controller drops to 4 angles (150–180°), steady-state error ≤ 0.31°, median settling unchanged (0.91 s; fixed 3.56 s). With the fixed setting the dead band does not remove the hunting. Sweep with friction at 90° (r_gs 0.10–0.70): 3 calm gains without the layer, 8 with a 0.25° dead band.
- **Reset** is harmful at 90° with friction (0 calm gains): there it is the integral itself that holds the arm against gravity.
- **Decision (5 November 2026):** the main measure for 180° is θ_d-based **backlash compensation** (sensor decision above). Shifting the target by a few degrees so that gravity provides a preload remains an optional quick preliminary trial. If neither holds, 180° is reported as "a limit of the method".

### Additional hypotheses

- **H5.** The controller scheduled by angle produces no backlash-induced oscillation over the whole 0–180° range, and its mean settling time is shorter than that of the best fixed-gain setting that stays oscillation-free over the same range (the fixed setting is slow because it has to be chosen for the worst angle, i.e. around 0° and 180°).
- **H6.** Oscillation onset can be detected from motor current and encoder alone, within a few oscillation periods of the load-side sensor.

### Additional success criteria (proposal)

| # | Criterion | Target |
|---|---|---|
| B8 | Oscillation-free angle range | Scheduled: the whole of 0–180° (no backlash-induced LC at any measured angle) |
| B9 | Response speed | Mean settling time at least 30 % shorter than the best oscillation-free fixed setting |
| B10 | Detection | Detection delay ≤ 3 oscillation periods; false alarms ≤ 5 % in oscillation-free experiments |
| B11 | Embedded implementation | Table lookup + observer + detection in a 1 kHz loop, ≤ 50 % of the loop time |
| B12 | Face estimation accuracy (approved, 6 November 2026) | Within the band (θ within 1° of 180°) the **final face is correct** in every scenario: in the majority of contact samples during the last 1 s the estimated face equals the true face. Target 100 % (42/42). The accuracy of ŝ over time is reported separately but is not a criterion |
| B13 | Cost of probing (approved, 6 November 2026) | Largest arm motion during probing and the following 0.3 s **≤ 0.5°** |

**Comparison baselines:** (i) a fixed gain tuned for the worst angle, (ii) a reactive method (the error-based switching rule of Piao 2020 or similar), (iii) a version without scheduling but with detection + gain reduction.

### Literature check (5 November 2026)

Search: IEEE Xplore 13 queries, Web of Science 6 queries, web 9 queries; full text of 8 papers read, abstract only for 1. Details in `../literature/reading_notes.md`.

| Work | Gravity | Backlash | No load sensor | Angle-dependent scheduling | LC analysis | For us |
|---|---|---|---|---|---|---|
| Zhang 2023 *IJCIM* | ~ (pose-dependent backlash) | ✓ | ✓ | ~ feedforward proposal | ✗ | Open-loop compensation; not a threat |
| Li 2026 *Mechatronics* | ✗ | ✓ | ✗ | ✗ (angle dependence is reducer geometry) | ✗ | Not a threat |
| Dai 2026 *MSSP* | ✗ | ✓ | ✗ | ✗ | ✗ | Precedent for component 2 |
| Piao 2020 *IFAC* | ✗ | ✗ | ✓ | ✗ (reactive switching) | ✓ DF | Method source, comparison baseline |
| Weigand 2021 *RCIM* | ✓ in feedforward | ✓ | ✗ | ✗ | ✗ | Not a threat |
| Ruderman–Iwasaki 2016 *TIE* | ✓ mgℓ·sin q | ✗ (hysteresis) | ✓ | ✗ | ✗ | **Closest setup**, must be cited |
| Armstrong–Amin 1996 *Automatica* | ✗ | ✗ | — | ✗ | ✓ exact | Basis of the scope decision |
| Han 2016 *Nonlinear Dyn.* | ✗ | ✓ | ✓ | ✗ | ✗ | Precedent for component 2 |
| Ahangarian Abhari 2019 *TIMC* (abstract) | ? | ✓ | ? | ✗ | ✗ | Low risk according to the abstract |
| **This work** | ✓ | ✓ | ✓ | ✓ | ✓ | |

**Conclusion:** no work was found that "prevents backlash-induced oscillation with gain and observer bandwidth scheduled in advance from the angle-dependent value of the gravity preload". Supporting side evidence: in Ruderman–Iwasaki 2016 the additional sliding-mode term produces oscillation with the arm at 0° but not at 90°.

### CURRENT FRAMING DECISION (5 November 2026, evening, approved by the user)

**Chosen:** Base (motor-side loop + angle-dependent offset table, a known method, cited) + **Contribution 1 as the main contribution** (around 180°, while the gravity preload is zero, estimating which face of the gap the arm rests on from motor current + encoder only, and choosing the sign of the offset accordingly). **Contribution 2 out of scope:** r and K_s are measured once with a known method (motor current + encoder; in the style of Márton–Lantos 2009 / Gebler–Holtz 1998) and written into the table.

**Rationale:** the goal is a control algorithm in the EE field; online identification of mechanical parameters lies outside the user's field. As the advisor pointed out, work that combines several known methods is valid; the originality lies in the corner case the combination solves (face ambiguity at zero torque).

**Work items that follow from this decision:** (1) motor side + offset in the twin with friction; definition of the ambiguous band (angles where the sign of the current does not tell the face); (2) upper bound: does choosing the offset from the measured sign of θ_d fix 180° (step (i) of the middle path in the sensor decision); (3) face estimator from motor signals only (torque observer + probing with a small torque pulse); (4) sensitivity to changes in mgℓ.

**Invalidated / archived by this decision:** component 1 (angle-dependent gain/observer scheduling) and component 2 (detection of oscillation onset) in the three-component table, H5, and the B8–B10 proposals; these were set up for the loop with an arm sensor. They remain as a fallback. New hypotheses and criteria will be written once the ambiguous band is defined.

**Fallbacks:** if the face estimator does not hold with motor signals only → feedback with an arm sensor + gain scheduling; if r or K_s changes noticeably over time in the experiment → Contribution 2 is reopened; if 180° cannot be fixed by any means → "a limit of the method".

### Work item (1): motor side + offset in the twin with friction, and the ambiguous band (6 November 2026)

Scripts: `simulation/5_planning/friction_offset.m`, `uncertain_band.m` (setup D, Fc 0.04, Fs 0.06 N m, mgℓ 0.240 N m, r 1.5°, motor-side P-PI, offset = sign(sin θ)·r + mgℓ sin θ / K_s, arm approaching the target from below and from above).

- **The offset table holds with friction too.** No backlash oscillation. The remaining "irregular" classes are stick–slip jitter, amplitude below 0.1°. At 10–170° the steady-state error is ≤ 0.38° with an ideal encoder, ≤ 0.51° with the 0.27° encoder (it was ≤ 0.27° without friction).
- **Wrong face only within 1° of 180°.** 170–180° in 0.25° steps, 6 run types: the arm falls onto the wrong face at 179–180° (from 179° when approaching from above, from 179.5–180° when approaching from below), error ≈ 2r ≈ 3.1–3.4°. Below 179° gravity always rests the arm on the correct face, so the face is already known from the target angle. **The band where face estimation is needed is |θ − 180°| ≤ 1° (< r).**
- **The sign of the current at rest is blind in this band.** At rest u = τ_s + τ_f, |τ_f| ≤ Fs, so sign(u) tells the face for certain only when mgℓ|sin θ| > Fs: analytic blind band ±14.5° (Fs/mgℓ = 0.25). In the twin sign(u) is already wrong at 5° and 175° (a difference of ≈ Fc between u and τ_s). In the ±1° band where the face is truly ambiguous, the torque holding the arm on a face is ≤ 0.004 N m, i.e. a tenth of Fc. **Conclusion: passive estimation of the "look at the sign of the current" kind cannot work on this rig.** This is a concrete answer to the risk of Contribution 1 being "seen as trivial".
- **The tipping event leaves a trace on the motor side.** In the run that tips over at 180°, when the arm crosses the gap and hits the opposite face the gear torque drops to −0.07 N m (larger than Fc), and the motor torque swings from +0.046 to −0.026 N m within 30 ms. So the sign at rest is blind but **the impact event is observable**. Two candidates for the estimator: (a) event-based: catch the impact pulse with a torque observer and update the face, (b) active probing: deliberately close the gap with a small torque pulse and see in which direction there is free motion.
- **Criterion proposal:** H7 was rewritten after work item (2); its current form is below, at the end of the "Work item (2)" subsection. B12 and B13 were approved (6 November 2026): B12 = final face correct in every scenario, B13 = arm motion during probing ≤ 0.5° (definitions in the "Additional success criteria" table).
- **Note (not tested, to be looked at in work item 2):** exactly 180° is not a static equilibrium on either face (with sin θ = 0 the torque holding the arm on a face is zero). Even with a perfectly known face the best result may be 180° ∓ a small margin; the upper bound experiment will measure this.
- The simulated friction is smoothed with tanh (veps 2e-3 rad/s): at rest τ_f tends towards 0, so the twin makes the sign of the current look **better** than it really is; on the hardware the blind band can be wider, not narrower.

### Work item (2): upper bound, if the face were known perfectly (6 November 2026)

Script: `simulation/5_planning/upper_bound.m` (log and `.mat` alongside). An option `p.ofsetYuz`, off by default, was added to the twin: offset = s·r + mgℓ sin θ_ref / K_s, with s from the twin's **true** contact face, sign(δ = φ − θ). Two variants: `anlik` (instantaneous: at every control sample while in contact; s is held in the gap) and `durunca` (on stopping: only when the arm has been at rest for 20 ms). Comparison: the table of work item 1 (s = sign(sin θ_ref)). Targets 175–185° (0.25° steps), arm starting ±1.1° away, encoder ideal / 0.27°, with friction (Fc 0.04, Fs 0.06) and without; 24 run types × 41 angles. (In the first attempt the arm started ±1° away; with a 179°/181° target the arm started exactly at 180°, in the middle of the gap, and hung in the unstable equilibrium. An artificial situation, so the step was made 1.1°.)

- **Exactly 180° is not fixed, even with a perfectly known face.** At the 180° target the mean error over the last 1 s spreads between 0.1° and 2.7° depending on the run, and the largest instantaneous deviation reaches 3.7°. No run settles on a face at 180°.
- **Why (from the time series):** while the arm rests on a face, the integrator slowly pushes it towards 180°. The moment it passes 180°, gravity reverses, and the arm crosses the gap (2r ≈ 3°) and falls onto the opposite face. The face selection changes, the offset jumps by 2r, the loop pulls the arm back, and the arm passes 180° again. In the twin with friction this is a slow hunting of ~4 s, with a largest deviation from 180° of ≈ 3.5°. So 180° is structurally a "switching surface": the face that holds the arm at θ is set by sign(θ − 180°), and the target sits exactly on that boundary.
- **±0.5–1° from 180° is fixed (with friction).** At 179–179.5° and 180.5–181°, choosing the offset from the true face lowers the error from ≈ 3.2° to ≤ 0.36° from both directions and with both encoders (largest instantaneous deviation ≤ 0.36°). With the table method the arm stayed on the wrong face at these angles when it came from the opposite direction. **This is where the estimator is worth having: the band |θ − 180°| ∈ [0.5°, 1°].**
- **Within ±0.25° it is unreliable.** At 179.75° and 180.25° some runs are correct (≤ 0.2°) and some hunt (with the 0.27° encoder at 179.75° the mean error is 0.94–1.73°, instantaneous 3.8°). ε = 0.25° is about one encoder step; the gravity holding torque is 0.001 N m.
- **Without friction, face information produces its own oscillation.** At 179.25–180.75°, `anlik` selection gives ~24 face changes in the last 6 s and the arm keeps crossing the gap at ~2 Hz with ±3° amplitude; `durunca` halves the changes but does not stop them. The mechanism is relay-like: each face change makes the reference jump by 2r, and this jump throws the arm onto the opposite face. Friction damps it outside ±0.5°. The real rig has friction, but this finding suggests that **the estimator should change the offset smoothly (ramp), not as a step, when it changes face** (not tested).
- There is no clear winner between `anlik` and `durunca`; with friction and the 0.27° encoder, `anlik` is worse when approaching from below, `durunca` when approaching from above.
- **Effect on the criteria:** the old H7's "error at 180° from ≈ 3° to ≤ 0.5°" does not hold at exactly 180° even with perfect face information. There were two ways: (a) define the target as 180° ∓ ε, (b) treat exactly 180° as "a limit of the method" and narrow the criterion to the band |θ − 180°| ≥ 0.5°. **The user chose (a) (6 November 2026).**
- **Target shift rule (a):** if |θ_ref − 180°| < ε is requested, the controller sets the target to θ_ref' = 180° − ε·sign(side the arm comes from); ε = 0.5°. If the arm comes from below 180° it stops at 179.5°, if from above, at 180.5°. At this angle gravity rests the arm on the correct face, so in principle the face is known from the sign of the target. But the arm may fall onto the opposite face because of a disturbance or during the transition; the estimator's job is to notice this and correct the offset. The shift presents 180° itself as a finding: exactly 180° is structurally unreachable because it is the point where the face holding the arm changes sign.
- **H7 (new, approved by the user):** "In the band |θ − 180°| ≤ 1°, with requests for exactly 180° shifted to 180° ∓ 0.5°, a face estimator working from motor signals only (current + motor encoder) catches and corrects the cases where the arm stays on the wrong face. The steady-state error on the wrong face drops from ≈ 3° to ≤ 0.5° relative to the shifted target (≤ 1° relative to the requested 180°); it is meaningfully better than the method that looks at the passive current sign (the in-band accuracy of the passive method has not been measured yet)." The upper bound (perfect face information) gives ≤ 0.36° in this band; the 0.5° in the criterion includes the estimator's margin.

### Work item (3): face estimator from motor signals only (6 November 2026)

Script: `simulation/5_planning/face_estimator.m` (log alongside). An option `p.yuzKes`, off by default, was added to the twin; the estimator sees only the motor encoder (quantised), the applied torque u and its own state, not θ or δ. Offset = ŝ·r + mgl sin θ_target / K_s; the face in the offset goes to ŝ along a ramp (default 0.5 s, from −1 to +1). Regression check: in the `uncertain_band` log only the date line changed.

**Methods.**
- **Torque observer** (shared part): motor-side model J_M φ̈ = u − b_M φ̇ − d, d = τ_f + τ_s; Luenberger, triple pole at 2π·40 rad/s. Friction is known only as an interval: while the motor turns τ_f = sign(ω̂)·[F_c, F_s], at rest [−F_s, F_s]. From this an interval [lo, hi] for the gear torque follows.
- **passive** (`edilgen`): ŝ = sign(u) when the motor has been at rest for 20 ms (comparison baseline).
- **event** (`olay`): if the interval keeps zero outside it with a margin of 0.015 N m for 10 ms, ŝ = that sign. It catches impacts as well as any motion that transmits torque; if the motor is held by stiction it cannot see an impact that does not exceed F_s.
- **probing** (`yoklama`): while the target is inside the band (|θ_target − 180°| ≤ 1°) and the motor has been at rest for 0.5 s, the controller is frozen and an absolute push of 0.12 N m is applied towards the believed GAP. If the observer's gear torque estimate in the push direction exceeds 0.04 N m, there is contact: ŝ = push direction, the push stops. If the motor first travels 0.5° freely, ŝ is correct; the motor is returned to its starting point with bang-bang (brake, push back, brake). After a face change, it probes again once the motor has settled (at most 6 times).
- **event+probing** (`olay+yok`): both together. Also the variants `olay+yok/p` (an extra probe every 2 s inside the band) and `olay+yok/b` (no ramp, step).
- Reference lines: `tablo` (table: ŝ = sign(sin θ_target) fixed) and `ust_sinir` (upper bound: the twin's true face, instantaneous, step; cheating).

**Scenarios:** requests 179, 179.25, 179.75, 180, 180.25, 180.75, 181°; those with |request − 180°| < 0.5° are shifted to 179.5 / 180.5° by the target shift rule. The arm starts ±1.1° away and comes from both directions. Disturbance: none / at t = 3 s a 0.05 N m, 20 ms load impulse on the arm towards 180° / wrong initial face. 42 scenarios in total; encoder ideal, 0.017° (0.27°/16), 0.27°; with friction (F_c 0.04, F_s 0.06) and without. **H7 passed** = mean |e| over the last 1 s ≤ 0.5° (relative to the shifted target), largest deviation over the last 1 s ≤ 1° (no hunting), and final face correct.

| Friction | Encoder | table | upper bound | passive | event | probing | **event+probing** | event+probing step |
|---|---|---|---|---|---|---|---|---|
| with | ideal | 10/42 | 42/42 | 20/42 | 42/42 | 42/42 | **42/42** (worst 0.18°) | 42/42 |
| with | 0.017° | 10/42 | 42/42 | 20/42 | 38/42 | 24/42 | **42/42** (0.17°) | 42/42 |
| with | 0.27° | 10/42 | 42/42 | 23/42 | 17/42 | 2/42 | **4/42** | 3/42 |
| with | AS5600 (0.0029°) | 10/42 | 42/42 | 20/42 | 42/42 | 31/42 | **42/42** (0.18°) | 42/42 |
| without | ideal | 4/42 | 4/42 | 42/42 | 42/42 | 42/42 | **42/42** (0.00°) | 8/42 |
| without | 0.017° | 4/42 | 4/42 | 42/42 | 42/42 | 20/42 | **42/42** (0.02°) | 12/42 |
| without | 0.27° | 7/42 | 7/42 | 33/42 | 42/42 | 10/42 | **37/42** (0.54°) | 20/42 |
| without | AS5600 (0.0029°) | 4/42 | 4/42 | 42/42 | 42/42 | 38/42 | **42/42** (0.03°) | 7/42 |

Findings:
- **Proposed estimator: event + probing + ramp.** With a motor encoder of 0.017° or finer, 42/42 in all 4 run types. Steady-state error ≤ 0.18°, i.e. at the level of the upper bound. Largest arm motion during probing ≤ 0.32° (B13 proposal 0.5°). In runs that fall onto the wrong face, the catch time (last moment with |e| > 0.5° − moment of the event) is on average 2.3 s (ideal) / 2.8 s (0.017°), at most 6.3 s; 2.2 s for the upper bound. Most of that time is the correcting motion itself (ramp + settling).
- **Passive sign(u) does not work with friction:** 20/42. It fails in all 14 scenarios without disturbance: when the integrator leans on stiction, u rises to ≈ 0.06 N m, while the gear torque is 0.003. Without friction 42/42. This is a direct test of the finding "the sign of the current at rest is blind" from work item 1; the cause of the blindness is friction. Accuracy of ŝ over time: mean 0.54 for passive, 0.996 for event+probing (ideal).
- **The two methods complement each other.** Event alone misses when the arm "lands quietly" (at 0.017°, 4 scenarios approaching 180.75° and 181° from below): the arm falls slowly onto the opposite face, the impact does not exceed F_s, the motor does not move, so the encoder sees nothing. Probing catches these. Probing alone, on the other hand, cannot see falls caused by the correcting motion itself until the next probe, and stays at 24/42 with the fine encoder. An extra probe every 2 s (`/p`) did not change the result in any run.
- **The ramp is essential without friction:** with a step 8/42, and the face selection changes 9 times in the last 3 s (the relay-like oscillation from work item 2). With the ramp 42/42 and no hunting at all. The upper bound (step) staying at 4/42 without friction is the same mechanism. With friction there is no difference between ramp and step.
- **Encoder resolution is decisive; 0.27° is not enough.** In the twin with friction the best method with the 0.27° encoder gives 4/42. Why: the impact and the 0.5° probing push move the motor by about one encoder step. The observer's gear torque estimate is lost in quantisation noise. In preliminary trials 0.068° (×4) was mixed, 0.017° (×16) and finer were consistent. 0.017° on the arm side is ≈ 21 000 steps/rev, with N = 30 ≈ 700 steps/rev on the motor shaft (≈ 176 pulses/rev with quadrature decoding); a 12-bit magnetic encoder (e.g. AS5600) on the motor shaft gives ≈ 0.003° on the arm side. This is a hardware decision: **there is still no sensor on the arm side**, only the motor encoder gets finer.
- **Three observations from the design work, worth putting in the write-up:** (i) during probing the question "is there contact?" cannot be answered by travel time. The gear spring is soft (K_s = 10 N m/rad), and even in contact the motor advances almost as if free during the first 20–30 ms while the spring compresses. What tells them apart is the observer's gear torque estimate (≈ 0.1 N m in contact, ≈ 0 in the gap). (ii) The probing torque must not be added on top of the holding torque. At rest the integrator can lean on friction and push u up to 0.06 N m; the push must be an absolute torque. (iii) "Motor at rest" does not mean the arm has stopped. With a 0.3 s wait, probing started while the arm was still falling through the gap at 5°/s; with a 1 s wait the motor was never considered that still, because the fine encoder saw the stick–slip jitter. 0.5 s was chosen.
- **With respect to H7:** H7 is met in the twin with event + probing, provided the motor encoder is ≤ 0.017°. The steady-state error on the wrong face drops from ≈ 3° to ≤ 0.18°; the passive method gives 20/42 with friction, the estimator 42/42. It is not met with the current 0.27° encoder.
- **Note on B12:** by the "final face correct" measure, event+probing is 42/42 (100 %). The mean accuracy of ŝ over time is 0.996 with the ideal encoder and 0.942 at 0.017° (worst run 0.40: ŝ is wrong in the time between a quiet landing and the next probe). Decision: B12 is defined by the "final face correct" measure.
- **Limits:** u is the applied torque itself in the twin; there is no current measurement noise (INA228). The controller's speed term uses the true motor speed in the twin, while the estimator sees only the quantised encoder. Friction is smoothed with tanh (the note in work item 1; the passive method may be even worse in reality). The observer assumes F_c, F_s, J_M and b_M are known exactly; sensitivity to parameter errors was not tested.

**Decisions (6 November 2026, user):**
- **Method approved:** event + probing + ramp (in the twin `p.yuzKes = 'olay+yoklama'`, ramp 0.5 s).
- **Encoder decision:** an AS5600 goes on the motor shaft (rear shaft end, axial magnet); the motor-side position is measured with a resolution of ≈ 0.003° on the arm side (12 bit × N = 30), target ≤ 0.02°. There is still no arm-side sensor feeding the controller. The AS5600 on the arm shaft stays as the validation sensor (user decision): since both AS5600s have the same address (0x36), the motor-side one is on I²C-0 (1 MHz, with the INA228) and the arm-side one on I²C-1 (400 kHz, with the TMP117s). Mounting, multi-turn counting and calibration: `architecture.md` §3, §4.1, §5.
- **B12 and B13 approved:** B12 = final face correct in every scenario (event+probing 42/42, 100 %); B13 = arm motion during probing ≤ 0.5° (largest measured 0.32°; 0.43° with the estimator tuned for 1 kHz, see the addendum below).

**Addendum: AS5600 on the motor shaft, realistic timing (6 November 2026).** Script `simulation/5_planning/face_estimator_as5600.m` (log alongside); the same 42 scenarios and H7. All results in the table above and in `face_estimator.m` were obtained with the controller and estimator running **at 10 kHz** (p.Ts = p.dt = 0.1 ms); the ESP32 loop is 1 kHz. Two options were added to the twin (off by default): a delay on the motor measurement `p.gM` [s] and noise `p.nM` [rad, arm side]. Two settings were added to the estimator (defaults give the old behaviour): `p.yokOrta` (the point in the probing return where push-back switches to braking, default 0.5) and `p.vDurF` (filter on the speed estimate used for the at-rest decision [Hz], default Inf). Delay 0.4 ms (SF = 11 filter 0.286 ms + internal sampling + I²C), noise 0.043° RMS on the motor shaft (datasheet, SF = 11) → 0.0014° on the arm side.

| Friction | Run | passive | event+probing (old settings) | **event+probing tuned** (yokOrta 0.6, vDurF 10 Hz) |
|---|---|---|---|---|
| with | 10 kHz | 20/42 | 42/42 (B13 0.28°) | 42/42 (0.36°) |
| with | 1 kHz | 20/42 | 42/42 (0.23°) | 42/42 (0.33°) |
| with | 1 kHz + 0.4 ms delay | 20/42 | 42/42 (0.24°) | 42/42 (0.33°) |
| with | 1 kHz + delay + noise | 20/42 | 41/42 (probing never starts) | **42/42** (0.43°) |
| with | hard: 1 ms delay + 3× noise | 10/42 | 37/42 (no probing) | **42/42** (0.38°) |
| without | 10 kHz | 42/42 | 42/42 (0.27°) | 42/42 (0.31°) |
| without | 1 kHz | 42/42 | **30/42** (1.05°) | 42/42 (0.28°) |
| without | 1 kHz + delay | 42/42 | **16/42** (3.54°) | 42/42 (0.30°) |
| without | 1 kHz + delay + noise | 42/42 | 42/42 (no probing) | 42/42 (0.30°) |
| without | hard | 4/42 | 42/42 (no probing) | 42/42 (0.29°) |

With the tuned estimator the steady-state error is ≤ 0.21° in every row and the mean accuracy of ŝ is ≥ 0.98 (worst run 0.63, in the hard condition).

- **The AS5600 on the motor shaft is sufficient.** With ideal timing the result is the same as with the 0.017° encoder: event+probing 42/42 with both friction settings, worst 0.18° / 0.03°.
- **At 1 kHz the probing return can tip the arm over (without friction).** During probing the arm is unsupported and falls ≈ 0.12°. When the motor returns exactly to its starting angle with bang-bang, it compresses the spring extra and throws the arm up. At 10 kHz the arm stayed below 180°; at 1 kHz the brake is detected slightly late, and the arm passes 180° and falls onto the opposite face. It is not seen in the twin with friction because friction brakes the arm. Fix: switch to braking at 60 % of the travel (yokOrta 0.6); the motor stops ≈ 20 % of the travel short of the start and the controller does the last approach smoothly. Cost: B13 from 0.23° to 0.33°.
- **Encoder noise shuts off probing.** 0.0014° RMS noise keeps the observer's speed estimate above the 0.01 rad/s at-rest threshold; since the motor is never considered "at rest", probing does not start and the estimator is left with events only (with friction it misses quiet landings). Fix: make the at-rest decision with a speed estimate filtered at 10 Hz (vDurF 10). The event detector itself was not affected by the noise.
- **Conclusion:** tuned event+probing, AS5600 on the motor shaft, 1 kHz, up to 1 ms delay and 3× datasheet noise: 42/42 in 10/10 run types; B13 at most 0.43° (within the ≤ 0.5° criterion, but the margin shrank); B12 42/42 in every run type (final face correct, part of H7). This is the recommended setting for the hardware.
- **Limits (for this addendum):** the AS5600's nonlinearity error (depends on magnet alignment, up to ±1° on the motor shaft, ≈ 0.03° on the arm side, repeating every motor turn) was not modelled; the noise was assumed white; no I²C read errors/skips. The general limits above (no current noise, true motor speed in the controller's speed term) apply here too.

### Work item (4): sensitivity to load and model parameters (6 November 2026)

Script: `simulation/5_planning/sensitivity.m` (log alongside). Realistic condition: 1 kHz, AS5600 on the motor shaft, 0.4 ms delay, 0.043° RMS noise (on the motor shaft), tuned event+probing (yokOrta 0.6, vDurF 10 Hz). The same 42 scenarios; criterion H7 (including B12 = final face correct) and B13 ≤ 0.5°. One quantity changes per row. **mgℓ, K_s, r:** the twin's true value changes, the offset table and the estimator know the nominal value (`p.rN`, `p.KsN`, `p.mglN` added to the twin, default = true). **F_c, F_s, J_M, b_M:** the twin is nominal, the value known to the observer is wrong. Controller gains are nominal in every row. While mgℓ changes, J_L stays fixed (only the gravity torque changes).

| Quantity | Safe range (with friction; H7 42/42 and B13 ≤ 0.5°) | Where it breaks | Identification accuracy in the twin (`experiment_protocol.md`) |
|---|---|---|---|
| mgℓ (true) | ×0.8–1.2 (ends tested) | — | 0.1 % |
| K_s (true) | ×0.8–1.2 | — | 0.5–1 % |
| r (true) | ×0.9–1.2 (worst 0.36°) | ×0.8: 21/42, B12 31/42 | 0.2 % |
| F_c (known to the observer) | ×0.5–1.2 | ×1.3: B13 3.6° (H7 42/42); ×1.5: 31/42 | 1 % |
| F_s (known) | ×0.5–1.5 | — | 1–2.5 % |
| J_M (known) | ×0.8–1.3 | ×0.7: 33/42 (without friction 26/42); ×1.5: B13 3.65° | 0.5 % |
| b_M (known) | ×0.5–1.5 (the result does not change at all) | — | 1.4 % |

In the twin without friction, mgℓ, K_s, r and b_M give 42/42 in every row; J_M ×0.7 gives 26/42 (42/42 at ×0.5 and ×0.6, not monotonic).

- **The estimator is independent of the load and the gear stiffness.** At ±20 % in mgℓ and K_s the result does not change: around 180° sin θ ≈ 0.01–0.02, the mgℓ/K_s part of the offset is ≈ 0.02°, and its error is too small to measure. The table does not need to be re-measured when the tip mass changes.
- **The most sensitive quantity is the backlash r, but only in one direction.** If r is believed larger than it is (true ×0.8), the offset pushes the arm beyond the gap and, right next to 180°, over the top: 21/42, even the face is wrong (B12 31/42). If it is believed smaller (true ×1.2), only the steady-state error grows (0.35°). Safe at ±10 %. The accuracy of D4 (0.2 %) is 50 times smaller than this margin.
- **If F_c is overestimated, probing misses contact.** The contact decision is "gear torque in the push direction − F̂_c > threshold"; if F̂_c is large, the contact torque is seen as too small, the push lasts until yokTmax and moves the arm by 3.6°. Underestimating it is harmless (42/42 at ×0.5). **Conclusion:** there is an asymmetry; on the hardware F̂_c should be chosen slightly below the identified value (e.g. ×0.9). This matters because F_c can change with heating (gear grease); the 1 % accuracy of D1 does not cover temperature drift. The temperature dependence of F_c should be measured with the TMP117 log.
- **If J_M is underestimated, the observer approaches instability.** At ×0.7 and below the steady-state error rises to 1–2° (face correct, the control loop hunts); overestimating it is harmless up to ×1.3, at ×1.5 one probe misses contact. The accuracy of D1 (0.5 %) leaves plenty of margin.
- **With respect to H7:** with realistic identification errors (the twin accuracies of D1–D5) H7 and B13 are met; the safe ranges are 10–50 times those errors. The real risk is not identification but **drift over time**: F_c (temperature) and r (wear). For both, the safe side is known (choose F̂_c low, r̂ low).
- **Limits:** single-quantity changes (combined errors not tested); the change of F_c with temperature was tested as a fixed offset, not over time; no current measurement noise (u is the true torque).

### Work item (5a): the observer's torque from the INA228 measurement (6 November 2026)

Script: `simulation/5_planning/current_noise.m` (log alongside). Until now the torque observer saw the applied torque (command u) without error. On the hardware the torque is k_t·i, with i from the Adafruit INA228. Two options were added to the twin (off by default, regression clean: only the date changed in the `uncertain_band` and `face_estimator_as5600` logs):

- `p.tOlc`: the observer sees the measurement instead of u: gain × (average of the true torque over the conversion window `tPen`, ending `tGec` earlier) + offset + white noise (one per control sample; separate random stream).
- `p.akimW`: the torque command applied to the plant follows a first-order lag (bandwidth of the current loop).

**Numbers.** Datasheet (TI INA228): conversion time 50 µs – 4.12 ms (8 options), averaging 1–1024; shunt offset at most ±1 µV, gain error at most ±0.05 %. The Adafruit board's shunt is 15 mΩ (product page). k_t on the arm side 12 V / 333 rpm = 0.344 N·m/A, so 0.001 N·m ≈ 2.9 mA. Offset 1 µV / 15 mΩ = 67 µA ≈ 2·10⁻⁵ N·m, gain error negligible. **Since the datasheet gives the noise only in a plot, it is swept (not verified).** The PWM ripple (20 kHz, L_a 2.5 mH, 12 V: ≈ 60 mA ≈ 0.02 N·m peak to peak) is averaged over ≈ 11 PWM periods in a 0.54 ms conversion, so the expected RMS is a few mA (≈ 0.001 N·m); this was not verified either.

**Baseline:** window 0.54 ms (the longest single conversion that fits in a 1 kHz loop), read delay 0.1 ms, current loop 500 Hz. Condition the same as `sensitivity.m` (1 kHz, AS5600 on the motor shaft, tuned event+probing), the same 42 scenarios. One change from the baseline per row.

| Quantity | Safe range (H7 42/42 and B13 ≤ 0.5° in both twins) | Where it breaks | Expected hardware value |
|---|---|---|---|
| Baseline (INA228, measurement on) | 42/42, B13 0.33° (without friction 0.30°) | — | — |
| Noise (RMS) | ≤ 0.02 N·m (≈ 58 mA) | 0.03: 40/42 (without friction 38/42, B13 1.03°); 0.05: 34/42 and 25/42, probing never starts | ≈ 0.001 N·m (not verified) |
| Read delay | ≤ 2 ms | 5 ms: 28/42 and 29/42 | ≈ 0.1 ms |
| Conversion window | ≤ 4.2 ms (1.052 ms × 4) | 16.8 ms: 39/42, without friction 16/42 | 0.54 ms |
| Current loop bandwidth | 500 Hz (baseline) | without friction 100 Hz: B13 0.98° (H7 42/42); 50 Hz: 0/42 | 500 Hz target |
| Offset | ±0.01 N·m (≈ 29 mA) | ±0.02: with friction 24–29/42, without friction 16/42, B13 3.7° | 2·10⁻⁵ N·m (datasheet) |
| Gain (k_t error) | ×0.9–1.1 | ×0.8: with friction B13 3.69°; ×1.2: without friction B13 1.06° (H7 42/42 everywhere) | k_t identification 0.3 % |

- **Wide margin for noise.** Up to 0.02 N·m the result is the same as the baseline. That is about 20× the expected level (≈ 0.001). Degradation starts at 0.03; at 0.05 probing never starts, because the noise keeps w^ above the at-rest threshold (the same mechanism as the encoder noise in work item 3). The thresholds (`yokEsik` 0.04, `tauEsik` 0.015) did not need retuning.
- **Seed check:** in the 0.001 N·m row B13 came out at 0.63° (0.41° at 0.003, not monotonic). Repeated with 5 seeds (noise 0, 0.0003, 0.001, 0.003; both twins): H7 42/42 in every run. B13 > 0.5° only once in 40 runs × 28 scenarios (0.001, seed 1); in the other runs B13 at most 0.39°. The source is chance in a single probe; it is at the edge of the criterion and should be watched.
- **Offset and gain: the same mechanism as F̂_c.** The contact decision is "gear torque estimate in the push direction − F̂_c > threshold". Measuring the torque too low (offset or k_t ×0.8) makes the contact torque look small, the push lasts until yokTmax, and the arm moves 3.7°. In work item (4), F̂_c +30 % (≈ +0.012 N·m) gave the same result. Here the limit is between ±0.01 and 0.02 N·m. The INA228's own offset is ~1/400 of this; the real risk is the zero calibration and the difference between k_t·i and the true motor torque (e.g. gear efficiency). **Recommendation:** measure the current zero with the motor off before every experiment (could be added to calibration step 3 in `architecture.md`).
- **Delay and window:** in a 1 kHz loop a single conversion (0.54 ms) or an average of 4 is comfortable. Long averaging (≥ 16 ms) spoils the observer. Reading the INA228 at 500 Hz (the `architecture.md` option) means ≈ 2 ms delay, within the safe region.
- **If the current loop slows down** (not the measurement, the torque going to the plant), probing breaks in the twin without friction: at 100 Hz, B13 0.98°. The current loop of mode 3 (500 Hz design) must be at least 200 Hz; between 100 and 500 Hz was not tested.
- **Limit (electrical model):** `arm_sim` is torque-input (ideal mode 3 + the first-order current loop added here). The back EMF of mode 1 (voltage drive) and the R_a, L_a dynamics exist only in the Simscape model (`sm_model_build(..., 'elektrik')`). If the face estimator is to be run in mode 1, it must be tested separately in Simscape; this was not done in this round. Also, aliasing of the PWM ripple was represented by white noise.

### Work item (5b): friction drifting over time and combined errors (8 November 2026)

Script: `simulation/5_planning/drifting_friction.m` (log alongside). `p.FcKay` was added to the twin: the plant's F_c and F_s are multiplied together by m(t) = 1 + (FcKay − 1)·min(t/FcKayT, 1); the F̂_c known to the estimator does not change (off by default, regression clean: only the date changed in the `uncertain_band` and `face_estimator_as5600` logs). The baseline is the "INA228 baseline" condition of 5a (1 kHz, AS5600 on the motor shaft, tuned event+probing, observer torque from the INA228). The estimator uses **F̂_c = 0.9 × nominal**, as recommended in work item (4). The same 42 scenarios.

| Case | H7 | B13 max | Note |
|---|---|---|---|
| F̂_c nominal (×1.0), true nominal | 42/42 | 0.33° | Comparison |
| F̂_c ×0.9, true F_c fixed at ×0.7 … ×1.3 (7 rows) | 42/42 in every row | 0.33–0.57° | Worst \|e\| 0.25° |
| F̂_c ×0.9, true F_c ramping during the run from 1 → ×0.5 / 0.7 / 1.3 / 1.5 | 42/42 in every row | 0.34–0.37° | Impulse in the middle of the drift |
| ±10–20 % corners (true r ×0.9 / 1.1, Ĵ_M ×0.8 / 1.2, true F_c ×0.7 / 1.3; in all of them true mgl ×1.2, K_s ×0.8), 8 corners | 21–42/42 (4 corners 42/42) | 0.35–1.69° | Every failing corner has either true r ×0.9 (backlash believed larger than it is) or Ĵ_M ×0.8 + F_c ×0.7 |
| The same 8 corners + INA228 offset +0.005 N·m and noise 0.003 N·m | 23–42/42 | 0.35–3.92° | The INA error alone was harmless (5a) |
| **Realistic corners** (true r ×0.95 / 1.05, Ĵ_M ×0.9 / 1.1, true F_c ×0.7 / 1.3, mgl ×1.2, K_s ×0.8), 8 corners | 7 corners 42/42, 1 corner 40/42 | 0.38–3.79° | 40/42: r ×0.95, Ĵ_M ×1.1, F_c ×1.3; 179–179.25° from above, wrong face |
| The same realistic corners + INA error | 4 corners 42/42, the others 37–41/42 | 0.38–3.79° | — |
| Twin without friction, r and Ĵ_M ±10–20 % corners | 42/42 in every corner | 0.31–1.09° | — |

- **Drift alone is not a problem.** With F̂_c held at 0.9 × nominal, every row is 42/42 and B13 ≤ 0.57° even when the true friction varies between ×0.5 and ×1.5 (fixed or drifting within the run). The margin for heating-induced F_c drift (typically ±10–30 %) is wide. In work item (4), overestimating F̂_c by 30 % broke probing; here true ×0.7 (F̂_c 1.29 times the true value) was harmless. The difference: here F_s also drops by the same ratio, and the observer torque comes from the INA228. The two cases are not the same; both are in the log.
- **When errors combine, it breaks.** The ranges found safe for single-parameter changes (work item 4: r ×0.9–1.2, Ĵ_M ×0.8–1.3), applied together, drop H7 to 21/42 at some corners. The most dangerous direction is believing the backlash larger than it is (true r ×0.9): the offset pushes the arm too far, and if friction is high, an arm that falls onto the wrong face is not caught.
- **Even at realistic magnitudes the margin is narrow.** With errors 10–25 times the identification accuracy (r 0.2 %, J_M 0.5 %), i.e. r ±5 %, Ĵ_M ±10 %, H7 is 37–42/42. There are two separate symptoms:
  1. **Wrong face** (r ×0.95 + F_c ×1.3): the arm stays on the wrong face when approaching 179–179.25° from above (e ≈ 3.2°). Only in 1–2 scenarios.
  2. **B13 violation** (Ĵ_M ×1.1 + true F_c ×0.7, with or without INA error): H7 42/42, but probing moves the arm 3.5–3.8°. When the motor heats up and friction drops, the fixed 0.12 N·m probing push carries the arm all the way to the opposite face of the gap, and then the controller pulls it back.
- **Interpretation.** These corners are much larger than real identification errors, so they do not mean "the method does not work". But friction drifting over time combined with small model errors is a real risk. If it is also seen on the hardware, there are two candidate measures: (a) scale the probing push (`yokA`) and the contact threshold to the most recently measured friction instead of keeping them fixed; (b) update F̂_c between experiments with a short repeat of D1 (the drift test in experiment protocol §5.4 will measure this). (a) was not tested in the twin.
- **Limit:** the back EMF of mode 1 (voltage drive) is missing here too (the limit from 5a applies). → Closed in work item (5c).

### Work item (5c): face estimator in mode 1, with the motor's electrical side (8 November 2026)

Question: D7 will run in mode 1 (voltage drive, V = R_a·u/K_m). Until now the estimator had only been tested in the torque-input twin. In mode 1 the plant torque becomes u − (K_m²/R_a)·φ̇. The back EMF adds extra damping (K_m²/R_a = 0.0141 N·m·s/rad ≈ 7·b_M), and the probing push weakens as the motor speeds up.

- **Model.** `p.motorElk` was added to `arm_sim.m` (off by default). Fifth state, current: L_a·di/dt = V − R_a·i − K_m·φ̇, plant torque K_m·i. Driver: the vector form of `block_driver.m`: mode 1 voltage, mode 2 back-EMF compensation (K̂_m·v added to V; if `p.elkV = 'gozlemci'`, the observer's ŵ is used instead of v), mode 3 current PI (10 kHz, measurement delayed by one step). Then the DRV8874 current limit (equivalent to 0.43 N·m) and ±12 V. Equivalent motor the same as `sim_param.m`: K_m 0.344 V·s/rad, R_a 8.43 Ω, L_a 2.5 mH. The INA228 sees the true current (K_m·i). The values known to the firmware are `p.KmN` and `p.RaN`.
- **Regression clean.** Only the date line changed in the `uncertain_band` and `face_estimator_as5600` logs.
- **Simscape cross-check** (`simulink/verify_elec.m` → log): against `sm_motor_model` at 30/60/90° × r_gs 0.9 / 1.3, two sensor levels, modes 1–3 (36 cells; 30 met the criterion). In the decaying cells and the oscillating cells at 60–90° the class is the same, and the amplitude and frequency differ by ≤ 0.5 % (mostly ≤ 0.1 %). All cells that missed the criterion are at 30°/r_gs 1.3; this cell is far above the critical boundary (0.9–1.0), V is saturated 35–50 % of the time and the regime is irregular. Amplitude and frequency still agree within 0.02–1.8 %; only the class label flips between 1/4/5. In the same cell the old `sweep_5b` run also gave class 1 in Simscape mode 1 and class 5 in modes 2–3, and it also changed with the initial deviation. In addition, with the realistic sensor at 60° mode 2, one cell with an amplitude of 0.007° (threshold 0.05°) got caught on the class 0/1 distinction; that is the quantisation level.
- **Estimator** (`5_planning/mode1_estimator.m` → log): baseline the same as drifting_friction (F̂_c = 0.9 × nominal, observer torque from the INA228), 42 scenarios.

| Case | torque ref. | mode 1 | mode 2 | mode 2 (ŵ) | mode 3 |
|---|---|---|---|---|---|
| Nominal, with friction | 42/42 | 42/42 | 42/42 | 42/42 | 42/42 |
| Nominal, without friction | 42/42 | 42/42 | 42/42 | — | 42/42 |
| Observer sees the command u instead of the INA228 | 42/42 | 42/42 (also without friction) | — | — | — |
| +INA228 offset 0.005 / noise 0.003 N·m | — | 42/42 | — | — | 42/42 |
| Firmware R̂_a too low (true R_a ×1.25, winding heated) / ×0.9 | — | 42/42 / 42/42 | — | — | — |
| Realistic corners + INA error (8 corners, order: r0.95/1.05 × Ĵ_M 0.9/1.1 × F 0.7/1.3) | 37, 40, 42, 41, 40, 42, 42, 42 (total 326) | 39, **38**, 42, **37**, **38**, 42, 42, 42 (total 320) | — | — | — |
| F_c ×1.3 corners (r ×0.95, Ĵ_M ×0.9 / 1.1), 3 noise seeds | 40/40/40, 41/41/42 | **38/38/38, 37/38/38** | 40/40/40, 41/41/42 | 40/40/40, 42/40/42 | 40/40/40, 41/41/42 |

- **Mode 1 is fine under nominal conditions.** 42/42 in every case tested, B13 ≤ 0.5°. Peak current 0.37 A; V never saturates. Even if the observer sees the command instead of the INA228, 42/42: the back-EMF difference (K_m²/R_a)·ŵ mixes into d̂ in the observer, but since the motor is almost at rest at 179–181°, this difference is small.
- **Mode 1 widens the fragile corner slightly.** Summed over the 8 realistic corners, mode 1 loses 6 more scenarios than torque input (326 → 320 / 336). The loss is concentrated in two places: when the true friction is 30 % higher and the backlash 5 % smaller (2–4 scenarios), and at the corner r ×1.05, Ĵ_M ×0.9, F ×0.7 (2 scenarios). On the other hand, at the corner r ×0.95, Ĵ_M ×0.9, F ×0.7 mode 1 is two scenarios better. The difference is the same with all three noise seeds, so it is not chance. The newly lost ones are approaches to 181° from below: the mirror image, on the other side of vertical, of the "wrong face when approaching 179° from above" symptom in 5b. Mode 2 (back-EMF compensation) recovers the loss completely. It also recovers it when the observer's ŵ is used instead of the true speed. So the cause is back-EMF damping.
- **Interpretation.** These corners are errors 10–25 times the identification accuracy (5b). Mode 1 can be used for D7, but it contributes slightly to the fragility. Mode 2 (with ŵ) is a single line in the firmware: K̂_m·ŵ is added to V, and ŵ is already computed. Mode 3 (10 kHz current loop) has no hardware counterpart (experiment protocol §4/1).
- **Limit:** no PWM switching (averaged model). L_a is an estimate (2.5 mH), K_m and R_a are datasheet equivalents; D1 will measure them.
- **Decision (8 November, approved):** D7 in mode 1; mode 2 (ŵ) is included in the driver code as a fallback option, and if the wrong face is seen at 179/181°, D7 is repeated in mode 2 (`experiment_protocol.md` §4/6).

### The controller's speed = the observer's w^ (6 November 2026, after ESP32 step 4)

Script: `simulation/5_planning/speed_observer.m` (log alongside). In all earlier 42-scenario results `p.fv = Inf`, i.e. the speed term of the P-PI saw the motor speed **without error**. On the hardware this speed will come from the torque observer (`architecture.md` §4.1; on the board `kontrol::HIZ_GOZLEMCI`). `p.vKaynak = 'gozlemci'` was added to the twin (default gives the old behaviour; regression clean, only the date changed in the `uncertain_band` and `face_estimator_as5600` logs). The order is the same as on the board: v is the w^ updated in the face estimator block in that sample. Setup: the INA228 baseline of (5a). Gains (KV, KI, kp = 0.50²·K_s/KV) unchanged.

| Row | With friction H7 / B13 | Without friction H7 / B13 | u RMS last 1 s (with / without friction) [N·m] |
|---|---|---|---|
| Ideal speed (old result) | 42/42 / 0.33° | 42/42 / 0.30° | 0.0377 / 0.0031 |
| **w^, gozW 40 Hz (baseline)** | **42/42 / 0.32°** | **42/42 / 0.30°** | 0.0381 / 0.0041 |
| w^, gozW 30 Hz | 42/42 / 0.32° | 42/42 / 0.30° | 0.0365 / 0.0035 |
| w^, gozW 50 Hz | 42/42 / 0.36° | 42/42 / 0.30° | 0.0383 / 0.0051 |
| w^, gozW 20 Hz | 38/42 / 3.71° | 42/42 / 0.30° | 0.0388 / 0.0032 |
| w^, gozW 80 Hz | 41/42 / 0.37° | 39/42 / 0.29° | 0.0384 / 0.0112 |

- **Conclusion: w^ can replace the ideal speed.** At the baseline (gozW 40 Hz), H7 42/42 in both twins, B13 ≤ 0.32°; the steady-state error (worst 0.18°) is of the same order as with the ideal speed (0.21°). The noise reaching the torque is small: in the twin without friction u RMS rises from 0.0031 to 0.0041 N·m, with no saturation at all. No gain retuning was needed.
- **gozW margin 30–50 Hz.** Most of the degradation at 20 and 80 Hz comes not from the speed source but from the face estimator itself: the same gozW also degrades with the ideal speed (20 Hz: B13 3.70°, because yokTmin = 3/gozW gets longer and d^ slows down; 80 Hz: with the ideal speed too, 40/42 with friction, 41/42 without). What w^ adds at 20 Hz: wrong final face in 4 scenarios with friction (B12 38/42); at 80 Hz, u RMS without friction rises 3.6 times (0.0112). gozW stays at 40 Hz.
- **Board equivalence in this mode** (`6_esp32/ctl_equivalence.m`, `KTL_VKAYNAK=gozlemci`, log `ctl_equivalence_observer_log.txt`): in 81 of 84 scenarios the discrete decisions are identical in all 8000 samples, |Δw^| ≤ 1.5e-7 rad/s, |Δd^| ≤ 4.5e-8 N·m. The remaining 3 (with friction, j 12, 18, 26) are **a single-sample tie**, unrelated to the speed source: the probing "push back → brake" transition is `yol <= ykDm·yokOrta`, ykDm = 275 counts, threshold 0.6·275 = 165, and the travel is exactly 165. The twin, computing in radians in double, finds "not passed"; the board, with counts × float 0.6f (165.0000066), finds "passed". The board brakes 1 ms earlier, and all later samples are identical (equal probe counts). No effect on the result. If desired, both sides can later switch to an integer comparison (10·yol ≤ 6·ykDm).

### Proposed new framing and literature check (5 November 2026, evening; decision above)

When the backlash oscillation disappeared in the twin with motor-side feedback (above, sensor decision), the justification for gain scheduling weakened. The framing proposed instead:

- **Base:** motor-side control without an arm sensor + angle-dependent offset table (φ_ref = θ + sign(sin θ)·r + mgℓ sin θ / K_s).
- **Contribution 1:** in the region where the gravity preload drops to zero (180° and around it), estimating which face the arm rests on from motor current + encoder only, and choosing the offset accordingly.
- **Contribution 2:** online identification of r and K_s from motor signals, using gravity as a known load that varies with angle.
- **Validation:** the AS5600 only as referee.

Targeted check: IEEE 15 queries, web 7 queries, 4 new full texts (Gebler–Holtz 1998, Márton–Lantos 2009, Neubauer 2015, Yao 2026), 8 abstracts/patents; earlier reading was re-screened for these two questions. Details in `../literature/control_survey/targeted_survey_2026-11-05.md` (round 4) and `../literature/reading_notes.md`.

| Part | Verdict | Closest sources |
|---|---|---|
| Base | **Done before** | Neubauer 2015 *Mech. Sci.* (sign(motor torque)·backlash + compliance, the same rule), Ruderman 2016 *TIE*, Weigand 2021 *RCIM*, CNC lost-motion compensation |
| Contribution 1 | **Gap exists, narrow** | Nobody does it directly. Neubauer leaves sign(0) = 0, Yao 2026 picks the face from the sign of the last speed; Malzahn 2014 and Kollár 2002 only observe the problem. The building blocks are known: torque observer (Ruderman–Iwasaki 2016), contact mode estimation (Lagerberg–Egardt 2007, Kaiser 2023), probing with a torque pulse (Gebler–Holtz 1998) |
| Contribution 2 | **Partly done** | r from motor signals: Gebler–Holtz 1998, Márton–Lantos 2009, Han 2016; r using gravity as the measuring tool: **Giovannitti 2022**; K_s from the motor side: Neubauer 2015 (offline), Li 2026 *TIA* (online + gain scheduling). Only the combination remains (at a fixed target, r and K_s together, without an output sensor) |

**Conclusion:** the framing remains "a combination of known methods + a narrow new part". The originality claim must rest on Contribution 1 and show three things: (1) the definition of the band where the face cannot be read from the torque sign (|mgℓ sin θ| ≲ friction + current noise), (2) the observability limit of the face from motor signals only in this band, (3) a working method (first candidate: active probing with a small torque pulse in the style of Gebler–Holtz). Contribution 2 is a supporting layer, built on the cited precedents.

**Technical warning (Contribution 2):** at steady state φ = θ + sign·r + τ_g/K_s and θ is unknown; r and K_s cannot be separated from the motor position alone. Either τ_g is read from the current and converted to θ (mgℓ must be known, insensitive around 90°), or dynamic excitation is needed. Observability should be tested in the twin first.

**Fallback:** if the user finds Contribution 1 too narrow, (a) arm-side feedback + gain scheduling (the first 5 November framing, without a direct competitor in the literature but with a sensor) or (b) dual-loop options remain open.

### What changed from the original framing, what stayed

| Topic | Original framing (24 October) | Current (5 November) |
|---|---|---|
| Goal | Predict the boundary and verify it experimentally | A controller that uses the boundary to prevent oscillation |
| DF + digital twin | The result itself | The tool that produces the tuning table |
| Arm angle sensor (AS5600) | For measuring θ_d | Validation only; the controller does not see it |
| L (source separation) | Mandatory component | Mandatory; even more important after the scope decision |
| O (angle-dependent blending) | Extension | Absorbed into component 1 (scheduling) |
| H (balancing) | Motivation + criterion | Stays as motivation |
| Hardware, rig, experiment protocol | — | Unchanged |

**Angle definition:** θ = 0° arm hanging down, 90° horizontal, 180° straight up. Gravity torque T_g = mgℓ·sin θ: largest at 90°, zero at 0° and 180°.
