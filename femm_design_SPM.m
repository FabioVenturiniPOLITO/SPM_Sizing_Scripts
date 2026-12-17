% =========================================================================
% Surface Permanent Magnet (SPM) machine - Inner or outer rotor FEMM design
% Run the corresponding input and sizing scripts before this script.
% All sizing parameters are read directly from the MATLAB workspace.
% Lengths are in meters; p is the number of pole pairs.
% Author:       Fabio Venturini
% Date:         12/11/2026
% =========================================================================
script_folder = fileparts(mfilename('fullpath'));
cd(script_folder);
addpath(cd, 'fun');

%% Preliminary settings and computations

assert(exist('Des','var') == 1, ...
    'Run the input and sizing scripts before femm_design_SPM.');

pathname = fullfile(script_folder,'FEMM_models');
if ~exist(pathname,'dir')
    mkdir(pathname);
end
if ~exist('use_periodicity','var')
    use_periodicity = true;               % Set false in the workspace for the full machine
end
N_turns         = 5;                      % Turns per coil side 

grpStat         = 1;                      % Stator group
grpRot          = 2;                      % Rotor group (no rotor air)
grpRotAir       = 3;                      % Rotor air group

% Recognize the topology from the relative positions of rotor and stator.
isInner = Der < Dis;
if isInner
    filename        = 'SPM_InnerRotor';
    topology        = 'Inner rotor';
    slotDirection   = 1;                 % Slots extend towards larger radii
    rStatorGap      = Dis/2;             % Stator surface facing the air gap
    rStatorYoke     = Des/2;             % Back surface of the stator yoke
    rRotorPM        = Der/2;             % Rotor iron surface supporting PMs
    rBore           = Dir/2;             % Central air region
    groupInner      = grpRot;
    groupOuter      = grpStat;
    rotor_angle_index = 10;              % FEMM air-gap inner angle
elseif Des < Dir
    filename        = 'SPM_OuterRotor';
    topology        = 'Outer rotor';
    slotDirection   = -1;                % Slots extend towards smaller radii
    rStatorGap      = Des/2;
    rStatorYoke     = Dis/2;
    rRotorPM        = Dir/2;
    rBore           = Dis/2;
    groupInner      = grpStat;
    groupOuter      = grpRot;
    rotor_angle_index = 11;              % FEMM air-gap outer angle
else
    error('The stator and rotor diameters do not identify a valid topology.');
end

assert(abs(slotDirection*(rStatorGap-Dpm/2)-hg) < max(1e-10,1e-6*hg), ...
    'The stator and PM diameters do not give the specified air-gap thickness.');

tau_p_deg       = 360/(2*p);              % Pole pitch                 (deg)
tau_s_deg       = 360/Qs;                 % Slot pitch                 (deg)
betam           = alpha_pm*tau_p_deg;     % PM angular coverage        (deg)
rGap            = (Dpm/2+rStatorGap)/2;  % Mid-air-gap radius         (m)
hBand           = hg/6;                 % Unmeshed air-gap band      (m)
rGapRot         = rGap-slotDirection*hBand/2;  % Rotor-side band radius (m)
rGapStat        = rGap+slotDirection*hBand/2;  % Stator-side band radius (m)
rOuter          = max(Des,Der)/2;        % Outermost machine radius   (m)
rotor_angle     = 0;                     % Rotor air-gap angle        (deg)
stator_angle    = 0;                     % Stator air-gap angle       (deg)
% The sizing variables tau_p and tau_s remain in meters.

%% Mesh settings
% Local mesh sizes in meters: 1e-3 = 1 mm.
% FEMM can refine the mesh further near corners and narrow regions.

