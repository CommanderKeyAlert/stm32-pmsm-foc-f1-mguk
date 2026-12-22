# F1 2026 vs 2027 electrical power unit comparisons using STM32 and PMSM
Comparing performance metrics between the 2026 F1 electrical power unit regulations vs 2027 regulations through simulated laps. This project will be simulated using a Field Oriented Control motor drive controlling a 3-phase permenent Magnet Synchronous Motor (PMSM). The project will be simulated using a 1:50,000 scale factor on MATLab/Simulink and an STM32G431 MCU and 3-phase PMSM motor. 

## Hardware Specifications
| Parameter | Model / Specification |
| --- | --- |
| Motor Controller & Inverter | STMicroelectronics `B-G431B-ESC1` (STM32G431 MCU) |
| 3-Phase PMSM | DFRobot `FIT1035` (2208, $12\text{ V}$, 7 pole pairs) |
| Rotor Position Sensor | Built-in `AS5600` magnetic encoder ($3.3\text{ V}$ I²C interface) |
| DC Bus Power Supply | `7SEVEN` $12\text{ V}, 2\text{ A}$ DC adapter + $2.1 \times 5.5\text{ mm}$ screw-terminal DC jack |
| Bench Wiring & Bring-Up | `SP` $0.75\text{ mm}^2$ copper bus wire, jumper wires, Micro-USB data cable, $2.54\text{ mm}$ Berg headers, breadboard |
| Lab / Test Tools | 60W soldering iron + `DT-830D` digital multimeter |

## Software Toolchain
| Parameter | Software
| --- | --- |
| Simulation & Plant Modeling | MATLAB / Simulink, Simscape Electrical | Active |
| Control Design | Motor Control Blockset
| Embedded IDE & Build System | VS Code, PlatformIO
| Firmware & FOC Library | SimpleFOC (C++)
| Real-Time Telemetry | Teleplot 
| Version Control | Git / GitHub Desktop 

## Milestone 1: Open-loop simulation
* **Goal:**
To validate the 3-phase inverter and PMSM plant before closing the feedback loop.

* **Description:** The PMSM was driven in a open-loop setup with three-phase sine waves of 0.3 amplitude and 20π rad/s frequency (10Hz) each 120° apart powered by a 12V DC bus. Simulink setup below: ![alt text](<images/1/setup.png>)

* **Prediction:** Motor should spin at $\omega = \frac{2 \pi f_e}{P} = \frac{2 \pi (10)}{7} \approx 8.98\text{ rad/s}$ ($P$ = pole pairs = $7$, $f_e$ = electrical frequency = $10\text{ Hz}$).

* **Output:**
In open-loop operation, the stator magnetic field rotates without rotor-angle feedback. Between $t = 0\text{--}0.05\text{ s}$, initial misalignment between the rotor and stator field causes spring-like oscillation, inducing irregular back-EMF that distorts the startup currents.![alt text](<images/1/motor speed.png>)
Once damped into synchronous lock, the rotor settles at $8.98\text{ rad/s}$, and the phase currents settle into balanced $0.35\text{ A}$ sine waves spaced $120^\circ$ apart. ![Open-loop phase currents](./images/2a/open_loop_current.png)
Milestone 2 (Closed-Loop FOC) eliminates this startup transient by locking the stator field at $90^\circ$ to the rotor by constantly providing feedback of the electrical angle of the rotor through the motion sensor and adjusting the 3-phase currents to match orthogonally. 

## Milestone 2: Closed-Loop Simulation
Closed the inner $d/q$ current control loops in `simulation/pmsm_foc_model.slx` around the $20\text{ kHz}$ discrete sample period `T_s_ctrl` ($50\ \mu\text{s}$) using pole-zero cancellation PI gains (`Kp = L * w_bw`, `Ki = R * w_bw` at $f_{\text{bw},i} = 200\text{ Hz}$) with $\pm V_{\text{dc}}/2$ ($\pm 6\text{ V}$) output saturation and `clamping` anti-windup.

### Milestone 2A
* **Goal**:
To observe the motors AC currents in the rotors d and q reference frames.
* **Description**:

Clarke and Park transformations were tapped to the inverter current sensor. The Park transform electrical angle inputs were taken from the Ideal motion sensor reading. 
![alt text](images/2a/setup.png)
* **Prediction:**

The d,q graphs should collapse to 0Hz DC lines becuase they are rotating at the same frequency as the rotor. 
* **Output**

 Verified `Current Sensor` $\rightarrow$ `Demux` $\rightarrow$ `Clarke Transform` $\rightarrow$ `Park Transform` flattens steady-state open-loop currents to DC.
