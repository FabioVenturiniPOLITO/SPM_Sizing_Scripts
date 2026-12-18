function varargout = spm_backend(action,root,varargin)
% Adapters only. Files in MainCode and the four root scripts are read-only.
switch action
    case 'defaults'
        topology=varargin{1};
        code=clean(fileread(fullfile(root,'MainCode',['Input_' topology '.m'])));
        varargout{1}=spm_eval(code,struct);
    case 'sizing'
        inputs=varargin{1}; topology=varargin{2}; checkpoint=varargin{3};
        spm_validate(inputs);
        folder=fullfile(root,'GUI_runs',char(datetime('now','Format','yyyyMMdd_HHmmss_SSS')));
        if ~exist(folder,'dir'), mkdir(folder); end
        mkdir(fullfile(folder,'FEMM_models'));
        originalPath=path; originalDir=pwd; visible=get(groot,'DefaultFigureVisible');
        restore=onCleanup(@() restoreEnv(originalDir,originalPath,visible)); %#ok<NASGU>
        addpath(fullfile(root,'MainCode','Fun')); cd(folder);
        if exist('wrapToPi','file')~=2 || exist('wrapTo2Pi','file')~=2
            addpath(fullfile(root,'gui','compat'));
        end
        set(groot,'DefaultFigureVisible','off');
        inputs.gui_checkpoint=checkpoint;
        code=clean(fileread(fullfile(root,'MainCode',['Sizing_' topology '.m'])));
        code=regexprep(code,'(?m)^(\s*while[^\n]*\n)','$1gui_checkpoint();\n');
        before=findall(groot,'Type','figure');
        try
            result=execute(code,inputs,folder,'runtime_sizing.m');
            required={'Dir','Der','Dis','Des','Dpm','Dg','Lat','hus','Aus','wst','wsb','wtb','wtt'};
            for k=1:numel(required)
                v=result.(required{k});
                assert(isreal(v) && isfinite(v) && v>=0,'SPM:Geometry', ...
                    'Invalid geometry: %s. Review the inputs.',required{k});
            end
            assert(result.hus>0 && result.wst>0 && result.Aus>0 && result.wdg.kwdg>0, ...
                'SPM:Geometry','Slot or winding geometry is not feasible.');
            plotseed=result; plotseed.hgap=inputs.hg;
            execute(clean(fileread(fullfile(root,'MainCode','PlotSizing.m'))), ...
                plotseed,folder,'runtime_plot.m');
        catch err
            delete(setdiff(findall(groot,'Type','figure'),before)); rethrow(err);
        end
        state=struct('inputs',rmfield(inputs,'gui_checkpoint'),'result',result, ...
            'topology',topology,'folder',folder,'modelReady',false,'noLoad',[], ...
            'noLoadOptions',[],'t',1,'modelFile','');
        save(fullfile(folder,'sizing.mat'),'state');
        varargout={state,newFigures(before)};
    case 'model'
        state=varargin{1}; options=varargin{2}; checkpoint=varargin{3};
        assert(exist(fullfile(options.femmPath,'openfemm.m'),'file')==2, ...
            'SPM:FEMM','Select the FEMM 4.2 mfiles folder.');
        originalPath=path; originalDir=pwd; visible=get(groot,'DefaultFigureVisible');
        restore=onCleanup(@() restoreEnv(originalDir,originalPath,visible)); %#ok<NASGU>
        addpath(options.femmPath,fullfile(root,'MainCode','Fun')); cd(state.folder);
        if ~isfield(options,'periodicity'), options.periodicity='auto'; end
        [factor,boundary]=spm_periodicity(state.result,options.periodicity);
        options.t=factor; options.boundary=boundary;
        checkpoint();
        try
            if strcmp(state.topology,'InnerRotor')
                seed=state.result; seed.use_periodicity=true; seed.gui_checkpoint=checkpoint;
                code=clean(fileread(fullfile(root,'femm_design_SPM.m')));
                code=regexprep(code,'(?m)^script_folder[^\S\n]*=[^\n]*$', ...
                    ['script_folder = ' literal(state.folder) ';']);
                code=assignment(code,'N_turns',options.Nturns);
                if boundary==5, period=1; anti=factor; else, period=factor; anti=1; end
                code=regexprep(code,'(?m)^\[period, antiperiod\][^\n]*$', ...
                    sprintf('period = %d; antiperiod = %d;',period,anti));
                code=regexprep(code,'(?m)^addpath\(''c:[^\n]*$', ...
                    ['addpath(' literal(options.femmPath) ');']);
                code=regexprep(code,'(?m)^(main_restore;|main_maximize;|mi_zoomnatural;)[^\n]*$','');
                code=regexprep(code,'(?m)^(\s*for[^\n]*\n)','$1gui_checkpoint();\n');
                model=execute(code,seed,state.folder,'runtime_model.m');
                state.t=model.t;
                state.modelFile=fullfile(state.folder,'FEMM_models','SPM_InnerRotor.fem');
                mi_close;
            else
                state.modelFile=spm_outer_femm(state.result,state.folder,options.Nturns,checkpoint,factor,boundary);
                state.t=factor;
            end
            closefemm;
        catch err
            try, closefemm; catch, end
            rethrow(err);
        end
        state.modelReady=true; state.noLoad=[]; state.noLoadOptions=[];
        state.modelOptions=options;
        save(fullfile(state.folder,'sizing.mat'),'state');
        varargout{1}=state;
    case 'test'
        state=varargin{1}; kind=varargin{2}; opts=varargin{3}; checkpoint=varargin{4};
        assert(state.modelReady && exist(state.modelFile,'file')==2,'SPM:Model','Generate the FEMM model first.');
        assert(opts.dtheta>0 && opts.dtheta<=360/state.inputs.p/12, ...
            'SPM:Step','The step must provide at least 12 points per electrical period.');
        assert(opts.nnom>0 && opts.Nidiq>=3 && opts.Nidiq==fix(opts.Nidiq), ...
            'SPM:Test','Use a positive speed and at least 3 grid points per axis.');
        assert(opts.Imax>0 && opts.Rs>=0 && opts.V_max>0 && opts.n_max>0, ...
            'SPM:Test','Check current, resistance, voltage and maximum speed.');
        originalPath=path; originalDir=pwd; visible=get(groot,'DefaultFigureVisible');
        restore=onCleanup(@() restoreEnv(originalDir,originalPath,visible)); %#ok<NASGU>
        addpath(state.modelOptions.femmPath); cd(state.folder);
        set(groot,'DefaultFigureVisible','off');
        before=findall(groot,'Type','figure');
        try
            if ~strcmp(kind,'NoLoad') && (isempty(state.noLoad) || ...
                    ~isequal(state.noLoadOptions,[opts.nnom opts.dtheta]))
                [state,~]=runTest(root,state,'NoLoad',opts,checkpoint);
                autofigs=newFigures(before);
                for k=1:numel(autofigs), set(autofigs(k),'Name',['Preliminary NoLoad - ' get(autofigs(k),'Name')]); end
            end
            [state,result]=runTest(root,state,kind,opts,checkpoint);
        catch err
            delete(setdiff(findall(groot,'Type','figure'),before));
            try, closefemm; catch, end
            rethrow(err);
        end
        varargout={state,result,newFigures(before)};
    otherwise
        error('SPM:Action','Unknown action: %s',action);
