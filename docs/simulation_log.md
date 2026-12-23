# Simulation & Bench Profiling Log

[← Back to README](../README.md) · [Debugging Log →](debugging_log.md)

---

## Milestone 1: Open-Loop 3-Phase PMSM Plant
* **Goal:** Validate the 3-phase inverter and PMSM plant before closing the feedback loop.
* **Setup:** Drove the PMSM open-loop from a `12 V` DC bus with balanced 3-phase sine waves (`0.3` modulation amplitude, `10 Hz` / $20\pi\text{ rad/s}$).
* **Result:** After a `0–0.05 s` alignment transient, the rotor locked synchronously at **`8.98 rad/s`** ($\frac{2\pi(10)}{7}$) with balanced **`0.35 A`** phase currents $120^\circ$ apart.

$$\omega_{\text{mech}} = \frac{2\pi f_e}{P} = \frac{2\pi(10)}{7} \approx 8.98\text{ rad/s}$$

![Milestone 1 Simulink setup](images/1/setup.png)
![Milestone 1 rotor speed](images/1/motor%20speed.png)
![Open-loop 3-phase currents](images/2a/open_loop_current.png)

---

## Milestone 2A: Forward Clarke & Park Sensing Chain
* **Goal:** Verify AC phase currents transform cleanly into DC $I_d/I_q$ values in the rotor frame.
* **Setup:** Tapped `Current Sensor` $\rightarrow$ `Demux` $\rightarrow$ `Clarke Transform` $\rightarrow$ `Park Transform` using electrical angle $\theta_e = P\theta_{\text{mech}}$.
* **Result:** Steady-state $I_d$ and $I_q$ collapsed cleanly to flat `0 Hz` DC signals (`~0.35 A` and `~0 A` in open loop).

![Milestone 2A sensing setup](images/2a/setup.png)

---

## Milestone 2B: Closed-Loop Id and Iq Current Step Response
* **Goal:** Validate discrete `20 kHz` (`T_s_ctrl = 50 us`) $I_d/I_q$ PI control with `clamping` anti-windup and $\pm 6.0\text{ V}$ SPWM limits.
* **Setup:** Commanded $I_{d,\text{ref}} = 0\text{ A}$ and stepped $I_{q,\text{ref}}: 0 \rightarrow 0.5\text{ A}$ at $t = 0.4\text{ s}$ (PI bandwidth $f_{\text{bw},i} = 200\text{ Hz}$).
* **Result:** $I_q$ tracked in **`~1.75–2 ms`** while the unloaded rotor spun up to **`~120 rad/s`**, where back-EMF ($E_q = 5.04\text{ V}$) naturally limited steady-state current to **`0.19–0.20 A`**.

$$E_q = P\psi_m\omega_{\text{mech}} = 7(0.006)(120) = 5.04\text{ V} \implies I_q \approx \frac{6.0 - 5.04}{5.0} = 0.192\text{ A}$$

![Closed-loop setup](images/2b/closed%20loop%20setup.png)
![Closed-loop rotor speed](images/2b/motor%20speed.png)
![Closed-loop Id & Iq step response](images/2b/Id&Iq%20closed%20loop.png)

---

## Milestone 2C: Field Weakening
* **Goal:** Extend motor top speed beyond the `120 rad/s` back-EMF ceiling using negative $d$-axis current ($I_d < 0$).
* **Setup:** Shifted $I_{d,\text{ref}}$ from `0 A` to `-0.3 A` while respecting the inverter current circle $\sqrt{I_d^2 + I_q^2} \le 1.2\text{ A}$.
* **Result:** Unloaded top speed increased by `+8.8 rad/s` to **`~128.8 rad/s`**, matching the **`128.2 rad/s`** analytical prediction.

$$V_q = I_q R_s + P\omega_{\text{mech}}(\psi_m + L_d I_d) = 6.0\text{ V}, \qquad I_{q,\max} = \sqrt{1.2^2 - (-0.3)^2} \approx 1.162\text{ A}$$

![Field weakening setup](images/2c/field_weakening_setup.png)
![Field weakening speed](images/2c/id_field_weakening_speed.png)

---

## Milestone 2D: Mechanical Load and Stall Torque Limits
* **Goal:** Verify peak stall torque capacity with and without field weakening.
* **Setup:** Applied a shaft load via an `Ideal Torque Source` at $\omega_{\text{mech}} = 0\text{ rad/s}$ under peak current (`1.2 A`).
* **Result:** Confirmed stall ceilings of **`0.0756 N·m`** ($I_d = 0\text{ A}, I_q = 1.2\text{ A}$) vs. **`0.0732 N·m`** ($I_d = -0.3\text{ A}, I_q = 1.162\text{ A}$)—showing field weakening trades away low-speed torque for high-speed headroom.

$$T_e = \frac{3}{2}P\psi_m I_q = 0.063\,I_q \implies \begin{cases} 0.063(1.2) = \mathbf{0.0756\text{ N}\cdot\text{m}} & (I_d = 0) \\ 0.063(1.162) = \mathbf{0.0732\text{ N}\cdot\text{m}} & (I_d = -0.3\text{ A}) \end{cases}$$