MeshSize.Stator       = 10*1e-3;            % Stator iron
MeshSize.Rotor        = 10*1e-3;            % Rotor iron
MeshSize.Copper       = 10*1e-3;            % Slot conductors
MeshSize.PM           = hpm/3;            % Permanent magnets
MeshSize.AirRotor     = hg/3;             % Rotor-side air gap
MeshSize.AirStator    = hg/3;             % Stator-side air gap and slot openings
MeshSize.RotorBore    = 10e-3;            % Air in the rotor bore
MeshSize.StatorBore   = 10e-3;            % Air in the stator bore (outer rotor)
MeshSize.PeriodicEdge = hg/3;             % Maximum size on periodic straight edges

% Maximum angular step for arc discretization (deg).
MeshSize.IronArc      = 2.5;               % Iron outer and inner circles
MeshSize.SlotArc      = 2.5;               % Stator bore between slot openings
MeshSize.PMArc        = 2.5;               % PM outer surface
MeshSize.AirGapArc    = 2.5;               % Both sides of the air-gap boundary

MeshSize.SmartMesh    = 0;               % 1: enabled; 0: disabled

%% Winding layout
% U, V, W from the sizing correspond to FEMM circuits A, B, C.
% Two entries per slot reconstruct the winding from the sizing coefficients.
% Identical entries are assigned to one physical region for SL and Dist DL.

phases = {'A','B','C'};
nLayers = 1;
nSides = 1;
if wdg.type == "Conc" && wdg.Layers == "DL"
    nSides = 2;
end

if wdg.type == "Conc"
    w_layout = StarOfSlots(Qs,p,wdg);
else
    w_layout = DistrWdg(Qs,p,wdg);
end

if wdg.type == "Dist" && wdg.Layers == "DL"
    % Build the first layer at full pitch; shift the second by npitch.
    nLayers = 2;
    wdg_fullpitch = wdg;
    wdg_fullpitch.npitch = 0;
    w_first = DistrWdg(Qs,p,wdg_fullpitch);
else
    % Concentrated DL uses the two circumferential slot halves.
    w_first = w_layout;
end

ph_data = [w_first.U; w_first.V; w_first.W];
phase_id = zeros(nLayers,2*Qs);           % Signed phase: +/-1=A, +/-2=B, +/-3=C

for i = 1:Qs
    left = 2*i-1;
    right = 2*i;
    previous = mod(i-2,Qs)+1;

    for l = 1:3
        val = ph_data(l,i);
        if val == 0
            continue
        end

        if abs(val) == 1
            assert(all(phase_id(1,[left,right]) == 0), ...
                'Overlapping phases in slot %d.',i);
            phase_id(1,[left,right]) = sign(val)*l;
        elseif abs(val) == 0.5
            if ph_data(l,previous) ~= 0
                side = left;
            else
                side = right;
            end
            if phase_id(1,side) ~= 0
                side = left+right-side;
            end
            assert(phase_id(1,side) == 0,'Overlapping phases in slot %d.',i);
            phase_id(1,side) = sign(val)*l;
        else
            error('Unexpected winding coefficient in slot %d.',i);
        end
    end
end

if nLayers == 2
    phase_id(2,:) = circshift(phase_id(1,:),2*wdg.npitch);
end

if nSides == 1
    assert(isequal(phase_id(:,1:2:end),phase_id(:,2:2:end)), ...
        'Each SL slot or distributed DL layer must contain one phase and sign.');
end

% Uppercase = positive current direction; lowercase = negative direction.
wdg_layout = strings(nLayers,2*Qs);
for j = 1:nLayers
    for k = 1:2*Qs
        id = phase_id(j,k);
        if id > 0
            wdg_layout(j,k) = phases{id};
        elseif id < 0
            wdg_layout(j,k) = lower(phases{-id});
        end
    end
end

%% Machine periodicity
% Check the complete winding, including all phases and layers.
% The sector must also contain an integer number of slots and PM poles.

[period, antiperiod] = winding_periodicity(wdg.layout.U, Qs);

% winding_periodicity returns repetition factors, as in the current helper.
t = max(period,antiperiod);
if ~use_periodicity
    t = 1;
