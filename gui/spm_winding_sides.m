function [ids,nLayers,nSides]=spm_winding_sides(s)
nLayers=1; nSides=1; w=s.wdg;
if w.type=="Conc" && w.Layers=="DL", nSides=2; end
if w.type=="Dist" && w.Layers=="DL"
    nLayers=2; full=w; full.npitch=0; layout=DistrWdg(s.Qs,s.p,full);
else
    layout=w.layout;
end
data=[layout.U;layout.V;layout.W]; ids=zeros(nLayers,2*s.Qs);
for slot=1:s.Qs
    left=2*slot-1; right=2*slot;
    for phase=1:3
        v=data(phase,slot);
        if v==0, continue; end
        if abs(v)==1
            assert(all(ids(1,[left right])==0),'SPM:Winding','Overlapping phases.');
            ids(1,[left right])=sign(v)*phase;
        else
            assert(abs(v)==0.5,'SPM:Winding','Unexpected winding coefficient.');
            if data(phase,mod(slot-2,s.Qs)+1)~=0, side=left; else, side=right; end
            if ids(1,side)~=0, side=left+right-side; end
            assert(ids(1,side)==0,'SPM:Winding','Overlapping phases.');
            ids(1,side)=sign(v)*phase;
        end
    end
end
if nLayers==2, ids(2,:)=circshift(ids(1,:),2*w.npitch); end
if nSides==1
    assert(isequal(ids(:,1:2:end),ids(:,2:2:end)), ...
        'SPM:Winding','Incompatible winding layout.');
end
end
