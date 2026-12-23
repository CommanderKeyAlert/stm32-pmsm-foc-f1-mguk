%% 3-Phase PMSM FOC Inverter - Parameter Initialization Script

clear; clc;

%% 1. Inverter & Timing Parameters
V_dc     = 12.0;          % DC bus supply voltage [V]
f_pwm    = 20e3;          % PWM switching frequency [Hz] (20 kHz)
T_pwm    = 1 / f_pwm;     % PWM period [s] (50 us)
T_s_ctrl = T_pwm;         % Control loop sample time [s] (runs once per PWM cycle)
T_s_sim  = 1e-6;          % Plant simulation time step [s] (1 us for clean switching)

%% 2. 2804 Gimbal Motor (Surface-Mount PMSM) Parameters
% Typical starting values for a 12V 2804 hollow-shaft gimbal motor.
% Update Rs and Ls once you profile your physical motor!
P        = 7;             % Number of pole pairs (14 magnets = 7 pole pairs)
R_s      = 5.0;           % Stator phase resistance [Ohms]
L_d      = 1.5e-3;        % d-axis stator inductance [H] (1.5 mH)
L_q      = 1.5e-3;        % q-axis stator inductance [H] (surface-mount: Ld = Lq)
psi_m    = 0.006;         % Permanent magnet flux linkage [Wb]
J_m      = 1.0e-5;        % Rotor moment of inertia [kgm^2]
B_m      = 1.0e-4;        % Viscous damping / friction [Nm*s/rad]

%% 3. Safety & Operating Limits
I_max     = 1.2;              % Maximum allowed phase current magnitude [A]
I_bus_max = 1.2;              % Max DC bus draw [A] (20% margin below 1.5 A adapter)
P_bus_max = V_dc * I_bus_max; % Max DC bus input power [W] (14.4 W)
V_max     = V_dc / sqrt(3);   % Max linear phase voltage with SVPWM [V] (~6.93 V)

%% 4. Inner Current-Loop (Id / Iq) PI Controller Tuning
% Pole-zero cancellation method:
%   Kp = L * w_bw
%   Ki = R * w_bw
f_bw_i   = 200;                 % Target current-loop bandwidth [Hz]
w_bw_i   = 2 * pi * f_bw_i;     % Bandwidth in rad/s (~1256.6 rad/s)

Kp_d     = L_d * w_bw_i;        % d-axis Proportional gain
Ki_d     = R_s * w_bw_i;        % d-axis Integral gain

Kp_q     = L_q * w_bw_i;        % q-axis Proportional gain
Ki_q     = R_s * w_bw_i;        % q-axis Integral gain

%% 5. F1 2026 vs. 2027 MGU-K Supervisory Parameters (1:50,000 Scaled)
Reg_Year      = 2026;           % Active regulation ruleset (2026 or 2027)
F1_scale      = 50e3;           % Power & energy scale factor (1:50,000)

% 2026:
P_deploy26    = 7.0;            % Peak deployment cap (350 kW) [W]
P_overtake26  = 7.0;            % Overtake mode deployment cap (350 kW) [W]
P_harvest26   = 7.0;            % Peak harvesting cap (350 kW) [W]
E_win26       = 80.0;           % Usable battery window (4.0 MJ) [J]
E_lap_regen26 = 160.0;          % Max energy harvested per lap (8.0 MJ) [J]

% 2027:
P_deploy27    = 6.0;            % Standard deployment cap (300 kW) [W]
P_overtake27  = 7.0;            % Overtake mode deployment cap (350 kW) [W]
P_harvest27   = 7.5;            % Peak harvesting cap (375 kW) [W]
E_win27       = 90.0;           % Usable battery window (4.5 MJ) [J]
E_lap_regen27 = inf;            % Will decide when testing full lap [J]

% Supervisory Limits & Bench Safety:
SoC_init      = 0.50;           % Initial virtual battery SoC [0..1]
w_min         = 5.0;            % Speed floor for divide-by-zero guard [rad/s]
dIq_max_wet   = 2.0;            % Wet-mode Iq_ref slew rate limit [A/s]
V_bus_clamp   = 13.2;           % One-way wall-adapter regen clamp threshold [V]

%% 6. F1 Vehicle & ICE Longitudinal Plant (1:50,000 Scaled)
P_ICE26       = 8.0;            % 2026 ICE power share (400 kW) [W]
P_ICE27       = 8.4;            % 2027 ICE power share (420 kW) [W]
T_ICE_max     = 0.20;           % Low-speed ICE launch torque cap [N*m]
J_eq          = 4.0e-3;         % Scaled vehicle / flywheel inertia on shaft [kg*m^2]
k_aero        = 6.9e-6;         % Aero drag coeff (T_aero = k_aero * w^2) [N*m/(rad/s)^2]
T_brake_max   = 0.30;           % Peak mechanical friction brake torque [N*m]
w_superclip   = 95.0;           % Speed threshold for 2026 straight-line superclipping [rad/s]

%% 7. Print Summary to Command Window
fprintf('=== PMSM FOC Workspace Initialized ===\n');
fprintf('DC Bus Voltage   : %.1f V (SVPWM V_max = %.2f V)\n', V_dc, V_max);
fprintf('Switching Freq   : %.1f kHz (T_pwm = %.1f us)\n', f_pwm/1e3, T_pwm*1e6);
fprintf('Motor Specs      : P = %d, Rs = %.2f Ohms, Ls = %.2f mH\n', P, R_s, L_q*1e3);
fprintf('Current Loop PI  : f_bw = %d Hz -> Kp = %.4f, Ki = %.2f\n', f_bw_i, Kp_q, Ki_q);
fprintf('F1 MGU-K Mode    : Reg_Year = %d (1:%d scale, SoC_init = %.0f%%)\n', ...
        Reg_Year, F1_scale, SoC_init*100);
fprintf('F1 Chassis/ICE   : P_ICE26 = %.1f W, P_ICE27 = %.1f W, J_eq = %.1e kg*m^2\n', ...
        P_ICE26, P_ICE27, J_eq);
fprintf('======================================\n');