end

if t == 1
    periodicity_type = 'Full machine';
    bnd_type = 0;
elseif period >= antiperiod
    periodicity_type = 'Periodic';
    bnd_type = 4;
else
    periodicity_type = 'AntiPeriodic';
    bnd_type = 5;
end

assert(rem(Qs,t) == 0 && rem(2*p,t) == 0, ...
    'The sector must contain an integer number of slots and PM poles.');

Qs_model = Qs/t;                         % Slots in the FEMM sector
Np_model = 2*p/t;                        % PM poles in the FEMM sector
theta_model = 360/t;                     % Sector angle               (deg)
% Block areas refer to this sector; full-machine areas are multiplied by t.

%% Slot coordinates
% Flat useful slot: area (wst+wsb)*hus/2, as in the sizing.
% Slot depth increases or decreases with radius according to the topology.

ra = rStatorGap;
ja = asind(so/(2*ra));
xa = ra*cosd(ja);
ya = so/2;

xb = ra+slotDirection*hes;
yb = so/2;

xc = Dsn/2;
yc = wst/2;

xd = Dtt/2;
yd = wsb/2;

addpath('c:\femm42\mfiles');
openfemm(1);
newdocument(0);

mi_probdef(0,'meters','planar',1e-8,Lat,20,0);
mi_smartmesh(MeshSize.SmartMesh);

%% Main geometry design
% Arcs are split at 180 degrees when needed.

arc_angles = unique([0,180:180:theta_model,theta_model]);
for i = 1:numel(arc_angles)-1
    a1 = arc_angles(i);
    a2 = arc_angles(i+1);
    for r = [rStatorYoke,Der/2,Dir/2]
        if r > 0
            mi_drawarc(r*cosd(a1),r*sind(a1), ...
                       r*cosd(a2),r*sind(a2),a2-a1,MeshSize.IronArc);
        end
    end
end

%% Stator slot design

mi_drawline(xa,ya,xb,yb);
mi_drawline(xb,yb,xc,yc);
mi_drawline(xc,yc,xd,yd);
if yd > 0                              % A triangular slot has one bottom vertex
    mi_drawline(xd,yd,xd,-yd);
end
mi_drawline(xd,-yd,xc,-yc);
mi_drawline(xc,-yc,xb,-yb);
mi_drawline(xb,-yb,xa,-ya);

% Separate the useful copper area from the opening and link.
mi_drawline(xc,yc,xc,-yc);
if nSides == 2
    mi_drawline(xc,0,xd,0);              % Two coil sides for concentrated DL only
end

x_layers = [xc,xd];
if nLayers == 2
    % Transverse split: air-gap-side and yoke-side layers of equal area.
    ym = sqrt((yc^2+yd^2)/2);
    xm = xc+slotDirection*Aus/(2*(yc+ym));
    mi_drawline(xm,ym,xm,-ym);
    x_layers = [xc,xm,xd];
end

% Put the first slot at half a slot pitch: sector cuts pass through teeth.
slot_margin = 1e-6;
slot_halfwidth = max([ya,yc,yd]);
mi_selectrectangle(min([xa,xb,xc,xd])-slot_margin,-slot_halfwidth-slot_margin, ...
                   max([xa,xb,xc,xd])+slot_margin,slot_halfwidth+slot_margin,4);
mi_setgroup(grpStat);
mi_clearselected;
mi_selectgroup(grpStat);
mi_moverotate(0,0,tau_s_deg/2);
if Qs_model > 1
    mi_selectgroup(grpStat);
    mi_copyrotate2(0,0,tau_s_deg,Qs_model-1,4);
end
mi_clearselected;

