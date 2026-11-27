% =========================================================================
% This script performs the Current to Flux test of an SPM machine starting 
% from a predefined FEMM model. In the post processing section, the script
% computes the MTPA and MTPV trajectories
% Author:       Fabio Venturini
% Date:         27/11/2026
% =========================================================================

close all
clear
clc

%% Main directories definition
addpath(cd, 'FEMM_models');
NoLoad       = load("FEMM_models\SPM_NoLoadTest.mat");
templateFile = fullfile(cd, 'FEMM_models', 'SPM_InnerRotor.fem');
femmFile     = fullfile(cd, 'FEMM_models', 'SPM_Curr2FluxTest.fem');
copyfile(templateFile, femmFile);

%% Main configurations
t            = 6;                                                          % Machine periodicity
dtheta       = 2;                                                          % Simulation step
nnom         = 2000;                                                       % Nominal speed (rpm)
Imax         = 400;                                                        % Max Current   (Apk)
p            = 6;                                                          % Number of pole pairs 

% FEMM groups definition
grStator     = 1;                                                          % Stator group
grRotor      = 2;                                                          % Rotor group (no rotor air)
grRotorAir   = 3;                                                          % Rotor air group

% Variables initialization 
theta        = 0 : dtheta : 360/p/6;                                       % Rotor mechanical positions 
theta_e      = theta * p;                                                  % Rotor electrical positions 
offset       = NoLoad.offset;                                              % Offset electrical angle between rotor d-axis and stator phase A axis

% Create current mask 
Nidiq        = 2; 
Id_v         = linspace(-Imax, 0, Nidiq);                                  % d-axis current vector 
Iq_v         = linspace(0, Imax, Nidiq);                                   % q-axis current vector 
[Id_m, Iq_m] = meshgrid(Id_v, Iq_v);                                       % dq-axis current matrix 
mask         = (Id_m.^2 + Iq_m.^2) <= Imax^2;                              % Current feasibility mask

% For the non-feasible current combination, the corresponding value is set
% to NaN 
Id_m(~mask)  = NaN;
Iq_m(~mask)  = NaN;

% Storage variables 
Nth          = numel(theta);                                               % Number of angular positions
Ncurr        = numel(Id_m);                                                % NUmber of current combinations
fd_l         = zeros(Nth, Ncurr);                                          % d-axis flux vector preallocation
fq_l         = zeros(Nth, Ncurr);                                          % q-axis flux vector preallocation
te_l         = zeros(Nth, Ncurr);                                          % Torque vector preallocation 
id_l         = zeros(Nth, Ncurr);                                          % d-axis current vector preallocation
iq_l         = zeros(Nth, Ncurr);                                          % q-axis current vector preallocation

%% Transformation matrix definitions
Tcontrol   = [2/3 -1/3 -1/3; 0 sqrt(3)/3 -sqrt(3)/3];                      % Three-phase to Bi-phase transformation matrix
Rot        = @(theta_e) [cosd(theta_e+offset) -sind(theta_e+offset);       ...% Rotation transformation matrix ( Clockwise direction) 
                         sind(theta_e+offset) cosd(theta_e+offset)];  

%% Load test
openfemm(0);
opendocument(femmFile);