![Stall torque without field weakening](images/2d/stalled_speed_without_field_weakening.png)
![Stall torque with field weakening](images/2d/stalled_speed_with_field_weakening.png)

---

## Milestone 2E: Virtual Racecar Load
* **Goal:** Couple the PMSM shaft to a scaled F1 longitudinal chassis (`J_eq = 4.0e-3 kg·m²`), ICE power, friction brakes, and aero drag.
* **Setup:** Added `racecar ext & ICE power` driving `Ideal Torque Source` with a `Unit Delay (T_s_ctrl)` loop break, and switched to `Fixed-step` `ode14x` (`Accelerator` mode).
* **Result:** An `8 s` full-throttle 2026 launch (`P_ICE26 = 8.0 W`) accelerated smoothly and leveled off at **`~105 rad/s`** with zero solver warnings.

$$\frac{P_{\text{ICE26}}}{\omega_{\text{mech}}} = k_{\text{aero}}\omega_{\text{mech}}^2 \implies \frac{8.0}{\omega_{\text{mech}}} = 6.9\times 10^{-6}\omega_{\text{mech}}^2 \implies \omega_{\text{mech}} \approx \mathbf{105\text{ rad/s}}$$

![Full setup with ICE and external torque](images/2e/setup_with_ice_and_ext_torque.png)
![ICE and external torque subsystem](images/2e/ice_ext_torque_subsystem.png)

---

## Milestone 2F: SVPWM Modulation Upgrade
* **Goal:** Recover the `15.47%` DC-bus voltage headroom lost under SPWM and match SimpleFOC's `SpaceVectorPWM`.
* **Setup:** Inserted `SVPWM_ZeroSeq` ($v_0 = -0.5(\max(v_{abc}) + \min(v_{abc}))$) and raised $d/q$ PI saturation from $\pm 6.0\text{ V}$ to **$\pm V_{\max} = \pm 6.93\text{ V}$**.
* **Result:** Over a `5 s` ramp, normalized modulation climbed cleanly to **`±1.0`** at $t \approx 4.30\text{ s}$ with balanced double-hump SVPWM saddle waveforms.

$$v_0 = -\frac{\max(v_a, v_b, v_c) + \min(v_a, v_b, v_c)}{2}, \qquad v_{abc,\text{sv}} = v_{abc} + v_0$$

![5s SVPWM modulation envelope](images/2f/svpwm_modulation_envelope_5s.png)
![Zoomed SVPWM saddle waveform](images/2f/svpwm_saddle_waveform_zoomed.png)

---

## Milestone 2G: Hybrid Throttle Split and Analysis Scope
* **Goal:** Focus evaluation on the **electrical motor's torque & energy contribution** rather than trying to validate a full vehicle telemetry model from limited data.
* **Design Scope:**
  * **Throttle (`1–100%`):** Scales both electrical deployment (`0–100%`) and ICE torque (`0–100%`) identically.
  * **Role of Speed ($\omega$):** Kept internally for FOC transforms, power-to-torque caps ($T = P/\omega$), and inertia-driven regen braking—not used as a primary performance grading metric.
  * **Braking:** Accounts for mechanical brakes, aero drag, and MGU-K regen braking (engine braking omitted).

---

## Milestone 2H: FIT1035 Static Resistance Check
* **Goal:** Measure `FIT1035` parameters ($R_s, L_s, \psi_m, J_m, B_m$) before swapping `init_pmsm_param.m` off the 2804 placeholder values.
* **Setup:** Measured line-to-line winding resistance across phases A–B, A–C, and B–C using M–M jumper probes on the `DT-830D` (`200 Ω` scale).
* **Result:** Measured $R_{\text{leads}} = 0.9\ \Omega$ and $R_{\text{LL}} = 21.1\ \Omega$, giving **$R_s = \mathbf{10.1\ \Omega}$**. Dynamic parameters ($L_s, \psi_m, J_m, B_m$) will be profiled together on the `B-G431B-ESC1`.

| Parameter | Active 2804 Baseline (`init_pmsm_param.m`) | `FIT1035` Target | Verification Status |
| :--- | :---: | :---: | :--- |
| **Pole Pairs (`P`)** | `7` | `7` | Datasheet (`12N/14P`) |
| **Stator Resistance (`R_s`)** | `5.0 Ω` | **`10.1 Ω`** | **Measured** ($(21.1 - 0.9)/2\ \Omega$) |
| **Inductance (`L_d = L_q`)** | `1.5 mH` | `5.3 mH` | Datasheet (pending bench check) |
| **Flux Linkage (`psi_m`)** | `0.006 Wb` | `0.00716 Wb` | From `110 KV` spec (pending back-EMF test) |
| **Inertia (`J_m`) / Damping (`B_m`)** | `1.0e-5` / `1.0e-4` | *Pending* | To measure via step & coast-down |

![Lead resistance measurement](images/2g/lead_resistance_0.9ohm.jpeg)
![Motor line-to-line resistance](images/2g/motor_winding_resistance_21.1ohm.jpeg)