% Stator surface: leave the slot mouths open to the air gap.
a = tau_s_deg/2-ja;
mi_drawarc(ra,0,ra*cosd(a),ra*sind(a),a,MeshSize.SlotArc);
for i = 0:Qs_model-2
    a1 = (i+0.5)*tau_s_deg+ja;
    a2 = (i+1.5)*tau_s_deg-ja;
    mi_drawarc(ra*cosd(a1),ra*sind(a1), ...
               ra*cosd(a2),ra*sind(a2),a2-a1,MeshSize.SlotArc);
end
a = (Qs_model-0.5)*tau_s_deg+ja;
mi_drawarc(ra*cosd(a),ra*sind(a), ...
           ra*cosd(theta_model),ra*sind(theta_model),theta_model-a,MeshSize.SlotArc);

%% Surface permanent magnet design

for i = 0:Np_model-1
    a1 = i*tau_p_deg+(tau_p_deg-betam)/2;
    a2 = i*tau_p_deg+(tau_p_deg+betam)/2;

    mi_drawline(rRotorPM*cosd(a1),rRotorPM*sind(a1), ...
                Dpm/2*cosd(a1),Dpm/2*sind(a1));
    mi_drawarc(Dpm/2*cosd(a1),Dpm/2*sind(a1), ...
               Dpm/2*cosd(a2),Dpm/2*sind(a2),betam,MeshSize.PMArc);
    mi_drawline(Dpm/2*cosd(a2),Dpm/2*sind(a2), ...
                rRotorPM*cosd(a2),rRotorPM*sind(a2));
end

%% Air gap design
% Two concentric arcs enclose an unmeshed band at mid-gap.
% The same air-gap property couples the rotor and stator sides.

if bnd_type == 5
    airgap_bnd_type = 7;                 % Anti-periodic Air Gap
else
    airgap_bnd_type = 6;                 % Periodic Air Gap, also for the full machine
end

% FEMM expects the inner angle first and the outer angle second.
if isInner
    inner_angle = rotor_angle;
    outer_angle = stator_angle;
else
    inner_angle = stator_angle;
    outer_angle = rotor_angle;
end
mi_addboundprop('AirGap',0,0,0,0,0,0,0,0, ...
                airgap_bnd_type,inner_angle,outer_angle);

for r = [rGapRot,rGapStat]
    for i = 1:numel(arc_angles)-1
        a1 = arc_angles(i);
        a2 = arc_angles(i+1);
        mi_drawarc(r*cosd(a1),r*sind(a1), ...
                   r*cosd(a2),r*sind(a2),a2-a1,MeshSize.AirGapArc);
    end
end

for r = [rGapRot,rGapStat]
    for i = 1:numel(arc_angles)-1
        a = (arc_angles(i)+arc_angles(i+1))/2;
        mi_selectarcsegment(r*cosd(a),r*sind(a));
    end
end
mi_setarcsegmentprop(MeshSize.AirGapArc,'AirGap',0,0);
mi_clearselected;

%% Boundaries

mi_addboundprop('dir',0,0,0,0,0,0,0,0,0);
for i = 1:numel(arc_angles)-1
    a = (arc_angles(i)+arc_angles(i+1))/2;
    mi_selectarcsegment(rOuter*cosd(a),rOuter*sind(a));
end
mi_setarcsegmentprop(MeshSize.IronArc,'dir',0,groupOuter);
mi_clearselected;

if t > 1
    % One distinct boundary property for each pair of matching segments.
    % Leave the band between rGapRot and rGapStat open at both sector edges.
    r_segments = [0,rBore; Dir/2,Der/2; rRotorPM,Dpm/2; ...
                  Dpm/2,rGapRot; rGapStat,rStatorGap; Dis/2,Des/2];
    edge_groups = [groupInner,grpRot,grpRot,grpRot,grpStat,grpStat];
    for i = 1:size(r_segments,1)
        r1 = r_segments(i,1);
        r2 = r_segments(i,2);
        if r1 == r2
            continue
        end

        bnd_lateral = sprintf('per_%d',i);
        mi_addboundprop(bnd_lateral,0,0,0,0,0,0,0,0,bnd_type);
        mi_drawline(r1,0,r2,0);
        mi_drawline(r1*cosd(theta_model),r1*sind(theta_model), ...
                    r2*cosd(theta_model),r2*sind(theta_model));

        r = (r1+r2)/2;
        mi_selectsegment(r,0);
        mi_selectsegment(r*cosd(theta_model),r*sind(theta_model));
        mi_setsegmentprop(bnd_lateral,MeshSize.PeriodicEdge,0,0,0);
        mi_clearselected;
    end
