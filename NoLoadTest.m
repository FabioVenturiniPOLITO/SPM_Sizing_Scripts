% =========================================================================
% This script performs the no-load test of an SPM machine starting from a
% predefined FEMM model. The script extracts the air gap flux density and
% Back-EMF waveforms.
%
% Author:       Fabio Venturini
% Date:         27/11/2026
% =========================================================================

close all
clear
clc

%% Main directories definition
templateFile = fullfile(cd, 'FEMM_models', 'SPM_InnerRotor.fem');
femmFile     = fullfile(cd, 'FEMM_models', 'SPM_NoLoadTest.fem');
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
SampPoints = 1000;                                                         % Number of sampling points
SampStep   = 360 /p / SampPoints;                                          % Sampling steps 
B_g        = zeros(1,SampPoints);                                          % Air gap flux density (1000 sampling points) 
theta      = 0 : dtheta : 360/p;                                           % Rotor mechanical positions
theta_e    = theta * p;                                                    % Rotor electrical positions 
f_a        = zeros(1,numel(theta));                                        % Flux A vector preallocation
f_b        = zeros(1,numel(theta));                                        % Flux B vector preallocation
f_c        = zeros(1,numel(theta));                                        % Flux C vector preallocation
k          = 1;

%% Air gap flux density computation

openfemm(0);
opendocument(femmFile);

% Setting currents in the FEMM model
mi_setcurrent('A', 0);
mi_setcurrent('B', 0);
mi_setcurrent('C', 0);

mi_analyze(1);                                                             % Run simulation (Rotor in the initial position)
mi_loadsolution;

% Sampling air gap flux density for different angles 
for theta_sample = 0:SampStep:360/p-1
    B_tmp  = mo_getgapb('AirGap',theta_sample);
    B_g(k) = B_tmp(1);                                                     % Air gap flux density for the k-th angle              (T)
    k = k + 1;
end
mo_close();                                                                % Close post-processing instance

% Air gap flux denisty harmonic spectrum 
               
B_tmp  = 2*fft(B_g(1:end-1))/numel(B_g(1:end-1));
h      = (1:10);
B_gh   = abs(B_tmp(2:11));                                                 % Air gap flux density harmonic components             (T)
B_1g   = B_gh(1);                                                          % Air gap flux density fundamental component amplitude (T)

%% Back-EMF computation
k      = 1;
for theta_m = 0 : dtheta :theta(end)                                       % The simulation covers one electrical period

    mi_analyze(1);                                                         % Run the simulation
    mi_loadsolution;                                                       % Load simulation results

    % Exctract flux linkages
    A = mo_getcircuitproperties('A');
    B = mo_getcircuitproperties('B');
    C = mo_getcircuitproperties('C');

    f_a(k) = t*A(3);                                                       % Phase A flux linkage
    f_b(k) = t*B(3);                                                       % Phase B flux linkage
    f_c(k) = t*C(3);                                                       % Phase C flux linkage
    k      = k + 1;
    mo_close()                                                             % Close post-processing instance
    
    % Rotating the selected groups by dtheta
    mi_selectgroup(grRotor);
    mi_selectgroup(grRotorAir);
    mi_moverotate(0,0,dtheta);                                             
end

% Back-EMF calculation
dt     = (dtheta*pi/180) / (pi*nnom/30);                                   % Time step 
E_a0   = diff(f_a) / dt;                                                   % Phase A flux back-EMF
E_b0   = diff(f_b) / dt;                                                   % Phase B flux back-EMF
E_c0   = diff(f_c) / dt;                                                   % Phase C flux back-EMF

%% Computation of the offset angle for the allignement with the d-axis             
fa_h       = abs(2*fft(f_a(1:end-1))/numel(f_a(1:end-1)));
fa1_h      = fa_h(2);                                                         
fa_ph      = angle(2*fft(f_a(1:end-1))/numel(f_a(1:end-1)));               % Harmonic spectrum of the phase A flux linkage 
fa1_ph     = fa_ph(2);
offset     = fa1_ph *180/pi;

%% Computation of the dq-axis flux (check for the allignement) 
Tcontrol   = [2/3 -1/3 -1/3; 0 sqrt(3)/3 -sqrt(3)/3];                      % Three-phase to Bi-phase transformation matrix
Rot        = @(theta_e) [cosd(theta_e + offset) sind(theta_e + offset);... % Rotation transformation matrix ( Clockwise direction) 
                         -sind(theta_e + offset) cosd(theta_e + offset)]; 

% dq-axis flux linkage calculation
f_abc      = [f_a' f_b' f_c'];
k          = 1;

for theta_m = 0 : dtheta : 360/p
    fab      = Tcontrol * f_abc(k,:)';                                     % Flux linkages in the alphabeta-axis
    fdq(k,:) = Rot(theta_e(k)) * fab;                                      % Flux linkages in the dq-axis
    k        = k +1;
end
%% Plots
% Air gap flux density
theta_e_Bg = linspace(0, 360/p, length(B_g)-1);
figure;
plot(theta_e_Bg, B_g(1:end-1), 'LineWidth', 1.2);
grid on;
xlabel('Electrical position, (deg)');
ylabel('Flux density, (T)');
title('Air gap flux density');

% Air gap flux density harmonic spectrum
figure;
stem(h,B_gh,'filled');
grid on;
xlabel('Harmonic order');
ylabel('Amplitude, (T)');
title('Air-gap flux density harmonic spectrum');
xticks(h);

% Back-EMF
theta_e_E = linspace(0, 360/p, numel(E_a0));
figure;
plot(theta_e_E,E_a0,theta_e_E,E_b0,theta_e_E,E_c0);
grid on;
xlabel('Electrical position, (deg)');
ylabel('Voltage, (V)');
title('Back-EMF');
legend('Phase A','PhaseB','PhaseC','Location','best');

% Flux linkages
theta_e_F = linspace(0, 360/p, numel(f_a));
figure;
plot(theta_e_F,f_a,theta_e_F,f_b,theta_e_F,f_c);
grid on;
xlabel('Electrical position, (deg)');
ylabel('Flux linkage, (Wb)');
title('No-Load flux linkages');
legend('Phase A','PhaseB','PhaseC','Location','best');

% dq-axis flux linkages 
figure;
plot(theta_e,fdq(:,1)',theta_e,fdq(:,2)');
grid on;
xlabel('Electrical position, (deg)');
ylabel('Flux linkage, (Wb)');
title('dq-axis flux linkages');
legend('d-axis flux','q-axis flux','Location','best');

%% Saving 
save(fullfile(cd,'FEMM_models','SPM_NoLoadTest'));