% =========================================================================
% This script performs the load test of an SPM machine starting from a
% predefined FEMM model. 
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
femmFile     = fullfile(cd, 'FEMM_models', 'SPM_LoadTest.fem');
copyfile(templateFile, femmFile);

%% Main configurations
t          = 6;                                                            % Machine periodicity
dtheta     = 2;                                                            % Simulation step
nnom       = 2000;                                                         % Nominal speed (rpm)
p          = 6;                                                            % Number of pole pairs

% FEMM groups definition
grStator   = 1;                                                            % Stator group
grRotor    = 2;                                                            % Rotor group (no rotor air)
grRotorAir = 3;                                                            % Rotor air group

% Variables initialization 
theta      = 0 : dtheta : 360/p/6;                                         % Rotor mechanical positions 
theta_e    = theta * p;                                                    % Rotor electrical positions 
offset     = NoLoad.offset;                                                % Offset electrical angle between rotor d-axis and stator phase A axis

Idq        = [0; 50];                                                      % dq-axis current vector (Apk)
IA         = zeros(numel(theta), 1);                                       % A-axis current preallocation
IB         = zeros(numel(theta), 1);                                       % B-axis current preallocation
IC         = zeros(numel(theta), 1);                                       % C-axis current preallocation
Te         = zeros(numel(theta), 1);                                       % Torque vector preallocation
k          = 1;

%% Transformation matrix definitions

Tcontrol   = [2/3 -1/3 -1/3; 0 sqrt(3)/3 -sqrt(3)/3];                      % Three-phase to Bi-phase transformation matrix
Rot        = @(theta_e) [cosd(theta_e+offset) -sind(theta_e+offset);...    % Rotation transformation matrix ( Clockwise direction) 
                         sind(theta_e+offset) cosd(theta_e+offset)];  

%% Load test
openfemm(0);
opendocument(femmFile);

for theta_m = 0 : dtheta :theta(end)                                       % The simulation covers 1/6 of electrical period
    
    % Three-phase currents definition for the current angular position
    Iab        = Rot(theta_e(k)) * Idq;
    IABC       = pinv(Tcontrol) * Iab;
    IA(k)      = IABC(1);
    IB(k)      = IABC(2);
    IC(k)      = IABC(3);

    % Setting currents in the FEMM model
    mi_setcurrent('A', IA(k));
    mi_setcurrent('B', IB(k));
    mi_setcurrent('C', IC(k));

    mi_analyze(1);                                                         % Run the simulation
    mi_loadsolution;                                                       % Open post-processing instance

    mo_groupselectblock(grRotor);                                          % Selecting the rotor group components
    Te(k)       = mo_blockintegral(22) * t;                                % Torque computation for the rotor group
    mo_close();                                                            % Close post-processing instance
    
    % Rotating the selected groups by dtheta
    mi_selectgroup(grRotor);
    mi_selectgroup(grRotorAir);
    mi_moverotate(0,0,dtheta);                                             

    k = k + 1;
end

%% Plots

% Torque
figure;
plot(theta, Te, 'LineWidth', 1.2);
grid on;
xlabel('Mechanical position, (deg)');
ylabel('Torque, (Nm)');
title('Electromagnetic torque');
ylim([0 ,max(Te)*1.3]);
% Phase currents 
figure;
plot(theta_e, IA, theta_e, IB, theta_e, IC);
grid on;
xlabel('Electrical position, (deg)');
ylabel('Current, (A)');
title('Load Phase Currents');
legend('Phase A','PhaseB','PhaseC','Location','best');