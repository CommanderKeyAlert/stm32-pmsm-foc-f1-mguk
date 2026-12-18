# 3-phase-PMSM-FOC-Inverter
## Overview
A closed loop Field Oriented Control (FOC) motor drive controlling a 3-phase Permanent Magnet Synchronous Motor (PMSM) from a DC bus.The project includes real time embedded C++ firmware running on a STM32G431 MCU inverter with Simulink controller modelling. 

## Hardware Specifications
| Parameter | Model |
| --- | --- |
| Motor controller & Inverter | STMicroelectronics B-G431B-ESC1 (STM32G431 MCU) |

## Software Toolchain 
| Parameter | Software |
| --- | --- |
| Simulation & Plant Modelling| Matlab/Simulink, Simscape Electrical| 
| Control Desisgn| Motor Control Blockset|

## Milestone 1: Open-loop simulation
To validate the 3-phase inverter and PMSM plant before closing the feedback loop, the motor was driven in a open-loop setup with balanced three-phase sine waves from DC bus. 

# Physics & Observation:
In open-loop operation, the stator magnetic field rotates without rotor-angle feedback. Between $t = 0\text{--}0.05\text{ s}$, initial misalignment pulls the rotor backward (dipping to $-13\text{ rad/s}$) and causes spring-like oscillation, inducing irregular back-EMF that distorts the startup currents.

### Steady-State Validation: 
Once damped into synchronous lock, the rotor settles at $\omega_{\text{mech}} = \frac{2\pi \cdot 10\text{ Hz}}{7} \approx 8.98\text{ rad/s}$, and the phase currents settle into balanced $0.35\text{ A}$ sine waves spaced $120^\circ$ apart. Milestone 2 (Closed-Loop FOC) eliminates this startup transient by locking the stator field at $90^\circ$ to the rotor.

![Open-loop rotor speed](./images/1/open_loop_speed.png)
![Open-loop phase currents](./images/2a/open_loop_current.png)

## Milestone 2: Closed-Loop FOC ($I_d = 0$, $I_q$ Step Response)
Closed the inner $d/q$ current control loops in `simulation/pmsm_foc_model.slx` around the $20\text{ kHz}$ discrete sample period `T_s_ctrl` ($50\ \mu\text{s}$) using pole-zero cancellation PI gains (`Kp = L * w_bw`, `Ki = R * w_bw` at $f_{\text{bw},i} = 200\text{ Hz}$) with $\pm V_{\text{dc}}/2$ ($\pm 6\text{ V}$) output saturation and `clamping` anti-windup.

* **Milestone 2A (Forward Sensing Chain):** Verified `Current Sensor` $\rightarrow$ `Demux` $\rightarrow$ `Clarke Transform` $\rightarrow$ `Park Transform` flattens steady-state open-loop currents to DC.
* **Milestone 2B (Closed-Loop Step Response):** Commanded $I_{d,\text{ref}} = 0\text{ A}$ and $I_{q,\text{ref}}: 0 \rightarrow 0.5\text{ A}$ at $t = 0.4\text{ s}$.
  * **Transient & Speed:** $I_q$ rose in $\sim 1.75\text{–}2\text{ ms}$ while the unloaded rotor accelerated cleanly to $\omega_{\text{mech}} \approx 120\text{ rad/s}$.
  * **DC-Bus Back-EMF Ceiling:** At $120\text{ rad/s}$, back-EMF reached $E_q = P \psi_m \omega_{\text{mech}} = 7 \times 0.006 \times 120 = 5.04\text{ V}$, leaving $6.0 - 5.04 = 0.96\text{ V}$ across $R_s = 5.0\ \Omega$ and naturally limiting unloaded steady-state $I_q$ to $\sim 0.19\text{–}0.20\text{ A}$ (matching the predicted bus-limited equilibrium).

![Closed-loop Id & Iq step response](./images/2b/Id&Iq%20closed%20loop.png)

## Engineering Challenges & Debugging Log
1. Simscape "Number of variables exceeds number of equations" Error (1)
   - Symptom: Simulation log threw "Number of variables exceeds number of equations" upon running model.
   - Root cause: Missing Mechanical Rotational Reference on the sensor casing port C. 
   - Fix: Connected the Ideal Rotational Motion Sensor port C to Mechanical Rotational Reference block.

2. Unresponsive Motor Plant (1)
   - Symptom: Simulation ran cleanly, but phase currents and rotor speed stayed flat at zero.
   - Root Cause: Traced internal Simscape nodes using `sscexplore(out.simlog)` and inspected `p.v` on the DC Voltage Source, revealing the DC bus voltage parameter had been left at $0\text{ V}$.
   - Fix: Set the DC Voltage Source constant voltage to `V_dc` ($12\text{ V}$), restoring balanced 3-phase currents and synchronous rotation.

3. Park axes rotating at 20Hz while the stator vector rotation at 10Hz (2a)
   - Symptom: The feedback Id and Iq graph of the pmsm oscillated to sine waves seen in the scope.![mismatch path](./images/2a/mismatched%20rotation%20park&stator.png) Moreover from the park axes frame the stator vector was rotating at 20Hz while both the vectors are supposed to rotate at 10Hz in the same direction. 
   - Root Cause: The park axes was physically rotating in the opposite direction relative to the stator vector caused by the sign conventions of the ideal rotational motion sensor and park transform angle. 
   - Fix: The gain P was changed to -P and the Id and Iq vector graphs collapsed to stragit DC lines of around 0.35A and 0A respectively.![Id & Iq](./images/2a/openloop_IdIq.png) 

