% =========================================================================
% Surface Mounted Permanent Magnet (SMPM) Syncrounous Machine Sizing Script
% -------------------------------------------------------------------------
% Author:       Fabio Venturini               
% Date:         25/11/2026
%
% References:
% MSc course "Design and modelling of electrical machines", Electrical
% Engineering, Politecnico di Torino
%
% S. Vaschetto, A. Tenconi and G. Bramerdorfer, "Sizing procedure of 
% surface mounted PM machines for fast analytical evaluations,"2017 IEEE 
% International Electric Machines and Drives Conference (IEMDC), Miami, FL,
% USA, 2017, pp. 1-8, doi: 10.1109/IEMDC.2017.8002223.
%
% File description: % This script defines all the input parameters for the
% sizing of an outer rotor SMPM machine
% =========================================================================

close all
clear
clc

%% Specifications: Motor rated parameters
Tnom        = 40;              % Rated torque                    (Nm)
AJ_max      = 558;             % Max allowable thermal loading   (A/cm*A/mm²)
J           = 4*1e6;           % Current density                 (A/m^2)
%% Geometry: Mechanical dimensions
Qs          = 24;              % Number of stator slots          (-)
p           = 14;              % Number of pole pairs            (-) 
hg          = 2*1e-3;          % Air gap thickness               (m)
hes         = 3*1e-3;          % Slot edge height                (m)
hls         = 3*1e-3;          % Slot link height                (m)
so          = 4*1e-3;          % Slot opening width              (m)
lambda      = 0.1642;          % Aspect ratio (Lc/Dg)            (-)
Dmin        = 178*1e-3;        % Rotor minimum inner diameter    (m)
slot_type   = 'Rect';          % Slot type: Trapezoidal - 'Trap'
                               %            Rectangular - 'Rect'

%% Magnetic design constraints: Stator and rotor lamination exploitation indexes
Bys_max     = 0.67;            % Max stator yoke flux density    (T)
Byr_max     = 0.94;            % Max rotor yoke flux density     (T)
Bts_max     = 1.16;            % Max stator tooth flux density   (T)

%% Permanent magnet (PM) properties
Br          = 0.9;             % PM remanent flux density        (T)
hpm         = 6*1e-3;          % PM height                       (m)
alpha_pm    = 0.8889;          % PM polar pitch                  (p.u.)
mur         = 1.02;            % PM relative permeability        (p.u.)

%% Lamination stacking factor and slot fill factor
kfill       = 0.8;           % Slot fill factor                (--)
kst         = 0.93;            % Lamination stacking factor      (--)

%% Winding configuration  
wdg.type    = "Conc";          % Winding type: "Dist" or "Conc"  (--)
wdg.Layers  = "SL";            % Winding layers: "SL" for Single Layer or "DL" for Double Layer   (--)
wdg.npitch  = 0;               % Reduced pitch as number of slot (Only for Distributed windings) 
%% Constants 
mu0         = 4*pi*1e-7;       % Permeability of free space      (H/m)