# Engineering Challenges & Debugging Log

[← Back to README](../README.md) · [← Simulation Log](simulation_log.md)

---

### 1. Simscape "Number of variables exceeds number of equations" (Milestone 1)
* **Symptom:** Simulation failed immediately on startup with a Simscape equation-count mismatch.
* **Root Cause:** Missing `Mechanical Rotational Reference` on the `Ideal Rotational Motion Sensor` casing port `C`.
* **Fix:** Connected sensor port `C` to a `Mechanical Rotational Reference` block.

---

### 2. Unresponsive Motor Plant (Milestone 1)
* **Symptom:** Simulation ran without errors, but phase currents and rotor speed stayed at zero.
* **Root Cause:** Traced internal nodes via `sscexplore(out.simlog)` and found the `DC Voltage Source` amplitude (`p.v`) was left at `0 V`.
* **Fix:** Set the DC source voltage to `V_dc` (`12 V`), restoring balanced 3-phase currents and `8.98 rad/s` synchronous spin.

---

### 3. Park Frame Rotating Opposite to Stator Vector (Milestone 2A)
* **Symptom:** Feedback $I_d$ and $I_q$ oscillated at `20 Hz` instead of collapsing to DC while the stator field rotated at `10 Hz`.
* **Root Cause:** Opposite rotation sign convention between the motion sensor and the `Park Transform` angle caused the $d/q$ frame to spin backwards relative to the stator field.
* **Fix:** Initially flipped electrical angle gain to `-P` (later resolved properly in Bug #5 below once phase `b` wiring was corrected).

![Mismatched rotation between Park frame and stator](images/2a/mismatched%20rotation%20park&stator.png)
![Flattened open-loop Id and Iq](images/2a/openloop_IdIq.png)

---

### 4. Closed-Loop Algebraic Loop Across PI & VSC (Milestone 2B)
* **Symptom:** Closing the $I_d/I_q$ feedback loop triggered a Simulink algebraic loop error across `Current Sensor` $\rightarrow$ `Clarke`/`Park` $\rightarrow$ `PID` $\rightarrow$ `Inverse Park`/`Inverse Clarke` $\rightarrow$ `ModWave`.
* **Root Cause:** Direct feedthrough from current sensing back into voltage commands at the same simulation instant created a circular dependency.
* **Fix:** Added a discrete `Unit Delay` (`SampleTime = T_s_ctrl = 50 us`, `InitialCondition = 0`) after `Saturation [-1, 1]` before `ModWave`, modeling the STM32's 1-PWM-cycle update delay.

---

### 5. Rotor Stall & $I_d$ Rail Saturation from Masked `Demux` / `-P` Bug (Milestone 2B)
* **Symptom:** On an $I_q$ step at $t = 0.4\text{ s}$, speed spiked and rang back to `0 rad/s`, locking electrical angle at `-1.2 rad` with $I_d \approx 1.38\text{ A}$ and $I_q = 0\text{ A}$.
* **Root Cause:** `Demux` port `3` ($I_c$) was wired into `Clarke Transform` port `b` instead of port `2` ($I_b$), negating $I_\beta$. That sign flip had been masked by `Gain (-P)` in open loop, causing `Inverse Park (-P)` to drive the stator opposite to the rotor under closed-loop control.
* **Fix:** Rewired `Demux` port `2` ($I_b$) into `Clarke Transform` port `b` and restored `+P` across all transforms.

![Closed-loop fault currents](images/2b/Id&Iq%20closed%20loop%20error.png)
![Closed-loop locked electrical angle](images/2b/electrical%20angle%20closed%20loop%20error.png)
![Closed-loop stalled -P run with zero back-EMF](images/2b/Id&Iq%20closed%20loop%20no%20back%20emf%20.png)

---

### 6. Algebraic Loop & Discontinuity Warnings in `racecar ext & ICE power` (Milestone 2E)
* **Symptom:** Coupling `racecar ext & ICE power` to `Ideal Torque Source` triggered algebraic-loop and discontinuity warnings across `Abs`, `Saturation`, `Divide`, and `Sum`.
* **Root Cause:** Shaft speed `w_mech` fed directly back into `Ideal Torque Source` through non-smooth blocks in continuous time.
* **Fix:** Inserted a discrete `Unit Delay` (`SampleTime = T_s_ctrl = 50 us`) before `T-ext` inside `racecar ext & ICE power`. Since `50 us` is negligible relative to `J_eq = 4.0e-3 kg·m²`, the dynamics remain unchanged with zero warnings.
