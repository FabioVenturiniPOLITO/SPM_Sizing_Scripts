% =========================================================================
% Surface Permanent Magnet (SPM) Syncrounous Machine Sizing Input
% -------------------------------------------------------------------------
% This script defines all the input parameters for the sizing of an SPM
% machine
%
% Author:       Fabio Venturini      
% Date:         03/11/2026
% =========================================================================

close all
clear
clc

%% Specifications: Motor rated parameters
Tnom        = 120;            % Rated torque                   (Nm)
AJ_max      = 3960;              % Max allowable thermal loading   (A/cm*A/mm²)
J           = 9.12*1e6;          % Current density                 (A/m^2)
%% Geometry: Mechanical dimensions
Qs          = 18;             % Number of stator slots          (-)
p           = 6;              % Number of pole pairs            (-) 
hg          = 2*1e-3;       % Air gap thickness               (m)
hes         = 1.5*1e-3;       % Slot edge height                (m)
hls         = 1*1e-3;         % Slot link height                (m)
so          = 1.5*1e-3;         % Slot opening width              (m)
lambda      = 1.3178;            % Aspect ratio (Lc/Dg)            (-)
slot_type   = 'Trap';         % Slot type: Trapezoidal - 'Trap'
                              %            Rectangular - 'Rect'

%% Magnetic design constraints: Stator and rotor limits
Bys_max     = 1.715;            % Max stator yoke flux density    (T)
Byr_max     = 1.62;            % Max rotor yoke flux density     (T)
Bts_max     = 1.5;            % Max stator tooth flux density   (T)

%% Permanent magnet (PM) properties
Br          = 1.075;           % PM remanent flux density        (T)
hpm         = 7*1e-3;         % PM height                       (m)
alpha_pm    = 0.8333;           % PM polar pitch                  (p.u.)
mur         = 1.063;           % PM relative permeability        (p.u.)

%% Coefficients: Material utilization factors
kfill         = 0.5;          % Slot fill factor                (--)
kst         = 0.94;           % Lamination stacking factor      (--)

%% Winding configuration  
wdg.type    = "Conc";         % Winding type: "Dist" or "Conc"  (--)
wdg.Layers  = "DL";           % Winding layers: "SL" or "DL"    (--)
wdg.npitch  = 0;              % Reduced pitch as number of slot ( Only for Distributed windings ) 
%% Other parameters  
Dmin        = 50*1e-3;        % Rotor minimum inner diameter    (m)
mu0         = 4*pi*1e-7;      % Permeability of free space      (H/m)