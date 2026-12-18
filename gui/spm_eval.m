function spm__result = spm_eval(spm__code, spm__seed)
% Execute trusted repository scripts in a private workspace, never base.
spm__names = fieldnames(spm__seed);
for spm__i = 1:numel(spm__names)
    spm__name = spm__names{spm__i};
    eval([spm__name ' = spm__seed.(spm__name);']);
end
eval(spm__code);
spm__names = who;
spm__result = struct;
for spm__i = 1:numel(spm__names)
    spm__name = spm__names{spm__i};
    if ~startsWith(spm__name,'spm__') && ~startsWith(spm__name,'gui_')
        spm__result.(spm__name) = eval(spm__name);
    end
end
end
