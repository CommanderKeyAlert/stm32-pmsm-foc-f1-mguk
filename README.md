# F1 2026 vs. 2027 Electrical Power Unit (STM32 + PMSM FOC)

A 1:50,000 scaled simulation and hardware testbed comparing **2026 vs. 2027 Formula 1 MGU-K electrical power unit regulations** using closed-loop **Field-Oriented Control (FOC)** on a 3-phase Permanent Magnet Synchronous Motor (PMSM) in MATLAB/Simulink and on an **STM32G431 (`B-G431B-ESC1`)** inverter.

---

## Repository Layout & Quick Start

| Path | Purpose |
| :--- | :--- |
| [`simulation/init_pmsm_param.m`](simulation/init_pmsm_param.m) | Workspace parameters (motor, FOC gains, F1 `2026`/`2027` caps) |
| [`simulation/pmsm_foc_model.slx`](simulation/pmsm_foc_model.slx) | Closed-loop FOC + SVPWM + virtual racecar plant |
| [`firmware/`](firmware/) | Target STM32 / SimpleFOC C++ firmware *(upcoming)* |
| [`docs/simulation_log.md`](docs/simulation_log.md) | Milestone `1–2H` results, equations & scope plots |
| [`docs/debugging_log.md`](docs/debugging_log.md) | Simulink & Simscape troubleshooting log (`#1–#6`) |
| [`docs/images/`](docs/images/) | Captured Simulink scopes & bench measurements |

**To run the Simulink model:**
1. Run `simulation/init_pmsm_param.m` in MATLAB to load motor, PI, and F1 parameters.
2. Open and run `simulation/pmsm_foc_model.slx` (`Fixed-step`, `ode14x`, `T_s_ctrl = 50 us`).

---

## Project Roadmap & Progress

| Phase / Milestone | Focus | Key Result / Target | Status | Log |
| :--- | :--- | :--- | :---: | :--- |
| **Milestone 1** | Open-loop 3-phase PMSM | Synchronous lock at `8.98 rad/s`, `0.35 A` balanced currents | ✅ | [Details](docs/simulation_log.md#milestone-1-open-loop-3-phase-pmsm-plant) |
| **Milestone 2A–2B** | Clarke/Park & closed-loop $I_d/I_q$ PI | `~2 ms` $I_q$ rise; `120 rad/s` no-load back-EMF ceiling | ✅ | [Details](docs/simulation_log.md#milestone-2b-closed-loop-id-and-iq-current-step-response) |
| **Milestone 2C–2D** | Field weakening & stall torque | `128.8 rad/s` FW speed; `0.0756 N·m` peak stall torque | ✅ | [Details](docs/simulation_log.md#milestone-2c-field-weakening) |
| **Milestone 2E–2F** | Virtual racecar load + SVPWM | `105 rad/s` ICE cruise (`ode14x`); `±6.93 V` SVPWM (`±1.0` mod) | ✅ | [Details](docs/simulation_log.md#milestone-2e-virtual-racecar-load) |
| **Milestone 2G** | Hybrid throttle & scope | `1–100%` throttle scales ICE + MGU-K; motor-focused analysis | ✅ | [Details](docs/simulation_log.md#milestone-2g-hybrid-throttle-split-and-analysis-scope) |
| **Milestone 2H** | `FIT1035` motor profiling | $R_s = 10.1\ \Omega$ measured; $L_s, \psi_m, J_m, B_m$ pending | 🔄 | [Details](docs/simulation_log.md#milestone-2h-fit1035-static-resistance-check) |
| **Phase 1 (Next)** | Velocity loop baseline | Outer $\omega_{\text{ref}} \rightarrow I_{q,\text{ref}}$ PI on 2804 baseline | ⏳ | — |
| **Phase 2** | Hardware bring-up (`B-G431B-ESC1`) | `AS5600` (`3.3 V` on `J4`), DC harness, SimpleFOC Sim-to-Real | ⏳ | — |
| **Phase 3** | Full `F1_Supervisor` (`2026` vs `2027`) | Virtual `SoC`, superclipping, $V_{\text{bus}} > 13.2\text{ V}$ regen clamp | ⏳ | — |

---

## F1 2026 vs. 2027 Supervisory Comparison (1:50,000 Scaled)

A selectable **2026 vs. 2027 supervisory layer** sits above the inner $I_d/I_q$ current loops (first in Simulink, then ported to the STM32 with $V_{\text{bus}} > 13.2\text{ V}$ regen clamping):

| Regulation Parameter | 2026 Full-Scale | 2026 Bench (`1:50k`) | 2027 Full-Scale | 2027 Bench (`1:50k`) |
| :--- | :---: | :---: | :---: | :---: |
| **Standard Deployment** | `350 kW` | `7.0 W` | `300 kW` | `6.0 W` |
| **Overtake Deployment** | `350 kW` | `7.0 W` | `350 kW` | `7.0 W` |
| **Peak Harvesting** | `350 kW` | `7.0 W` | `375 kW` | `7.5 W` |
| **ICE Power Share** | `400 kW` | `8.0 W` | `420 kW` | `8.4 W` |
| **Usable Battery Window** | `4.0 MJ` | `80 J` | `4.5 MJ` | `90 J` |
| **Per-Lap Recharge Cap** | `8.0 MJ` | `160 J` | Unreleased | `inf` (swept) |

**Metrics Compared on Identical Scaled Lap Inputs:**
* **Electrical Output:** Motor torque contribution ($T_e = K_t I_q$), Wh deployed ($+I_q$) vs. harvested ($-I_q$).
* **Superclipping & Efficiency:** Time spent clipping at `100%` throttle above `95 rad/s`, virtual $\text{SoC}(t)$, $I^2 R_s$ copper losses, and $V_{\text{bus}}$ clamp triggers.

---

## Hardware & Software Stack

### Hardware
| Component | Specification |
| :--- | :--- |
| **Inverter & MCU** | STMicroelectronics `B-G431B-ESC1` (STM32G431) |
| **3-Phase PMSM** | DFRobot `FIT1035` (2208 gimbal motor, `12 V`, 7 pole pairs) |
| **Position Sensor** | Built-in `AS5600` magnetic encoder (`3.3 V` I²C via `J4`) |
| **DC Bus Power** | `12 V` DC adapter (`1.5 A` Airtel on-hand / `2 A` `7SEVEN`) + screw-terminal jack |
| **Bench & Test Tools** | `SP` `0.75 mm²` copper wire, Micro-USB cable, `60 W` soldering iron, `DT-830D` DMM |

### Software
| Role | Tool | Status |
| :--- | :--- | :---: |
| **Plant & FOC Simulation** | MATLAB / Simulink, Simscape Electrical, Motor Control Blockset | Active |
| **Embedded Firmware** | VS Code, PlatformIO, SimpleFOC (C++), Teleplot | Upcoming |
| **Version Control** | Git / GitHub Desktop | Active |

---

## Documentation
* **[Simulation & Bench Profiling Log](docs/simulation_log.md)** — Milestones `1` through `2H` with equations and scope captures.
* **[Engineering Challenges & Debugging Log](docs/debugging_log.md)** — Root causes and fixes for Simscape, frame-sign, and algebraic-loop issues.