end

%% Materials and circuits

Iron = 'M-19 Steel';
mi_getmaterial('Air');
mi_getmaterial('Copper');
mi_getmaterial(Iron);
mi_modifymaterial(Iron,8,kst);

Hc = Br/(mu0*mur);                       % PM coercive field          (A/m)
mi_addmaterial('PM',mur,mur,Hc,0,0,0,0,1,0);

mi_addcircprop('A',0,1);
mi_addcircprop('B',0,1);
mi_addcircprop('C',0,1);

%% Block labels

% Stator iron
a = theta_model/2;
rStat = (Dtt/2+rStatorYoke)/2;
mi_addblocklabel(rStat*cosd(a),rStat*sind(a));
mi_selectlabel(rStat*cosd(a),rStat*sind(a));
mi_setblockprop(Iron,0,MeshSize.Stator,'<None>',0,grpStat,0);
mi_clearselected;

% Rotor iron
rRot = (Dir+Der)/4;
mi_addblocklabel(rRot*cosd(a),rRot*sind(a));
mi_selectlabel(rRot*cosd(a),rRot*sind(a));
mi_setblockprop(Iron,0,MeshSize.Rotor,'<None>',0,grpRot,0);
mi_clearselected;

% Stator copper and phase assignment
for i = 1:Qs_model
    a = (i-0.5)*tau_s_deg;
    for j = 1:nLayers
        xLabel = (x_layers(j)+x_layers(j+1))/2;
        yLabel = (yc+(yd-yc)*(xLabel-xc)/(xd-xc))/2;

        for side = 1:nSides
            if nSides == 1
                y = 0;
            else
                y = (2*side-3)*yLabel;
            end
            x = xLabel*cosd(a)-y*sind(a);
            y = xLabel*sind(a)+y*cosd(a);
            id = phase_id(j,2*i-2+side);

            mi_addblocklabel(x,y);
            mi_selectlabel(x,y);
            if id == 0
                mi_setblockprop('Air',0,MeshSize.AirStator,'<None>',0,grpStat,0);
            else
                mi_setblockprop('Copper',0,MeshSize.Copper,phases{abs(id)}, ...
                                0,grpStat,sign(id)*N_turns);
            end
            mi_clearselected;
        end
    end
end

% PMs: magnetization direction
rPM = (rRotorPM+Dpm/2)/2;
PM_magdir = cell(1,Np_model);             % Radial direction expressions for FEMM
PM_angle_deg = zeros(1,Np_model);         % Direction at each PM center (deg)
for i = 0:Np_model-1
    a = i*tau_p_deg+tau_p_deg/2;
    if rem(i,2) == 0
        PM_magdir{i+1} = 'theta';         % North pole: outward normal
        PM_angle_deg(i+1) = mod(a,360);
    else
        PM_magdir{i+1} = 'theta+180';     % South pole: inward normal
        PM_angle_deg(i+1) = mod(a+180,360);
    end

    mi_addblocklabel(rPM*cosd(a),rPM*sind(a));
    mi_selectlabel(rPM*cosd(a),rPM*sind(a));
    mi_setblockprop('PM',0,MeshSize.PM,'<None>',PM_angle_deg(i+1),grpRot,0);
    mi_clearselected;
end

