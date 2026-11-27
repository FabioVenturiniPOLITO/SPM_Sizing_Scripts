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
% File description: this file contains the main structure for the 
%                   Inner Rotor SPM sizing
% =========================================================================

addpath(cd, 'Fun')
%% Initial values                 
AJ         = 1e6;                                                          % Initial thermal loading                (A/cm*A/mm²)
kc         = 1;                                                            % Initial Carter factor                  (p.u.)
Dir        = Dmin;                                                         % Initial rotor inner diameter           (m)
Der        = Dir;                                                          % Initial rotor outer diameter           (m) 
Delta_D    = 1e-4;                                                         % Iterative diameter increase resolution (m) 
Byr        = inf;                                                          % Initial rotor yoke flux density        (T)

%% Initial computations
hg_eq      = hg * kc;                                                      % Initial airgap equivalent length       (m)
hpm_eq     = hpm / mur;                                                    % PM equivalent length                   (m)
B_g        = Br * hpm_eq / (hpm_eq + hg_eq);                               % Initial air gap flux density           (T)
B_1g       = (4/pi * B_g * sin(alpha_pm * pi/2));                          % Initial fundamental air gap flux       (T)

wdg        = Winding_factor(Qs ,p, wdg);                                   % Winding factor computation
kwdg       = wdg.kwdg;

counter    = 0;

%% Iterative sizing procedure
while AJ >= AJ_max    
    Byr    = inf;
    while Byr > Byr_max                                                    % If the rotor yoke flux density constraint is not met 
                                                                           % keep increasing the outer rotor diameter
        counter     = counter + 1;
        Der         = Der + Delta_D;                                       % Rotor outer diameter increment         (m)
        Dpm         = Der + 2 * hpm;                                       % PM outer diameter                      (m)
        Dis         = Dpm + 2 * hg;                                        % Stator inner diameter                  (m)
        Dg          = Dpm + hg;                                            % Air gap diameter                       (m)
        Lat         = lambda * Dg;                                         % Active length                          (m)
        tau_p       = pi * Dg / (p * 2);                                   % Polar pitch                            (m)
        tau_s       = pi * Dg / Qs;                                        % Slot pitch                             (m)
        wpm         = tau_p * alpha_pm;                                    % PM circumferential coverage            (m)
       
        hgap        = hg + hpm;
        zeta_a      = 0.5*so/ hgap;
        kc          = tau_s / (tau_s - hgap * 4*zeta_a^2/(5+2*zeta_a));    % Carter factor                          (-)
       
        hg_eq       = hg * kc;                                             % Air gap equivalent length              (m)
        B_g         = Br * hpm_eq / (hg_eq + hpm_eq * Dg/(Dpm-hpm));       % Air gap flux density                   (T)
        B_1g        = (4 * B_g * sin(alpha_pm * pi / 2)) / pi;             % Fundamental air gap flux density       (T)

        flux_pole   = B_g * wpm * Lat;                                     % Flux per pole - max value              (Wb)
        flux_pole_1 = 2/pi * B_1g * tau_p * Lat;                           % Fundamental flux per pole - max value  (Wb)

        Byr         = (flux_pole/2) / ((Der-Dir)/2 * Lat *kst);            % Calculated rotor yoke flux density     (T)     
        
    end
    
    hyr         = (flux_pole/2) / (Byr * Lat * kst);                       % Rotor yoke thicknees                   (m) 
    Dir         = Der - 2 * hyr;                                           % Rotor inner diameter                   (m) 
             
    A           = 2 * sqrt(2) * (Tnom) / (pi * B_1g * Dg^2 *Lat* kwdg);    % Linear current density                 (A/m)
    Acu         = (A * pi * Dg) / (J * Qs );                               % Copper area in the slot                (m^2)
    Aus         = Acu / kfill;                                             % Slot usefull area                      (m^2)
    AJ          = (A/1e2) * (J/1e6);                                       % Computed thermal loading               (A/cm*A/mm²)

end     

%% Stator lamination design
                                        
if tau_s - so < tau_p * alpha_pm                                           % Stator tooth width                     (m)
    % No shunting effect between adjacent magnets 
    w_tooth = (B_g / (Bts_max * kst)) * tau_s;                                      
else
    % Shunting effect between adjacent magnets 
    % w_tooth = (B_g / (Bts_max * kst)) * ((tau_p * alpha_pm) - (tau_s - (2 - alpha_pm) * tau_p));
    w_tooth = (B_g / (Bts_max * kst)) * ((tau_p * alpha_pm) - (tau_s - tau_p) / 2);  
end

Dsn     = Dis + 2 * (hes + hls);                                           % Slot neck diameter                     (m)

wst     = (pi * Dsn / Qs) - w_tooth;                                       % Slot top width                         (m)

switch slot_type
    case 'Rect'
        % Rectangular slot
        hus = Aus / wst;                                                   % Slot useful height                     (m)
        wsb = wst;                                                         % Slot bottom width                      (m)
    case 'Trap'
        % Trapezoidal slot
        hus = (sqrt(wst^2 + 4*Aus*pi/Qs) - wst) / (2 * pi/Qs);             % Slot useful height                     (m)
        wsb = wst + 2*pi*hus/Qs;                                           % Slot bottom width                      (m)
end

hys     = (B_g / (Bys_max * kst * p * 2)) * Dg * pi * alpha_pm/2;          % Stator yoke thickness                  (m) 
hts     = hus + hes + hls;                                                 % Slot total height                      (m)
Des     = Dis + 2 * (hys + hts);                                           % Stator outer diameter                  (m)
Dtt     = Des - 2 * hys;                                                   % Tooth top diameter                     (m)
wtb     = pi * Dtt / Qs - wsb;                                             % Tooth bottom width                     (m)
wtt     = pi * Dsn / Qs - wst;                                             % Tooth top width                        (m) 
hteeth  = hus;                                                             % Stator teeth height                    (m)

Ats     = Aus + so * hes + 0.5 * (so + wst) * hls;                         % Slot total area                        (m^2)

fprintf('Sizing completed in %d iterations.\n', counter);

%% Saving
save(fullfile(cd,'SPM_InnerRotor'));