function modelFile = spm_outer_femm(s,folder,Nturns,checkpoint,t,boundary)
% Outer-rotor extension of femm_design_SPM, with the requested sector.
% Same groups (stator=1, rotor=2, rotor air=3), circuits and AirGap boundary.
% The supplied inner-rotor generator is used directly for InnerRotor.
assert(s.Des<s.Dpm && s.Dpm<s.Dir && s.Dir<s.Der, ...
    'SPM:OuterGeometry','Inconsistent outer-rotor diameters.');
Qs=s.Qs; p=s.p;
thetaModel=360/t; nSlots=Qs/t; nPoles=2*p/t;
pitch=360/Qs; pole=360/(2*p); cover=s.alpha_pm*pole;
rGap=(s.Des+s.Dpm)/4; band=s.hg/6;
rStatBand=rGap-band/2; rRotBand=rGap+band/2;
ra=s.Des/2; ja=asind(s.so/(2*ra));
xa=sqrt(ra^2-(s.so/2)^2); ya=s.so/2;
xb=ra-s.hes; yb=ya;
xc=s.Dsn/2; yc=s.wst/2;
xd=s.Dtt/2; yd=s.wsb/2;
assert(xa>xb && xb>xc && xc>xd && xd>s.Dis/2, ...
    'SPM:OuterGeometry','Invalid outer-rotor slot geometry.');
[phase_id,nLayers,nSides]=spm_winding_sides(s);
openfemm(1); newdocument(0);
mi_probdef(0,'meters','planar',1e-8,s.Lat,20,0); smartmesh(1);
if boundary==5, gapType=7; else, gapType=6; end
mi_addboundprop('AirGap',0,0,0,0,0,0,0,0,gapType,0,0);
mi_addboundprop('dir',0,0,0,0,0,0,0,0,0);
for r=[s.Dis/2,s.Dir/2,s.Der/2,rStatBand,rRotBand]
    arcAt(r,0,thetaModel,2.5);
end
for r=[rStatBand,rRotBand]
    selectArc(r,thetaModel);
    mi_setarcsegmentprop(1,'AirGap',0,0); mi_clearselected;
end
selectArc(s.Der/2,thetaModel);
mi_setarcsegmentprop(2.5,'dir',0,2); mi_clearselected;
% Stator slots run inward, starting at half a slot pitch.
nodes=[xa ya;xb yb;xc yc;xd yd;xd -yd;xc -yc;xb -yb;xa -ya];
xLayers=[xc xd];
if nLayers==2
    ym=sqrt((yc^2+yd^2)/2);
    xm=xc-s.Aus/(2*(yc+ym));
    xLayers=[xc xm xd];
end
for slot=1:nSlots
    checkpoint(); angle=(slot-0.5)*pitch;
    for j=1:size(nodes,1)-1
        lineAt(nodes(j,:),nodes(j+1,:),angle);
    end
    lineAt([xc yc],[xc -yc],angle);
    if nLayers==2
        lineAt([xm ym],[xm -ym],angle);
    end
    if nSides==2, lineAt([xc 0],[xd 0],angle); end
end
arcAt(ra,0,pitch/2-ja,1);
for k=0:nSlots-2
    arcAt(ra,(k+.5)*pitch+ja,(k+1.5)*pitch-ja,1);
end
arcAt(ra,(nSlots-.5)*pitch+ja,thetaModel,1);
% PMs are inside the outer rotor. Interpole spaces remain connected to air.
for k=0:nPoles-1
    a1=k*pole+(pole-cover)/2; a2=a1+cover;
    arcAt(s.Dpm/2,a1,a2,1);
    radial(s.Dpm/2,s.Dir/2,a1); radial(s.Dpm/2,s.Dir/2,a2);
