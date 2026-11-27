function rows = spm_schema
% key, label, display unit, SI/display multiplier, group, choices.
rows = {
 'Tnom','Rated torque','Nm',1,1,{};
 'AJ_max','Maximum thermal loading','A/cm A/mm2',1,1,{};
 'J','Current density','A/mm2',1e6,1,{};
 'Qs','Number of slots','-',1,2,{};
 'p','Pole pairs','-',1,2,{};
 'hg','Air gap','mm',1e-3,2,{};
 'hes','Slot edge height','mm',1e-3,2,{};
 'hls','Slot link height','mm',1e-3,2,{};
 'so','Slot opening','mm',1e-3,2,{};
 'lambda','Aspect ratio L / Dg','p.u.',1,2,{};
 'Dmin','Minimum inner diameter','mm',1e-3,2,{};
 'slot_type','Slot shape','',1,2,{'Trap','Rect'};
 'wdg.type','Winding type','',1,3,{'Dist','Conc'};
 'wdg.Layers','Layers','',1,3,{'SL','DL'};
 'wdg.npitch','Pitch reduction','slots',1,3,{};
 'kfill','Slot fill factor','p.u.',1,3,{};
 'Bys_max','Stator yoke flux density','T',1,4,{};
 'Byr_max','Rotor yoke flux density','T',1,4,{};
 'Bts_max','Stator tooth flux density','T',1,4,{};
 'kst','Stacking factor','p.u.',1,4,{};
 'Br','Remanent flux density','T',1,5,{};
 'hpm','Magnet height','mm',1e-3,5,{};
 'alpha_pm','Magnet pole coverage','p.u.',1,5,{};
 'mur','Relative permeability','p.u.',1,5,{};
 'mu0','Free-space permeability','H/m',1,5,{};
};
end
