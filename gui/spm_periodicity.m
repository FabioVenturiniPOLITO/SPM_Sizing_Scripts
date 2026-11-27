function [t,boundary]=spm_periodicity(s,requested)
% Validate each physical layer/coil side as well as the PM pole polarity.
[ids,~,~]=spm_winding_sides(s);
valid=[];
for factor=1:gcd(s.Qs,2*s.p)
    if mod(s.Qs,factor)~=0 || mod(2*s.p,factor)~=0, continue; end
    polarity=(-1)^(2*s.p/factor);
    shifted=circshift(ids,[0 2*s.Qs/factor]);
    if all(shifted==polarity*ids,'all'), valid(end+1)=factor; end %#ok<AGROW>
end
if (ischar(requested) || isstring(requested)) && strcmpi(strtrim(requested),'auto')
    t=max(valid);
else
    if ischar(requested) || isstring(requested), t=str2double(requested); else, t=requested; end
    assert(isnumeric(t) && isscalar(t) && isfinite(t) && any(t==valid), ...
        'SPM:Periodicity','Incompatible periodicity factor. Valid factors for this motor: %s.',num2str(valid));
end
if t==1, boundary=0;
elseif mod(2*s.p/t,2)==0, boundary=4;
else, boundary=5; end
end
