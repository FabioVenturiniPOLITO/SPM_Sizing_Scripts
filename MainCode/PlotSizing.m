% =========================================================================
% PLOTSIZING Geometry and geometrical data of a radial SPM machine.
% Run Input.m and the inner-rotor or outer-rotor sizing script first.
% All sizing variables are in m and m^2. Figures use mm and mm^2.
% Winding settings are read from wdg.type, wdg.Layers and wdg.npitch.
% Dsn is the slot neck diameter; Dtt is the slot bottom diameter.
% =========================================================================

%% 1. Winding sides: phase A = 1, B = 2, C = 3; sign = side polarity
% Keep each layer separate, including sides that cancel in the same slot.
% This reconstructs the drawing from Qs, p and the winding settings.
if strcmpi(wdg.type,'Conc')
    % Concentrated winding: one coil per tooth, or per alternate tooth.
    if strcmpi(wdg.Layers,'SL')
        step = 2;
        nLayers = 1;
    else
        step = 1;
        nLayers = 2;
    end

    theta_slot = 2*pi*(0:Qs-1)/Qs;
    starts = 1:step:Qs;
    returns = mod(starts,Qs)+1;

    % Coil EMF = start-side EMF minus return-side EMF.
    zcoil = exp(1i*p*theta_slot(starts)) ...
          - exp(1i*p*theta_slot(returns));

    % Assign the coil phasors to six 60-degree phase belts.
    nSpokes = Qs/gcd(Qs,step*p);
    offset = angle(zcoil(1))+(2*pi/nSpokes)/8;
    band = floor(mod(angle(zcoil)-offset+pi/6,2*pi)/(pi/3))+1;
    phaseBelt = [1 -3 2 -1 3 -2];       % U+, W-, V+, U-, W+, V-.
    coilSide = phaseBelt(band);

    sides = zeros(nLayers,Qs);
    for coil = 1:numel(starts)
        sides(1,starts(coil)) = coilSide(coil);
        sides(nLayers,returns(coil)) = -coilSide(coil);
    end
else
    % Integer-slot distributed winding: q sides per 60-degree phase belt.
    q = Qs/(6*p);
    layer1 = repmat(repelem([1 -3 2 -1 3 -2],q),1,p);

    if strcmpi(wdg.Layers,'SL')
        % A single layer occupies the entire useful slot area.
        sides = layer1;
        nLayers = 1;
    else
        % Shift the second-layer cells consistently with DistrWdg.
        layer2 = circshift(layer1,[0 wdg.npitch]);
        sides = [layer1; layer2];
        nLayers = 2;
    end
end

phaseLetters = 'ABC';
phaseColours = [0.85 0.20 0.12; 0.10 0.52 0.28; 0.12 0.35 0.80];

%% 2. Machine cross-section
% Recognize the topology from the relative positions of rotor and stator.
% An internal rotor has its outer iron surface inside the stator bore.
isInner = Der < Dis;
if isInner
    topology = 'Internal-rotor';
    r_gap = Dis/2;                      % Stator surface at the air gap.
    slotDirection = 1;                  % Slots extend towards larger radii.
    r_pm_inner = Der/2;
    r_pm_outer = Dpm/2;
else
    topology = 'External-rotor';
    r_gap = Des/2;                      % Stator surface at the air gap.
    slotDirection = -1;                 % Slots extend towards smaller radii.
    r_pm_inner = Dpm/2;
    r_pm_outer = Dir/2;
end

figure('Color','w','Name','Machine geometry','NumberTitle','off', ...
    'Position',[80 60 850 800]);
hold on;
axis equal;
grid on;

theta = linspace(0,2*pi,400);

% Draw the outer component first, so its white inner disk does not cover
% the component inside it. Each iron ring is drawn with two filled disks.
if isInner
    fill(1e3*Des/2*cos(theta),1e3*Des/2*sin(theta),[0.78 0.81 0.85]);
    fill(1e3*Dis/2*cos(theta),1e3*Dis/2*sin(theta),'w');
    fill(1e3*Der/2*cos(theta),1e3*Der/2*sin(theta),[0.48 0.55 0.63]);
    fill(1e3*Dir/2*cos(theta),1e3*Dir/2*sin(theta),'w');