4. Closed-Loop Algebraic Loop Across `Parallel P Gain` & `Average-Value VSC` (2b)
   - Symptom: Closing the feedback loop threw a Simulink algebraic loop error through `OUTPUT_1_0` $\rightarrow$ `Clarke`/`Park` + `Gain`/`Trig` $\rightarrow$ `PID` (`Parallel P Gain`) $\rightarrow$ `Inverse Park`/`Inverse Clarke` $\rightarrow$ `Saturation` $\rightarrow$ `INPUT_1_1_1..3`.
   - Root Cause: Even in a discrete PI controller, the proportional path has direct feedthrough, creating an instantaneous circular dependency across both the current feedback and trig angle paths into the Simscape converter.
   - Fix: Inserted a discrete `Unit Delay` (`SampleTime = T_s_ctrl`, `InitialCondition = 0`) after `Saturation [-1, 1]` before `ModWave`, breaking all feedback paths in one place while modeling the 1-PWM-cycle STM32 timer preload delay.

5. Closed-Loop Rotor Stall & $I_d$ Rail Saturation from Masked `Demux` / `-P` Bug (2b)
   - Symptom: At the $t = 0.4\text{ s}$ step, $\omega_{\text{mech}}$ spiked $> 20\text{ rad/s}$ and rang down to $0\text{ rad/s}$ like a damped spring, locking electrical angle at $-1.2\text{ rad}$ with $I_d \approx 1.38\text{ A}$ (rail-saturated) and $I_q = 0\text{ A}$.
   ![Closed-loop fault currents](./images/2b/Id&Iq%20closed%20loop%20error.png)
   ![Closed-loop locked electrical angle](./images/2b/electrical%20angle%20closed%20loop%20error.png)
   - Root Cause: Two coupled bugs: (a) `Demux` port `3` ($I_c$) had been wired into `Clarke Transform` port `b` instead of port `2` ($I_b$), negating $I_\beta$ and masking a reversed frame behind `Gain (-P)` in open-loop Milestone 2A; and (b) when `Inverse Clarke` drove the motor in true $(a, b, c)$ sequence, `Inverse Park (-P)` rotated the stator field opposite to the rotor's true `+P` motion, forcing the rotor into magnetic lockup. (Fixing only `Demux` while keeping `-P` allowed $I_q = 0.5\text{ A}$ into a stalled zero-speed rotor with zero back-EMF, shown below.)
   ![Closed-loop stalled -P run (no back-EMF)](./images/2b/Id&Iq%20closed%20loop%20no%20back%20emf%20.png)
   - Fix: Rewired `Demux` port `2` ($I_b$) to `Clarke Transform` port `b` and changed `Gain` to `+P` so forward `Clarke`/`Park`, `Inverse Park`/`Inverse Clarke`, and the `PMSM` share the same positive sequence—restoring spin-up to $120\text{ rad/s}$ and expected back-EMF behavior (see Milestone 2B plot above).



## Planned Extension: F1 2026 vs. 2027 MGU-K Supervisory Comparison
Once the inner $I_d$/$I_q$ FOC current loop is validated, a selectable **2026 vs. 2027 F1 Electrical Power Unit Supervisory Layer** ($1:50{,}000$ power-scaled) will be layered above the current controller—first in Simulink, then ported to the `B-G431B-ESC1` with $V_{\text{bus}} > 13.2\text{ V}$ regen clamping:

* **Rulesets Compared (`Reg_Year` switch):**
  * **Early 2026 Baseline:** $350\text{ kW}$ deployment ($7.0\text{ W}$ scaled), $4.0\text{ MJ}$ usable battery window, $8\text{ MJ/lap}$ recharge cap (dialed to $7\text{ MJ}$ mid-2026), and straight-line superclipping ($250\text{ kW} \rightarrow 350\text{ kW}$ bursts).
  * **2027 Evolution:** $300\text{ kW}$ standard deployment ($6.0\text{ W}$ scaled; $350\text{ kW}$ Overtake), $4.5\text{ MJ}$ usable battery window, and $375\text{ kW}$ peak harvesting ($7.5\text{ W}$ scaled).
* **Test Method & Extracted Metrics:** Run both modes against the same scaled real-circuit telemetry trace (speed, throttle, brake) and compare:
  * **Deployment & Regen:** Electrical Wh deployed ($+I_q$) vs. harvested ($-I_q$).
  * **Superclipping Penalty:** Straight-line superclip duration ($\text{s/lap}$ at $100\%$ throttle with forced $-I_q$) and speed drop.
  * **Energy Buffer & Efficiency:** Virtual $\text{SoC}(t)$ trajectory, cumulative $I^2 R_s$ copper losses, round-trip efficiency $\eta$, and $V_{\text{bus}}$ safety-clamp activations.

## Next Steps
- [x] Milestone 1: Build and validate open-loop 3-phase PMSM plant in Simulink (`simulation/pmsm_foc_model.slx`).
- [x] Milestone 2: Add Clarke/Park transforms and closed-loop $I_d$/$I_q$ PI current controllers ($I_d = 0$, $I_q$ step response).
- [ ] Milestone 2C (Simulink F1 Prep): Add mechanical shaft load + field weakening ($I_d < 0$), then layer the F1 2026 vs. 2027 MGU-K supervisor (`Reg_Year` switch, $1:50{,}000$ power caps, virtual SoC, wet-mode slew limiter) and one-way DC bus ($V_{\text{bus}} > 13.2\text{ V}$ regen clamp).
- [ ] Milestone 3: Hardware bring-up and encoder verification on the STM32 `B-G431B-ESC1`.
- [ ] Milestone 4: Deploy closed-loop FOC firmware and compare benchtop waveforms against Simulink.
- [ ] Milestone 5: Port the F1 2026 vs. 2027 MGU-K supervisory comparison onto the STM32 `B-G431B-ESC1` for Sim-to-Real validation.