### Milestone 2B (Closed-Loop Step Response)
![alt text](<images/2b/closed loop setup.png>) 
Commanded $I_{d,\text{ref}} = 0\text{ A}$ and $I_{q,\text{ref}}: 0 \rightarrow 0.5\text{ A}$ at $t = 0.4\text{ s}$.
  * **Transient & Speed:** $I_q$ rose in $\sim 1.75\text{–}2\text{ ms}$ while the unloaded rotor accelerated cleanly to $\omega_{\text{mech}} \approx 120\text{ rad/s}$ as seen here:
  ![alt text](<images/2b/motor speed.png>)
  * **DC-Bus Back-EMF Ceiling:** At $120\text{ rad/s}$, back-EMF reached $E_q = P \psi_m \omega_{\text{mech}} = 7 \times 0.006 \times 120 = 5.04\text{ V}$, leaving $6.0 - 5.04 = 0.96\text{ V}$ across $R_s = 5.0\ \Omega$ and naturally limiting unloaded steady-state $I_q$ to $\sim 0.19\text{–}0.20\text{ A}$ (matching the predicted bus-limited equilibrium).

![Closed-loop Id & Iq step response](./images/2b/Id&Iq%20closed%20loop.png)


### Milestone 2C
* **Goal:**
Test field weakening on the Id current 

* **Descirption:**
Field weakening was done by changing the constant current Id = 0A to -0.3A. Field weakening is only effective when the motor draws the full inverter current of:
$$\frac{V_{max}}{R_s} = \frac{6}{5}= 1.2A$$
In order to prevent overcurrent draw the commanded $I_d$ and $I_q$ should follow this equation:
$$\sqrt{I_q^2+I_d^2} = 1.2A$$

Below 1.2A the Iq has headroom and so changing Id will place little to no effect on the motor speed.
![alt text](images/2c/field_weakening_setup.png)
* **Prediction:**
With independent $\pm 6.0\text{ V}$ PI saturation ($V_{q,\max} = V_{\text{dc}}/2 = 6.0\text{ V}$):
$$V_{q} = I_q R_s + E_q$$
$E_q$ is the back-emf
$$E_q = P\,\omega_{\text{mech}}\,(\psi_m + L_d I_d) = \omega_{\text{mech}}\,(0.042 + 0.0105\,I_d)$$
From steady-state shaft torque balance ($\frac{3}{2}P\psi_m I_q = T_{\text{load}} + B_m\omega_{\text{mech}}$):
$$I_q = \frac{T_{\text{load}} + B_m\,\omega_{\text{mech}}}{\frac{3}{2}P\psi_m} = \frac{T_{\text{load}} + 10^{-4}\,\omega_{\text{mech}}}{0.063}$$
Substituting $I_q$ and $E_q$ gives the general speed equation including shaft load $T_{\text{load}}$:
$$6.0 = \left(\frac{T_{\text{load}} + 10^{-4}\,\omega_{\text{mech}}}{0.063}\right)(5) + \omega_{\text{mech}}\,(0.042 + 0.0105\,I_d)$$
Plugging in $T_{\text{load}} = 0$ at $I_d = -0.3\text{ A}$:
$$6.0 = \omega_{\text{mech}}\,(0.00794 + 0.042 - 0.00315)\implies \omega_{\text{mech}} = \frac{6.0}{0.04679} \approx \mathbf{128.2\text{ rad/s}}$$

To prevent current overdraw:

 ($\sqrt{I_q^2 + I_d^2} \le 1.2\text{ A}$) at $I_d = -0.3\text{ A}$, we cap commanded $I_{q,\text{ref}}$ as:
$$I_{q,\text{ref,max}} = \sqrt{1.2^2 - (-0.3)^2} = \sqrt{1.35} \approx \mathbf{1.162\text{ A}}$$

* **Output:**
The motor spins to around 128.8 rad/s as seen here 
![alt text](images/2c/id_field_weakening_speed.png)
This is a 8 rad/s increase in speed from 120 rad/s which shows the effectivness of field weakening. In future cases in the simulation of the F1 car, field weakening can be used to a performance advantage. 

### Milestone 2D
* **Goal:**
Adding a mechanical load to analyze the behaviour of the motor and find the motor load limits. 