end
if t>1
    intervals=[0 s.Dis/2;s.Dis/2 s.Des/2;s.Des/2 rStatBand; ...
        rRotBand s.Dpm/2;s.Dpm/2 s.Dir/2;s.Dir/2 s.Der/2];
    for k=1:size(intervals,1)
        name=sprintf('per_%d',k);
        mi_addboundprop(name,0,0,0,0,0,0,0,0,boundary);
        for a=[0 thetaModel]
            radial(intervals(k,1),intervals(k,2),a);
            r=mean(intervals(k,:)); mi_selectsegment(r*cosd(a),r*sind(a));
        end
        mi_setsegmentprop(name,s.hg/3,0,0,0); mi_clearselected;
    end
end
mi_getmaterial('Air'); mi_getmaterial('Copper'); mi_getmaterial('M-19 Steel');
mi_modifymaterial('M-19 Steel',8,s.kst);
mi_addmaterial('PM',s.mur,s.mur,s.Br/(s.mu0*s.mur),0,0,0,0,1,0);
for ph={'A','B','C'}, mi_addcircprop(ph{1},0,1); end
angle=thetaModel/2;
polarLabel((s.Dis+s.Dtt)/4,angle,'M-19 Steel',1e-3,'<None>',0,1,0);
polarLabel((s.Dir+s.Der)/4,angle,'M-19 Steel',1e-3,'<None>',0,2,0);
polarLabel(s.Dis/4,angle,'Air',1e-3,'<None>',0,1,0);
polarLabel((s.Des/2+rStatBand)/2,angle,'Air',s.hg/3,'<None>',0,1,0);
polarLabel((s.Dpm/2+rRotBand)/2,angle,'Air',s.hg/3,'<None>',0,3,0);
if t==1, label(rGap,0,'<No Mesh>',0,'<None>',0,0,0); end
phases={'A','B','C'};
for slot=1:nSlots
    a=(slot-0.5)*pitch;
    for layer=1:nLayers
        x=(xLayers(layer)+xLayers(layer+1))/2;
        width=yc+(yd-yc)*(x-xc)/(xd-xc);
        for side=1:nSides
            if nSides==1, y=0; else, y=(2*side-3)*width/2; end
            xy=rotate([x y],a); id=phase_id(layer,2*slot-2+side);
            if id==0
                label(xy(1),xy(2),'Air',s.hg/3,'<None>',0,1,0);
            else
                label(xy(1),xy(2),'Copper',1e-3,phases{abs(id)},0,1,sign(id)*Nturns);
            end
        end
    end
end
for k=0:nPoles-1
    a=k*pole+pole/2; r=(s.Dpm+s.Dir)/4;
    % Alternating radial PM magnetization (same initial N-pole convention).
    label(r*cosd(a),r*sind(a),'PM',s.hpm/3,'<None>',mod(a+180*mod(k,2),360),2,0);
end
modelFile=fullfile(folder,'FEMM_models','SPM_OuterRotor.fem');
mi_saveas(modelFile);
mi_savedxf(fullfile(folder,'FEMM_models','SPM_OuterRotor.dxf'));
mi_close;
end

function selectArc(r,theta)
limits=unique([0 180:180:theta theta]);
for k=1:numel(limits)-1
    a=mean(limits(k:k+1)); mi_selectarcsegment(r*cosd(a),r*sind(a));
end
end
function arcAt(r,a,b,maxangle)
limits=unique([a (a+180):180:b b]);
for k=1:numel(limits)-1
    x=limits(k); y=limits(k+1);
    mi_drawarc(r*cosd(x),r*sind(x),r*cosd(y),r*sind(y),y-x,maxangle);
end
end
function radial(r1,r2,a)
mi_drawline(r1*cosd(a),r1*sind(a),r2*cosd(a),r2*sind(a));
end
function xy=rotate(xy,a)
xy=xy*[cosd(a) sind(a);-sind(a) cosd(a)];
end
function lineAt(a,b,angle)
a=rotate(a,angle); b=rotate(b,angle); mi_drawline(a(1),a(2),b(1),b(2));
end
function label(x,y,material,mesh,circuit,direction,group,turns)
mi_addblocklabel(x,y); mi_selectlabel(x,y);
mi_setblockprop(material,0,mesh,circuit,direction,group,turns); mi_clearselected;
end
function polarLabel(r,a,varargin)
label(r*cosd(a),r*sind(a),varargin{:});
end
