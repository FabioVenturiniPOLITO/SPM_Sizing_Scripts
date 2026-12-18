function value=wrapTo2Pi(value)
% Base-MATLAB fallback; positive multiples of 2*pi map to 2*pi.
positive=value>0;
value=mod(value,2*pi);
value(value==0 & positive)=2*pi;
end