end
end

function [state,result]=runTest(root,state,kind,o,checkpoint)
code=clean(fileread(fullfile(root,[kind 'Test.m'])));
% Every simulation starts from the newly sized, unrotated model.
code=regexprep(code,'(?m)^templateFile[^\S\n]*=[^\n]*$', ...
    ['templateFile = ' literal(state.modelFile) ';']);
code=regexprep(code,'(?m)^NoLoad[^\S\n]*=[^\n]*$', ...
    'NoLoad = load(fullfile(pwd,''FEMM_models'',''SPM_NoLoadTest.mat''));');
% Fit a whole electrical period (or a sixth) with an integer step count.
span=360/state.inputs.p;
if ~strcmp(kind,'NoLoad'), span=span/6; end
step=span/max(2,ceil(span/o.dtheta));
code=assignment(code,'p',state.inputs.p);
code=assignment(code,'t',state.t);
code=assignment(code,'dtheta',step);
code=assignment(code,'nnom',o.nnom);
if strcmp(kind,'Load')
    code=regexprep(code,'(?m)^Idq[^\S\n]*=[^\n]*$',sprintf('Idq = [%.17g; %.17g];',o.Id,o.Iq));
    code=strrep(code,'ylim([0 ,max(Te)*1.3]);', ...
        'if max(Te)>0 && min(Te)>=0, ylim([0 max(Te)*1.3]); end');