else
    fill(1e3*Der/2*cos(theta),1e3*Der/2*sin(theta),[0.48 0.55 0.63]);
    fill(1e3*Dir/2*cos(theta),1e3*Dir/2*sin(theta),'w');
    fill(1e3*Des/2*cos(theta),1e3*Des/2*sin(theta),[0.78 0.81 0.85]);
    fill(1e3*Dis/2*cos(theta),1e3*Dis/2*sin(theta),'w');
end

% Draw 2*p magnets, alternating their polarity colours.
for pole = 1:2*p
    centre = (pole-1)*pi/p;
    halfWidth = alpha_pm*pi/(2*p);
    theta_pm = linspace(centre-halfWidth,centre+halfWidth,30);

    % Follow the inner arc, then the outer arc in the opposite direction.
    x_pm = [r_pm_inner*cos(theta_pm), r_pm_outer*cos(fliplr(theta_pm))];
    y_pm = [r_pm_inner*sin(theta_pm), r_pm_outer*sin(fliplr(theta_pm))];

    if mod(pole,2) == 1
        colour = [0.85 0.25 0.20];
    else
        colour = [0.25 0.45 0.80];
    end
    fill(1e3*x_pm,1e3*y_pm,colour);
end

% Sample the useful slot from its neck to its bottom.
% Width varies linearly between wst and wsb; for Rect, both are equal.
% Radius increases for an internal rotor and decreases for an external rotor.
r_winding = linspace(Dsn/2,Dtt/2,41);
w_winding = linspace(wst,wsb,41);
a_winding = w_winding./(2*r_winding);

% Add the opening and link sections to obtain the complete slot boundary.
r_slot = [r_gap, r_gap+slotDirection*hes, r_winding];
w_slot = [so, so, w_winding];

% Convert circumferential widths to half-angles: width = radius*angle.
halfAngle = w_slot./(2*r_slot);

% Close both ends with circular arcs, including the slot opening.
% The opening arc is needed also when the slots extend towards the bore.
bottomArc = linspace(-halfAngle(end),halfAngle(end),20);
openingArc = linspace(halfAngle(1),-halfAngle(1),20);
r_outline = [r_slot, r_slot(end)*ones(1,20), ...
             fliplr(r_slot), r_slot(1)*ones(1,20)];
a_outline = [-halfAngle, bottomArc, fliplr(halfAngle), openingArc];

% Draw each slot and place its winding sides in the useful slot area.
for slot = 1:Qs
    centre = (slot-1)*2*pi/Qs;
    x_slot = r_outline.*cos(centre+a_outline);
    y_slot = r_outline.*sin(centre+a_outline);
    fill(1e3*x_slot,1e3*y_slot,'w');

    for layer = 1:nLayers
        if strcmpi(wdg.type,'Conc')
            % Vertical division in local slot coordinates: sides are
            % adjacent across the width, at the same radial position.
            rr = r_winding;
            if nLayers == 1
                left = -a_winding;
                right = a_winding;
                labelAngle = centre;
            elseif layer == 1
                % Layer 1: counterclockwise half, facing the wound tooth.
                left = zeros(size(a_winding));
                right = a_winding;
                labelAngle = centre+a_winding(21)/2;
            else
                % Layer 2: clockwise half, containing the return side.
                left = -a_winding;
                right = zeros(size(a_winding));
                labelAngle = centre-a_winding(21)/2;
            end
            labelRadius = r_winding(21);
        else
            % One layer occupies the whole slot. With two layers, divide
            % the depth: layer 1 near the air gap, layer 2 near the yoke.
            if nLayers == 1
                section = 1:41;
            elseif layer == 1
                section = 1:21;
            else
                section = 21:41;
            end
            rr = r_winding(section);
            left = -a_winding(section);
            right = a_winding(section);
            % Weight the label position by width to avoid triangular tips.
            labelRadius = sum(rr.*w_winding(section))/sum(w_winding(section));
            labelAngle = centre;
        end

        % Follow the two sides and the circular ends of this winding cell.
        cellRadius = [rr, rr(end)*ones(1,12), ...
                      fliplr(rr), rr(1)*ones(1,12)];
        cellAngle = centre+[left, linspace(left(end),right(end),12), ...
                    fliplr(right), linspace(right(1),left(1),12)];

        side = sides(layer,slot);
        phase = abs(side);
        colour = phaseColours(phase,:);
        fill(1e3*cellRadius.*cos(cellAngle), ...
             1e3*cellRadius.*sin(cellAngle),0.82+0.18*colour);

        % Negative sides use an uppercase letter with a straight overbar.
        % Use bold LaTeX letters for both signs to keep the same appearance.
        letter = phaseLetters(phase);
        if side < 0
            letter = ['$\overline{\mathbf{' letter '}}$'];
        else
            letter = ['$\mathbf{' letter '}$'];
        end
        text(1e3*labelRadius*cos(labelAngle), ...
             1e3*labelRadius*sin(labelAngle),letter, ...
             'Color',colour,'FontWeight','bold','FontSize',15, ...
             'Interpreter','latex', ...
             'HorizontalAlignment','center','VerticalAlignment','middle');
    end