% Rotor-side air gap, connected to the interpole spaces
a = theta_model/2;
rAir = (Dpm/2+rGapRot)/2;
mi_addblocklabel(rAir*cosd(a),rAir*sind(a));
mi_selectlabel(rAir*cosd(a),rAir*sind(a));
mi_setblockprop('Air',0,MeshSize.AirRotor,'<None>',0,grpRotAir,0);
mi_clearselected;

% Stator-side air gap, connected to the slot openings
rAirStat = (rGapStat+rStatorGap)/2;
mi_addblocklabel(rAirStat*cosd(a),rAirStat*sind(a));
mi_selectlabel(rAirStat*cosd(a),rAirStat*sind(a));
mi_setblockprop('Air',0,MeshSize.AirStator,'<None>',0,grpStat,0);
mi_clearselected;

% Central bore represented as air: rotor bore or stator bore.
if rBore > 0
    if isInner
        bore_mesh = MeshSize.RotorBore;
    else
        bore_mesh = MeshSize.StatorBore;
    end
    rShaft = rBore/2;
    mi_addblocklabel(rShaft*cosd(a),rShaft*sind(a));
    mi_selectlabel(rShaft*cosd(a),rShaft*sind(a));
    mi_setblockprop('Air',0,bore_mesh,'<None>',0,groupInner,0);
    mi_clearselected;
end

% In the full machine, the band is a closed annulus: exclude it from meshing.
% This is a mesh hole, not an additional physical region.
if t == 1
    mi_addblocklabel(rGap*cosd(a),rGap*sind(a));
    mi_selectlabel(rGap*cosd(a),rGap*sind(a));
    mi_setblockprop('<No Mesh>',1,0,'<None>',0,0,0);
    mi_clearselected;
end

%% Geometry groups
% Each shared node or edge can belong to only one FEMM group.
% PM and copper boundaries belong to PMs and conductors, respectively.
% Slot openings and air-gap arcs belong to the corresponding air region.
% mi_setgroup changes only the group, preserving boundary and mesh properties.

% Default ownership: outer component, then inner component.
% Labels already have their physical groups and are excluded from these selections.
group_tolerance = 1e-8*rOuter;
for editmode = [0,1,3]                    % Nodes, segments, arc segments
    mi_selectcircle(0,0,rOuter+group_tolerance,editmode);
    mi_setgroup(groupOuter);
    mi_clearselected;

    mi_selectcircle(0,0,rGap,editmode);
    mi_setgroup(groupInner);
    mi_clearselected;
end

% Slot openings and links: stator air.
opening_nodes = [xa,ya; xb,yb; xa,-ya; xb,-yb];
opening_segments = [(xa+xb)/2,(ya+yb)/2; ...
                    (xb+xc)/2,(yb+yc)/2; ...
                    (xa+xb)/2,-(ya+yb)/2; ...
                    (xb+xc)/2,-(yb+yc)/2];

