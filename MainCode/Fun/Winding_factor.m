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
% File description: This function defines the winding layout (wdglayout) 
% using the StarOfSlots function in case of FSCW or using the DistrWdg 
% function in case of distributed windings. Given the winding layout it 
% computes the winding factor
% =========================================================================

function [wdg] = Winding_factor(Qs ,p, wdg)

    if wdg.type == "Conc"
        % Fractional slot concentrated windings
        wdg.layout = StarOfSlots(Qs, p, wdg);
    else
        % Distributed winding
        wdg.layout = DistrWdg(Qs, p, wdg);
    end
    % [ABC] = [UVW]
    U = wdg.layout.U;                                                      % Extraction of phase U from the structure wdg
    h = 1:max(40, p);                                                      % Number of harmonic orders ( at least equal to the pole pairs )  
    theta = 2*pi*(0:Qs-1)/Qs;                                              % Mechanical angular position of each slot
    kwdg_h = abs(U*exp(1i*theta(:)*h))/sum(abs(U(:)));                     % Winding factor computation 
    wdg.kwdg   = kwdg_h(p);                                                % Extraction of the fundamental winding factor 
end