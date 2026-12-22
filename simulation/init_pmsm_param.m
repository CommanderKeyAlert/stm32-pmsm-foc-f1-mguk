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

%% 5. Print Summary to Command Window
fprintf('=== PMSM FOC Workspace Initialized ===\n');
fprintf('DC Bus Voltage   : %.1f V (SVPWM V_max = %.2f V)\n', V_dc, V_max);
fprintf('Switching Freq   : %.1f kHz (T_pwm = %.1f us)\n', f_pwm/1e3, T_pwm*1e6);
fprintf('Motor Specs      : P = %d, Rs = %.2f Ohms, Ls = %.2f mH\n', P, R_s, L_q*1e3);
fprintf('Current Loop PI  : f_bw = %d Hz -> Kp = %.4f, Ki = %.2f\n', f_bw_i, Kp_q, Ki_q);
fprintf('======================================\n');