for i = 1:Qs_model
    a = (i-0.5)*tau_s_deg;
    for k = 1:size(opening_nodes,1)
        x = opening_nodes(k,1)*cosd(a)-opening_nodes(k,2)*sind(a);
        y = opening_nodes(k,1)*sind(a)+opening_nodes(k,2)*cosd(a);
        mi_selectnode(x,y);
    end
    for k = 1:size(opening_segments,1)
        x = opening_segments(k,1)*cosd(a)-opening_segments(k,2)*sind(a);
        y = opening_segments(k,1)*sind(a)+opening_segments(k,2)*cosd(a);
        mi_selectsegment(x,y);
    end
    mi_setgroup(grpStat);
    mi_clearselected;

    % Useful slot boundaries, including the existing SL/DL subdivisions.
    for j = 1:nLayers
        x1 = x_layers(j);
        x2 = x_layers(j+1);
        y1 = yc+(yd-yc)*(x1-xc)/(xd-xc);
        y2 = yc+(yd-yc)*(x2-xc)/(xd-xc);

        if nSides == 1
            copper_nodes = [x1,y1; x1,-y1; x2,y2; x2,-y2];
            copper_segments = [(x1+x2)/2,(y1+y2)/2; ...
                               (x1+x2)/2,-(y1+y2)/2; x1,0; x2,0];
        else
            copper_nodes = [x1,y1; x1,-y1; x2,y2; x2,-y2; x1,0; x2,0];
            copper_segments = [(x1+x2)/2,(y1+y2)/2; ...
                               (x1+x2)/2,-(y1+y2)/2; ...
                               x1,y1/2; x1,-y1/2; ...
                               x2,y2/2; x2,-y2/2; (x1+x2)/2,0];
        end

        for k = 1:size(copper_nodes,1)
            x = copper_nodes(k,1)*cosd(a)-copper_nodes(k,2)*sind(a);
            y = copper_nodes(k,1)*sind(a)+copper_nodes(k,2)*cosd(a);
            mi_selectnode(x,y);
        end
        for k = 1:size(copper_segments,1)
            x = copper_segments(k,1)*cosd(a)-copper_segments(k,2)*sind(a);
            y = copper_segments(k,1)*sind(a)+copper_segments(k,2)*cosd(a);
            mi_selectsegment(x,y);
        end
        mi_setgroup(grpStat);
        mi_clearselected;
    end
end

% PM boundaries, including their interface with the rotor iron.
for i = 0:Np_model-1
    a1 = i*tau_p_deg+(tau_p_deg-betam)/2;
    a2 = i*tau_p_deg+(tau_p_deg+betam)/2;
    a = (a1+a2)/2;

    mi_selectarcsegment(rRotorPM*cosd(a),rRotorPM*sind(a));
    mi_selectarcsegment(Dpm/2*cosd(a),Dpm/2*sind(a));
    for aEdge = [a1,a2]
        for r = [rRotorPM,Dpm/2]
            mi_selectnode(r*cosd(aEdge),r*sind(aEdge));
        end
        mi_selectsegment(rPM*cosd(aEdge),rPM*sind(aEdge));
    end
    mi_setgroup(grpRot);
    mi_clearselected;
end

% Inner and outer air-gap arcs retain their common AirGap boundary property.
for r = [rGapRot,rGapStat]
    if r == rGapRot
        group = grpRot;
    else
        group = grpStat;
    end
    for i = 1:numel(arc_angles)-1
        a = (arc_angles(i)+arc_angles(i+1))/2;
        mi_selectarcsegment(r*cosd(a),r*sind(a));
    end
    for a = arc_angles
        mi_selectnode(r*cosd(a),r*sind(a));
    end
    mi_setgroup(group);
    mi_clearselected;
end

% Sector edges inherit the group of the adjacent physical region.
if t > 1
    for i = 1:size(r_segments,1)
        if r_segments(i,1) == r_segments(i,2)
            continue
        end
        r = mean(r_segments(i,:));
        mi_selectsegment(r,0);
        mi_selectsegment(r*cosd(theta_model),r*sind(theta_model));
        mi_setgroup(edge_groups(i));
        mi_clearselected;
    end

    % Unique ownership of vertices shared by two consecutive edge regions.
    edge_radii = unique(r_segments(:)).';
    for k = 1:numel(edge_radii)
        r = edge_radii(k);
        if r < rGap
            group = groupInner;
        else
            group = groupOuter;
        end
        mi_selectnode(r,0);
        mi_selectnode(r*cosd(theta_model),r*sind(theta_model));
        mi_setgroup(group);
        mi_clearselected;
    end
end

%% Save and display
% Model name follows the detected rotor topology.

mi_saveas(fullfile(pathname,[filename,'.fem']));
mi_savedxf(fullfile(pathname,[filename,'.dxf']));

main_restore;
main_maximize;
mi_zoomnatural;

fprintf('%s - %s: %g deg, %d slots, %d poles, t = %d.\n', ...
    topology,periodicity_type,theta_model,Qs_model,Np_model,t);