* **Descirption:**
The motor load limits will be tested with and without field weakening. Using the voltage limited state equation we can get the torque at which the motor speed is 0 rad/s. The test mechanical load is added to the rotor shaft from a ideal torque source.

**Without field weakening**
* **Prediction:**
Using the previous equation:
$$6 = \left(\frac{T_{\text{load}} + 10^{-4}\,\omega_{\text{mech}}}{0.063}\right)(5) + \omega_{\text{mech}}\,(0.042 + 0.0105\,I_d)$$


$$I_d = 0A,  \omega _{mech} = 0\, rad/s$$
We get the stall torque as:

$$T_{load} = 0.0756 \, Nm $$
Commanding $I_d = 0A$ and $I_q = 1.2A$

* **Output**

As seen the motor stalls at 0 rad/s:
![alt text](images/2d/stalled_speed_without_field_weakening.png)

**With field weakening**
* **Prediction:**
($\omega_{\text{mech}} = 0\text{ rad/s}$) with $I_d = -0.3\text{ A}$ and $I_q = 1.162\text{ A}$ ($V_q = 1.162 \times 5 = 5.81\text{ V} \le 6.0\text{ V}$):

$$\omega _{mech} = 0\, rad/s$$

$$T_{\text{load}} = \frac{3}{2}P\psi_m I_q - B_m\omega_{\text{mech}} = 0.063\,(1.162) - 0 = \mathbf{0.0732\text{ N}\cdot\text{m}}$$


The equation reveals that when we perform field weakening the stall torque actually reduces. Previously it was seen that by reducing $I_d$ the back emf was reduced as seen here: 
$$E_q = P\,\omega_{\text{mech}}\,(\psi_m + L_d I_d)$$
Hence we got a higher top speed. But at low speeds the speed is not sufficient yet to produce enough back emf for $I_d$ to be effective because we are applying the load torque from 0 rad/s. As a result by setting $I_d=-0.3\text{ A}$ we compensate by reducing $I_q = 1.2 \rightarrow 1.162\text{ A}$. Hence torque output is reduced and stall torque reduces.

Commanding $I_d = -0.3A$ and $I_q = 1.162 A$
* **Output:**
We see as predicted that the motor stalls at 0.0732 Nm:
![alt text](images/2d/stalled_speed_with_field_weakening.png)

This shows that field weakening is highley effective only at higher speeds when back emf is prominent and can be adverse when accelerating from a standstill.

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
   This setup also highlights the open loop problem where the rotors magnets are naturally aligned with the stators rotating field producing Iq ≈ 0A and Id > 0A. This will be resolved by closing the loop. 

4. Closed-Loop Algebraic Loop Across `Parallel P Gain` & `Average-Value VSC` (2b)
   - Symptom: Closing the feedback loop threw a Simulink algebraic loop error through `Current Sensor` $\rightarrow$ `Clarke`/`Park` + `Gain`/`Trig` $\rightarrow$ `PID` (`Parallel P Gain`) $\rightarrow$ `Inverse Park`/`Inverse Clarke` $\rightarrow$ `Saturation` $\rightarrow$ `Modwave`.
   - Root Cause: 
   The PI controller cannot accept feedback and output voltage commands at the same instance causing a circular dependency which Simulink could not resolve. 
   - Fix: Instead a discrete `Unit Delay` block with (`SampleTime = T_s_ctrl(50µs)`, `InitialCondition = 0`) after `Saturation [-1, 1]` before `ModWave` was placed. This also simulates the pulse width modulation cycle on the STM32 which gives time for the FOC to calculate a new duty cycle, update thresholds, and produce a smooth sine wave every cycle. 