for k = 1 : Ncurr

    Idq        = [Id_m(k); Iq_m(k)];
    
    for j = 1 : Nth

        % Three-phase currents definition for the current angular position
        Iab        = Rot(theta_e(j)) * Idq;
        IABC       = pinv(Tcontrol) * Iab;
        IA         = IABC(1);
        IB         = IABC(2);
        IC         = IABC(3);

        % Setting currents in the FEMM model
        mi_setcurrent('A', IA);
        mi_setcurrent('B', IB);
        mi_setcurrent('C', IC);

        mi_analyze(1);                                                     % Run the simulation
        mi_loadsolution;                                                   % Open post-processing instance

        mo_groupselectblock(grRotor);                                      % Selecting the rotor group components
        te_l(j, k)  = mo_blockintegral(22) * t;                            % Torque computation for the rotor group

        % Exctract flux linkages
        A = mo_getcircuitproperties('A');
        B = mo_getcircuitproperties('B');
        C = mo_getcircuitproperties('C');
        
        fa = t*A(3);                                                       % Phase A flux linkage
        fb = t*B(3);                                                       % Phase B flux linkage
        fc = t*C(3);                                                       % Phase C flux linkage
        f_abc = [fa' fb' fc'];
        fab   = Tcontrol * f_abc';                                         % Flux linkages in the alphabeta-axis
        fdq   = Rot(theta_e(j)) * fab;                                     % Flux linkages in the dq-axis
        fd_l(j, k) = fdq(1);
        fq_l(j, k) = fdq(2);

        mo_close();                                                        % Close post-processing instance

        % Rotating the selected groups by dtheta
        mi_selectgroup(grRotor);
        mi_selectgroup(grRotorAir);
        mi_moverotate(0,0,dtheta);
    end
    
    % Re-positioning the rotor to the initial position
    mi_selectgroup(grRotor);
    mi_selectgroup(grRotorAir);
    mi_moverotate(0,0,-numel(theta)*dtheta);
end

%% Post-processing

% Reshaping the variables 
Fd          = reshape(mean(fd_l, 1), size(Id_m));
Fq          = reshape(mean(fq_l, 1), size(Id_m));
Te          = reshape(mean(te_l, 1), size(Id_m));

% Fine interpolation grid
Nfine       = 300;
Id_v_fine   = linspace(min(Id_v), max(Id_v), Nfine);
Iq_v_fine   = linspace(min(Iq_v), max(Iq_v), Nfine);
[Id_m_fine, Iq_m_fine] = meshgrid(Id_v_fine, Iq_v_fine);

% Validity mask
valid       = mask & isfinite(Fd) & isfinite(Fq) & isfinite(Te);
fd_interp   = scatteredInterpolant(Id_m(valid), Iq_m(valid), Fd(valid), 'linear', 'none');
fq_interp   = scatteredInterpolant(Id_m(valid), Iq_m(valid), Fq(valid), 'linear', 'none');
te_interp   = scatteredInterpolant(Id_m(valid), Iq_m(valid), Te(valid), 'linear', 'none');

% Variables interpolation along the fine matrix of working points 
Fd_map      = fd_interp(Id_m_fine,Iq_m_fine);
Fq_map      = fq_interp(Id_m_fine,Iq_m_fine);
Te_map      = te_interp(Id_m_fine,Iq_m_fine);

%% Torque and Power vs Speed computation

% Extraction of the MTPA (Maximum Torque per Ampere) working point
[Te_mtpa, idx_mtpa] = max(Te_map(:));
Id_mtpa             = Id_m_fine(idx_mtpa);
Iq_mtpa             = Iq_m_fine(idx_mtpa);
Fd_mtpa             = Fd_map(idx_mtpa);
Fq_mtpa             = Fq_map(idx_mtpa);

n                   = 0;                                                   % Initial speed                     (rpm)
n_max               = 10000;                                               % Max speed                         (rpm)
n_step              = 10;                                                  % Speed increase for each iteration (rpm) 
Rs                  = 10*1e-3;                                             % Phase resistance                  (mOhm)
V_max               = 400;                                                 % DC- link voltage                  (Vdc)
T_threshold         = 0.1;                                                 % Minimum allowable torque          (Nm)

% Prealloacation of the variables 
speed_vec           = [];
torque_vec          = [];
power_vec           = [];
Id_vec              = [];
Iq_vec              = [];

% MTPV evaluation 
while n <= n_max     

    w       = 2*pi*n/60 * p;                                               % Angular electrical speed of the machine (rad)
    Vd      = Rs*Id_mtpa - w*Fq_mtpa;                                      % d-axis voltage for the current speed    (V)
    Vq      = Rs*Iq_mtpa + w*Fd_mtpa;                                      % q-axis voltage for the current speed    (V)
    V_ll    = sqrt(3) * sqrt(Vd^2 + Vq^2);                                 % Line to line voltage                    (V)
    
    % If, for the current angular speed w, V_ll is still below the limit,
    % the working point is on the MTPA
    if V_ll <= V_max

        idx = idx_mtpa;
        Te0 = Te_mtpa;
    else
    % Otherwise we look for the MTPV (Maximum Torque per Voltage) point
        Vd_map     = Rs*Id_m_fine - w*Fq_map;
        Vq_map     = Rs*Iq_m_fine + w*Fd_map;
        V_ll_map   = sqrt(3) .* sqrt(Vd_map.^2 + Vq_map.^2);
        valid_mask = V_ll_map <= V_max;

        Te_valid = Te_map;
        Te_valid(~valid_mask) = -Inf;
        [Te0, idx] = max(Te_valid(:));

        if ~any(valid_mask(:))
            break;
        end
    end
    
    % If the computed torque is below the threshold we exit from the while
    % loop
    if Te0 < T_threshold
        break;
    end

    Id0               = Id_m_fine(idx);
    Iq0               = Iq_m_fine(idx);
    Fd0               = Fd_map(idx);
    Fq0               = Fq_map(idx);

    P                 = Te0 * (2*pi*n/60);                                 % Power computation at the current speed 

    speed_vec(end+1)  = n;
    torque_vec(end+1) = Te0;
    power_vec(end+1)  = P;
    Id_vec(end+1)     = Id0;
    Iq_vec(end+1)     = Iq0;

    n = n + n_step;
end

%% MTPA computation

I_mtpa = linspace(0, Imax, 100);
gamma_mtpa = linspace(0, 90, 361);

Id_mtpa_vec = nan(size(I_mtpa));
Iq_mtpa_vec = nan(size(I_mtpa));

for k = 1:numel(I_mtpa)

    % Constant-current arc module
    Id_test = -I_mtpa(k).*sind(gamma_mtpa);
    Iq_test =  I_mtpa(k).*cosd(gamma_mtpa);

    % Torque along the current arc
    Te_test = te_interp(Id_test, Iq_test);

    [Te_best, idx_I] = max(Te_test, [], 'omitnan');

    if ~isfinite(Te_best)
        continue;
    end

    Id_mtpa_vec(k) = Id_test(idx_I);
    Iq_mtpa_vec(k) = Iq_test(idx_I);
end

speed_fine  = linspace(0, max(speed_vec), 2000);
torque_fine = interp1(speed_vec, torque_vec, speed_fine, 'spline');
power_fine  = interp1(speed_vec, power_vec, speed_fine, 'spline');
%% Plots

% Torque and power vs speed
figure;

yyaxis left;
plot(speed_fine, torque_fine, 'LineWidth', 1.2);
ylabel('Torque, (Nm)');

yyaxis right;
plot(speed_fine, power_fine/1e3, 'LineWidth', 1.2);
ylabel('Power, (kW)');

grid on;
xlabel('Speed, (rpm)');
title('Torque and power vs speed');
legend('Torque', 'Power', 'Location', 'best');

% Current trajectory, iso-torque lines and current limit
figure;
hold on;

% Iso-torque lines
[C, hT] = contour(Id_m_fine, Iq_m_fine, Te_map, 8, 'LineColor', [0.65 0.65 0.65], 'LineWidth', 0.8);
clabel(C, hT, 'FontSize', 8, 'Color', [0.35 0.35 0.35]);

% Current limit
theta_I = linspace(pi/2, pi, 300);
hI = plot(Imax*cos(theta_I), Imax*sin(theta_I), 'k--', 'LineWidth', 1.2);

% Current trajectory
hTraj = plot(Id_vec, Iq_vec, 'b-o', 'LineWidth', 1.5, 'MarkerSize', 3);

% MTPA trajectory
hMTPA = plot(Id_mtpa_vec, Iq_mtpa_vec, 'r-', 'LineWidth', 2.5);

grid on;
axis equal;
xlim([-Imax 0]);
ylim([0 Imax]);
xlabel('d-axis current, (A)');
ylabel('q-axis current, (A)');
title('Current trajectory');

legend([hMTPA, hTraj, hI, hT], ...
    {'MTPA', 'Current trajectory', 'Current limit', 'Iso-torque (Nm)'}, ...
    'Location', 'best');

hold off;