elseif strcmp(kind,'Curr2Flux')
    code=assignment(code,'Imax',o.Imax);
    code=assignment(code,'Nidiq',o.Nidiq);
    code=assignment(code,'Rs',o.Rs);
    code=assignment(code,'V_max',o.V_max);
    code=assignment(code,'n_max',o.n_max);
    code=strrep(code,'for k = 1 : Ncurr', ...
        sprintf('for k = 1 : Ncurr\n if ~isfinite(Id_m(k)) || ~isfinite(Iq_m(k)), continue; end'));
    code=strrep(code,'valid_mask = V_ll_map <= V_max;', ...
        'valid_mask = V_ll_map <= V_max & isfinite(Te_map);');
    code=strrep(code,'speed_fine  = linspace', ...
        sprintf('assert(numel(speed_vec)>=2,''SPM:Envelope'',''Fewer than two speed points: review limits and current grid.'');\nspeed_fine  = linspace'));
elseif strcmp(kind,'NoLoad')
    code=strrep(code,'for theta_sample = 0:SampStep:360/p-1', ...
        sprintf('for gui_sample = 1:SampPoints\n theta_sample=(gui_sample-1)*SampStep;'));
    code=strrep(code,'B_g(1:end-1)','B_g');
    code=regexprep(code,'(?m)^theta_e_Bg[^\S\n]*=[^\n]*$', ...
        'theta_e_Bg = (0:SampPoints-1)*360/SampPoints;');
    code=regexprep(code,'(?m)^theta_e_E[^\S\n]*=[^\n]*$', ...
        'theta_e_E = theta_e(1:end-1);');
    code=regexprep(code,'(?m)^theta_e_F[^\S\n]*=[^\n]*$', ...
        'theta_e_F = theta_e;');
end
% The source model uses sliding-band boundaries: move its boundary angle.
% Gap torque already represents the full motor; no extra periodicity factor.
if strcmp(state.topology,'InnerRotor'), prop=10; torqueSign=1;
else, prop=11; torqueSign=-1; end
code=regexprep(code,'(?m)^\s*mi_selectgroup\(grRotor(?:Air)?\);[^\n]*','');
code=regexprep(code,'mi_moverotate\(0,0,dtheta\);', ...
    sprintf('gui_angle=gui_angle+dtheta; mi_modifyboundprop(''AirGap'',%d,gui_angle);',prop));
code=regexprep(code,'mi_moverotate\(0,0,-numel\(theta\)\*dtheta\);', ...
    sprintf('gui_angle=0; mi_modifyboundprop(''AirGap'',%d,0);',prop));
code=regexprep(code,'mo_blockintegral\(22\)\s*\*\s*t', ...
    sprintf('(%d)*mo_gapintegral(''AirGap'',0)',torqueSign));
code=strrep(code,'mi_analyze(1);','gui_checkpoint(); mi_analyze(1);');
seed=struct('gui_checkpoint',checkpoint,'gui_angle',0);
result=execute(code,seed,state.folder,['runtime_' kind '.m']);
mi_close; closefemm;
save(fullfile(state.folder,[kind '_results.mat']),'result','o');
if strcmp(kind,'NoLoad')
    save(fullfile(state.folder,'FEMM_models','SPM_NoLoadTest.mat'),'-struct','result');
    state.noLoad=result; state.noLoadOptions=[o.nnom o.dtheta];
end
save(fullfile(state.folder,'sizing.mat'),'state');
end

function result=execute(code,seed,folder,name)
fid=fopen(fullfile(folder,name),'w'); assert(fid>=0,'SPM:Write','Cannot write to the session folder.');
fprintf(fid,'%s',code); fclose(fid);
result=spm_eval(code,seed);
end

function code=clean(code)
code=strrep(code,sprintf('\r'),'');
code=regexprep(code,'(?m)^\s*(?:close all|clear(?: all)?|clc)\s*;?\s*$','');
% Explicit paths are established by the adapter, not by the caller's pwd.
code=regexprep(code,'(?m)^addpath\(cd,\s*''(?:Fun|fun|FEMM_models)''\);?\s*$','');
code=regexprep(code,'(?m)^\s*save\([^\n]*\);?\s*$','');
end
function code=assignment(code,name,value)
pattern=['(?m)^' name '[^\S\n]*=[^\n]*$'];
if ~isempty(regexp(code,pattern,'once'))
    code=regexprep(code,pattern,sprintf('%s = %.17g;',name,value));
end
end
function out=literal(value)
value=strrep(value,'\','/');
out=['''' strrep(value,'''','''''') ''''];
end
function figs=newFigures(before)
figs=setdiff(findall(groot,'Type','figure'),before,'stable');
figs=flipud(figs(:));
end
function restoreEnv(folder,oldpath,visible)
cd(folder); path(oldpath); set(groot,'DefaultFigureVisible',visible);
end