5. Closed-Loop Rotor Stall & $I_d$ Rail Saturation from Masked `Demux` / `-P` Bug (2b)
   - Symptom: At the $t = 0.4\text{ s}$ step, $\omega_{\text{mech}}$ spiked $> 20\text{ rad/s}$ and rang down to $0\text{ rad/s}$ like a damped spring, locking electrical angle at $-1.2\text{ rad}$ with $I_d \approx 1.38\text{ A}$ (rail-saturated) and $I_q = 0\text{ A}$.
   ![Closed-loop fault currents](./images/2b/Id&Iq%20closed%20loop%20error.png)
   ![Closed-loop locked electrical angle](./images/2b/electrical%20angle%20closed%20loop%20error.png)
   - Root Cause: Two coupled bugs: (a) `Demux` port `3` ($I_c$) had been wired into `Clarke Transform` port `b` instead of port `2` ($I_b$), negating $I_\beta$ and masking a reversed frame behind `Gain (-P)` in open-loop Milestone 2A; and (b) when `Inverse Clarke` drove the motor in true $(a, b, c)$ sequence, `Inverse Park (-P)` rotated the stator field opposite to the rotor's true `+P` motion, forcing the rotor into magnetic lockup. (Fixing only `Demux` while keeping `-P` allowed $I_q = 0.5\text{ A}$ into a stalled zero-speed rotor with zero back-EMF, shown below.)
   ![Closed-loop stalled -P run (no back-EMF)](./images/2b/Id&Iq%20closed%20loop%20no%20back%20emf%20.png)
   - Fix: Rewired `Demux` port `2` ($I_b$) to `Clarke Transform` port `b` and changed `Gain` to `+P` so forward `Clarke`/`Park`, `Inverse Park`/`Inverse Clarke`, and the `PMSM` share the same positive sequence—restoring spin-up to $120\text{ rad/s}$ and expected back-EMF behavior (see Milestone 2B plot above).


## F1 2026 vs. 2027 MGU-K Supervisory Comparison
Once the inner $I_d$/$I_q$ FOC current loop is validated, a selectable **2026 vs. 2027 F1 Electrical Power Unit Supervisory Layer** ($1:50{,}000$ power-scaled) will be layered above the current controller—first in Simulink, then ported to the `B-G431B-ESC1` with $V_{\text{bus}} > 13.2\text{ V}$ regen clamping:


**Regulations Comparison:**
<div align="center">
<table>
<tr>
<td valign="top">

**F1 Regulations**

| Reg_year | 2026 | 2027 |
| :--- | :---: | :---: |
| **Standard Deployment** | 350 kW | 300 kW |
| **Overtake Deployment** | 350 kW | 350 kW |
| **Peak Harvesting** | 350 kW | 375 kW |
| **ICE Power Share** | 400 kW | 420 kW |
| **Usable Battery Window** | 4.0 MJ | 4.5 MJ |
| **Per-Lap Recharge Cap** | 8.0 MJ | Unreleased |

</td>
<td align="center" valign="middle">

**1 : 50,000**<br>**Scale**<br>**&rarr;**

</td>
<td valign="top">

**Bench-Scaled (`init_pmsm_param.m`)**

| Reg_year | 2026 | 2027 |
| :--- | :---: | :---: |
| **Standard Deployment** | 7.0 W | 6.0 W |
| **Overtake Deployment** | 7.0 W | 7.0 W |
| **Peak Harvesting** | 7.0 W | 7.5 W |
| **ICE Power Share** | 8.0 W | 8.4 W |
| **Usable Battery Window** | 80 J | 90 J |
| **Per-Lap Recharge Cap** | 160 J | `inf` (swept) |

</td>
</tr>
</table>
</div>

* **Test Method & Extracted Metrics:** Run both modes against the same scaled real-circuit telemetry trace (speed, throttle, brake) and compare:
  * **Deployment & Regen:** Electrical Wh deployed ($+I_q$) vs. harvested ($-I_q$).
  * **Superclipping Penalty:** Straight-line superclip duration ($\text{s/lap}$ at $100\%$ throttle with forced $-I_q$) and speed drop.
  * **Energy Buffer & Efficiency:** Virtual $\text{SoC}(t)$ trajectory, cumulative $I^2 R_s$ copper losses, round-trip efficiency $\eta$, and $V_{\text{bus}}$ safety-clamp activations.

## Project Roadmap
- Milestone 1: Open-loop 3-phase PMSM plant validation (`simulation/pmsm_foc_model.slx`).
- Milestone 2A–2D: Clarke/Park transforms, closed-loop $I_d$/$I_q$ PI control, field weakening ($I_d < 0$), and mechanical stall-torque load limits (SPWM).
- Upcoming Simulation: `racecar ext & ICE power` chassis plant, SVPWM upgrade, and `FIT1035` motor parameter profiling.
- Milestone 3–4 (Hardware Bring-Up): Verify `AS5600` encoder at $3.3\text{ V}$ (`J4`), solder $0.75\text{ mm}^2$ DC bus harness, and deploy SimpleFOC on the STM32 `B-G431B-ESC1` for Sim-to-Real validation.
- Milestone 5 (Full Racecar + F1 Simulator): Build `F1_Supervisor` (`2026` vs. `2027` rules, virtual `SoC`, superclipping, $V_{\text{bus}} > 13.2\text{ V}$ regen clamp) and port onto the STM32 hardware.
