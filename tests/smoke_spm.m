function smoke_spm(root,topologies)
% Real sizing + FEMM + original plots for both rotor configurations.
% Creates its own GUI_runs sessions; never reads pre-existing FEMM models.
if nargin==0, root=fileparts(fileparts(mfilename('fullpath'))); end
if nargin<2, topologies={'InnerRotor','OuterRotor'}; end
addpath(fullfile(root,'gui'));
modelOptions=struct('femmPath','C:\femm42\mfiles','Nturns',5,'periodicity','auto');
o=struct('nnom',2000,'dtheta',2,'Id',0,'Iq',50,'Imax',100, ...
    'Nidiq',3,'Rs',.01,'V_max',400,'n_max',1000);
for topology=topologies
    fprintf('\n=== %s ===\n',topology{1});
    inputs=spm_backend('defaults',root,topology{1});
    [state,figs]=spm_backend('sizing',root,inputs,topology{1},@() []);
    assert(numel(figs)==2,'Expected geometry and table figures.'); delete(figs);
    state=spm_backend('model',root,state,modelOptions,@() []);
    assert(state.t==4,'Default machines should support four sectors.');
    assert(exist(state.modelFile,'file')==2);
    o.dtheta=360/inputs.p/12;
    [state,loadResult,figs]=spm_backend('test',root,state,'Load',o,@() []);
    assert(numel(figs)==7,'Expected automatic NoLoad (5) plus Load (2).');
    assert(all(isfinite(loadResult.Te)) && all(isfinite(state.noLoad.B_g)));
    assert(numel(state.noLoad.B_g)==1000);
    fprintf('Model=%s\nBg1=%g T, offset=%g deg, Load torque=%g Nm\n', ...
        state.modelFile,state.noLoad.B_1g,state.noLoad.offset,mean(loadResult.Te));
    delete(figs);
    [state,maps,figs]=spm_backend('test',root,state,'Curr2Flux',o,@() []);
    assert(numel(figs)==2,'Expected envelope and current trajectory.');
    assert(~isempty(maps.speed_vec) && all(isfinite(maps.torque_vec)));
    fprintf('Current map points=%d, speed points=%d, max torque=%g Nm\n', ...
        nnz(maps.valid),numel(maps.speed_vec),max(maps.torque_vec));
    delete(figs);
    % Original scripts are still intact and each test starts from this model.
    assert(contains(fileread(fullfile(state.folder,'runtime_Load.m')),strrep(state.modelFile,'\','/')));
    assert(~contains(fileread(fullfile(state.folder,'runtime_Load.m')),'mi_moverotate'));
end
app=SPMTeachingApp(root); drawnow;
app.openTests();
assert(isempty(app.TestFigure),'Tests must remain locked before sizing.');
app.State=state;
app.openTests();
assert(isgraphics(app.TestFigure) && numel(fieldnames(app.TestFields))==9);
assert(isgraphics(app.Figure));
app.close();
fprintf('\nSMOKE TEST PASSED\n');
end
