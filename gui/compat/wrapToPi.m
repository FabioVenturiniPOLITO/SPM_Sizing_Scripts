function value=wrapToPi(value)
% Base-MATLAB fallback; positive odd multiples of pi map to +pi.
outside=value < -pi | value > pi;
value(outside)=wrapTo2Pi(value(outside)+pi)-pi;
end
