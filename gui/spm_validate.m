function spm_validate(s)
rows = spm_schema;
for k = 1:size(rows,1)
    key = rows{k,1};
    if startsWith(key,'wdg.'), v = s.wdg.(extractAfter(key,'.')); else, v = s.(key); end
    if isempty(rows{k,6})
        assert(isnumeric(v) && isscalar(v) && isreal(v) && isfinite(v), ...
            'SPM:Input','%s must be a finite number.',key);
        if strcmp(key,'wdg.npitch')
            assert(v>=0 && v==fix(v),'SPM:Input','Invalid pitch reduction.');
        else
            assert(v>0,'SPM:Input','%s must be positive.',key);
        end
    else
        assert(any(strcmp(v,rows{k,6})),'SPM:Input','Invalid value for %s.',key);
    end
end
assert(s.Qs==fix(s.Qs) && s.p==fix(s.p),'SPM:Input','Slot count and pole pairs must be integers.');
assert(s.kfill<=1 && s.kst<=1 && s.alpha_pm<=1,'SPM:Input','Fill, stacking and magnet coverage factors must be <= 1.');
assert(s.wdg.npitch<s.Qs/(2*s.p),'SPM:Input','Pitch reduction must be smaller than the pole pitch.');
if s.wdg.type=="Dist"
    q=s.Qs/(6*s.p);
    assert(q>=1 && q==fix(q),'SPM:Input','Distributed winding: Qs/(6p) must be an integer.');
    assert(s.wdg.Layers=="DL" || s.wdg.npitch==0,'SPM:Input','Pitch reduction requires two layers.');
else
    assert(mod(s.Qs,3*gcd(s.Qs,s.p))==0,'SPM:Input','Unbalanced concentrated winding.');
    assert(s.wdg.Layers=="DL" || mod(s.Qs,2)==0,'SPM:Input','Single-layer winding requires an even slot count.');
    assert(s.wdg.npitch==0,'SPM:Input','Pitch reduction is available only for distributed windings.');
end
end