end

limit = 1.08*1e3*max(Des,Der)/2;
xlim([-limit limit]);
ylim([-limit limit]);
xlabel('x [mm]');
ylabel('y [mm]');
title(sprintf('%s SPM: %d slots, %d poles, L = %.2f mm', ...
    topology,Qs,2*p,1e3*Lat));


%% 3. Geometrical output table
% Each row contains: variable name, description, converted value and unit.
data = {
    'Qs',       'Stator slots',                   Qs,             '-';
    'p',        'Pole pairs',                     p,              '-';
    'Dir',      'Rotor inner diameter',           1e3*Dir,        'mm';
    'Der',      'Rotor outer diameter',           1e3*Der,        'mm';
    'Dpm',      'Magnet diameter facing air gap', 1e3*Dpm,        'mm';
    'Dg',       'Air-gap diameter',               1e3*Dg,         'mm';
    'Dis',      'Stator inner diameter',          1e3*Dis,        'mm';
    'Dsn',      'Slot neck diameter',             1e3*Dsn,        'mm';
    'Dtt',      'Slot bottom diameter',           1e3*Dtt,        'mm';
    'Des',      'Stator outer diameter',          1e3*Des,        'mm';
    'Lat',      'Active length',                  1e3*Lat,        'mm';
    'hgap',     'Air gap thickness',              1e3*hgap,       'mm';
    'hpm',      'Magnet thickness',               1e3*hpm,        'mm';
    'hes',      'Slot opening height',            1e3*hes,        'mm';
    'hls',      'Slot link height',               1e3*hls,        'mm';
    'hus',      'Useful slot height',             1e3*hus,        'mm';
    'hts',      'Total slot height',              1e3*hts,        'mm';
    'hteeth',   'Useful tooth height',            1e3*hteeth,     'mm';
    'hys',      'Stator yoke thickness',          1e3*hys,        'mm';
    'hyr',      'Rotor yoke thickness',           1e3*hyr,        'mm';
    'so',       'Slot opening width',             1e3*so,         'mm';
    'wst',      'Slot top width',                 1e3*wst,        'mm';
    'wsb',      'Slot bottom width',              1e3*wsb,        'mm';    
    'wtt',      'Tooth top width',                1e3*wtt,        'mm';
    'wtb',      'Tooth bottom width',             1e3*wtb,        'mm';
    'wpm',      'Magnet circumferential width',   1e3*wpm,        'mm';
    'tau_s',    'Slot pitch',                     1e3*tau_s,      'mm';
    'tau_p',    'Pole pitch',                     1e3*tau_p,      'mm';
    'Acu',      'Copper area per slot',           1e6*Acu,        'mm^2';
    'Aus',      'Useful slot area',               1e6*Aus,        'mm^2';    
    'lambda',   'Assigned aspect ratio',          lambda,         '-';
    'alpha_pm', 'Magnet coverage / pole pitch',   alpha_pm,       '-'
    };

% Display the values with three decimal places.
for row = 1:size(data,1)
    data{row,3} = sprintf('%.3f',data{row,3});
end

% Divide the available rows between two adjacent tables.
split = ceil(size(data,1)/2);
figTable = figure('Color','w','Name',[topology ' geometrical output'], ...
    'NumberTitle','off','Position',[80 100 1200 580]);

uitable('Parent',figTable,'Data',data(1:split,:), ...
    'ColumnName',{'Variable','Description','Value','Unit'},'RowName',[], ...
    'Units','normalized','Position',[0.02 0.04 0.47 0.92], ...
    'ColumnWidth',{65 285 105 65},'FontSize',11);

uitable('Parent',figTable,'Data',data(split+1:end,:), ...
    'ColumnName',{'Variable','Description','Value','Unit'},'RowName',[], ...
    'Units','normalized','Position',[0.51 0.04 0.47 0.92], ...
    'ColumnWidth',{65 285 105 65},'FontSize',11);
