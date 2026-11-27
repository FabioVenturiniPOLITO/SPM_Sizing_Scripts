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
%                   Outer Rotor SPM sizing
% =========================================================================

addpath(cd, 'Fun')
%% Initial values                 
kc          = 1;                                                           % Initial Carter factor                  (p.u.)
Dis         = Dmin;                                                        % Initial stator inner diameter          (m)
Delta_D     = 1e-4;                                                        % Iterative diameter increase resolution (m) 
T           = 0;                                                           % Initial electromagnetic torque         (Nm)

%% Initial computations
 
hgap_       = hg * kc;                                                     % Initial airgap equivalent length       (m)
hpm_        = hpm / mur;                                                   % PM equivalent length                   (m)
B_g         = Br * hpm_ / (hpm_ + hgap_);                                  % Initial air gap flux density           (T)

cy          = (B_g / (Bys_max * kst * p * 2)) * alpha_pm * pi;
Des         = (Dis + 2 * (hes + hls) + cy*hg) / (1 - cy);                  % Initial stator outer diameter          (m)

wdg         = Winding_factor(Qs ,p, wdg);                                  % Winding factor computation
kwdg        = wdg.kwdg;

counter     = 0;

%% Iterative sizing procedure
while T <= Tnom        
        counter     = counter +1;

        Des         = Des + Delta_D;                                       % Stator outer diameter increment        (m)
        Dpm         = Des + 2 * hg;                                        % PM outer diameter                      (m)        
        Dg          = Des + hg;                                            % Air gap diameter                       (m)
        Lat         = lambda * Dg;                                         % Active length                          (m)
        tau_p       = pi * Dg / (p * 2);                                   % Polar pitch                            (m)
        tau_s       = pi * Dg / Qs;                                        % Slot pitch                             (m)
        wpm         = tau_p * alpha_pm;                                    % PM circumferential coverage            (m)
       
        hgap        = hg + hpm;                                            
        zeta_a      = 0.5*so / hg;
        kc          = tau_s / (tau_s - hgap * 4*zeta_a^2/(5 + 2*zeta_a));  % Carter factor                          (-)
       
        hg_         = hg * kc;                                             % Air gap equivalent length              (m)
        B_g         = Br * hpm_ / (hg_ + hpm_);                            % Air gap flux density                   (T)
        B_1g        = (4 * B_g * sin(alpha_pm * pi / 2)) / pi;             % Fundamental air gap flux density       (T)
        
        % Stator lamination design
        hys         = (B_g / (Bys_max * kst * p * 2)) * ...                % Stator yoke thickness                  (m)
                       Dg * pi * alpha_pm/2; 

        if tau_s - so < tau_p * alpha_pm                                   % Stator tooth width                     (m)
            % No shunting effect between adjacent magnets
            w_tooth = (B_g / (Bts_max * kst)) * tau_s;
        else
            % Shunting effect between adjacent magnets
            w_tooth = (B_g / (Bts_max * kst)) * ((tau_p * alpha_pm) - (tau_s - (2 - alpha_pm) * tau_p));
        end

        Dcrt    = w_tooth / sin(pi/Qs);                                    % Critical diameter calculation for which trapezoidal
                                                                           % slot degenerates in triangular slot
        switch slot_type
            case 'Rect'
                % Rectangular slot
                Dopt = (Des + Dcrt)/2 - (hes + hls);                       % Optimal diameter                       (m)
                
                if Dis + 2*hys < Dopt                   
                   hys = (Dopt - Dis) / 2;                                 % Stator yoke height                     (m)
                end                 
                wsb = (Dis + 2*hys - Dcrt) *tan(pi/Qs);                    % Slot bottom width                      (m)
                wst = wsb;                                                 % Slot top width                         (m)

            case 'Trap'
                % Trapezoidal slot
                if Dis + 2*hys > Dcrt
                    % Trapezoidal slot shape
                    wsb = (Dis + 2*hys - Dcrt) * tan(pi/Qs);               % Slot bottom width                      (m)
                else
                    % Triangular slot shape
                    wsb = 0;                                               % Slot bottom width                      (m)
                    hys = (Dcrt - Dis) / 2;                                % Stator yoke height                     (m)
                end
                wst = (Des - 2*(hes + hls) - Dcrt) * tan(pi/Qs);           % Slot top width                         (m)
        end

        hus     = (Des - Dis - 2*(hes + hls + hys)) / 2;                   % Slot useful height                     (m)
        hts     = hus + hes + hls ;                                        % Slot total height                      (m)
        Aus     = hus * (wsb + wst) / 2;                                   % Slot useful area                       (m^2)
        Acu     = kfill * Aus;                                             % Conductive material area in the slot   (m^2)

        % Torque computation 
        A       = J * Qs * Acu / (pi * Dg);                                % Linear current density                 (A/m)
        T       = pi / (2*sqrt(2)) * kwdg * Dg^2 *Lat * B_1g * A;          % Electromagnetic torque                 (Nm)
end     

flux_pole   = B_g * wpm * Lat;                                             % Flux per pole - max value              (Wb)
flux_pole_1 = 2/pi * B_1g * tau_p * Lat;                                   % Fundamental flux per pole - max value  (Wb)

hyr         = (flux_pole/2) / (Byr_max * Lat * kst);                       % Rotor yoke thicknees                   (m)
hts         = hus + hes + hls;                                             % Slot total height                      (m)
hteeth      = (Des - Dis) / 2 - hys - hes - hls;                           % Stator teeth height                    (m)

Dir         = Dpm + 2 * hpm;                                               % Rotor inner diameter                   (m)
Der         = Dir + 2 * hyr;                                               % Rotor inner diameter                   (m)
Dsn         = Des - 2 * (hes + hls);                                       % Slot neck diameter                     (m)
Des         = Dis + 2 * (hes + hls + hus + hys);                           % Stator outer diameter                  (m)
Dtt         = Dis + 2 * hys;                                               % Tooth top diameter                     (m)

wtb         = (pi * Dtt / Qs) - wsb;                                       % Tooth bottom width                     (m)
wtt         = (pi * Dsn / Qs) - wst;                                       % Tooth top width                        (m)

Ats         = Aus + so * hes + 0.5 * (so + wst) * hls;                     % Slot total area                        (m^2)
fprintf('Sizing completed in %d iterations.\n', counter);