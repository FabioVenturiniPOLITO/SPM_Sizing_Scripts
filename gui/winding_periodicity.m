function [period,antiperiod] = winding_periodicity(U,Qs)
% Signature required by the supplied femm_design_SPM script.
period=1; antiperiod=1;
for factor=2:Qs
    if mod(Qs,factor)~=0, continue; end
    shift=Qs/factor;
    if all(abs(U-circshift(U,[0 shift]))<1e-10), period=factor; end
    if mod(factor,2)==0 && all(abs(U+circshift(U,[0 shift]))<1e-10)
        antiperiod=factor;
    end
end
end
