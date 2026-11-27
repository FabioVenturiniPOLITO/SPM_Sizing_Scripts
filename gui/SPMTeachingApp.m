classdef SPMTeachingApp < handle
    % Native MATLAB GUI; original sizing, plotting and test scripts are reused.
    properties
        Root
        Figure
        TestFigure = []
        Fields = {}
        TestFields = struct
        State = []
        Busy = false
        Cancelled = false
        LastError = []
        Topology = 'InnerRotor'
    end
    properties (Access=private)
        MainTabs
        ResultsTab
        ResultPlots
        AnalysisButton
        ModelButton
        TopologyControl
        FemmPath
        Turns
        Periodicity
        Status
        TestStatus
        TestKind
        TestPlots
        TestRun
        ModelText
        CancelButton
        Closing = false
    end
    methods
        function app=SPMTeachingApp(root)
            app.Root=root;
            app.Figure=figure('Name','SPM | Teaching Sizing and Analysis', ...
                'NumberTitle','off','Color',[.96 .97 .98],'MenuBar','none', ...
                'ToolBar','none','Position',[35 55 1360 840], ...
                'CloseRequestFcn',@(~,~) app.close());
            app.text(app.Figure,'SPM  |  Electrical Machine Design Tool',[.025 .922 .95 .06],23,[.13 .35 .48]);
            app.text(app.Figure,'Analytical sizing  /  FEMM model  /  Electromagnetic analysis', ...
                [.027 .89 .9 .035],12,[.25 .28 .32]);
            app.MainTabs=uitabgroup(app.Figure,'Units','normalized','Position',[.015 .12 .97 .755]);
            inputTab=uitab(app.MainTabs,'Title','1  Sizing');
            app.ResultsTab=uitab(app.MainTabs,'Title','2  Results');
            modelTab=uitab(app.MainTabs,'Title','3  FEMM Model');
            app.ResultPlots=uitabgroup(app.ResultsTab,'Units','normalized','Position',[0 0 1 1]);
            app.text(inputTab,'Configuration',[.02 .92 .13 .045],11,[]);
            app.TopologyControl=uicontrol(inputTab,'Style','popupmenu','String',{'Inner Rotor','Outer Rotor'}, ...
                'Units','normalized','Position',[.15 .925 .15 .05], ...
                'Callback',@(~,~) app.changeTopology());
            app.text(inputTab,'Defaults loaded from the input scripts. Dimensions in mm.',[.36 .925 .6 .04],10,[.35 .35 .35]);
            titles={'Rated specifications','Mechanical geometry','Winding', ...
                'Magnetic constraints and lamination','Permanent magnets','Model generation'};
            positions={[.015 .70 .32 .20],[.015 .025 .32 .66], ...
                [.345 .59 .32 .31],[.345 .25 .32 .33],[.675 .50 .31 .40],[.675 .025 .31 .46]};
            panels=gobjects(1,6);
            for k=1:6
                panels(k)=uipanel(inputTab,'Title',titles{k},'FontWeight','bold', ...
                    'Units','normalized','Position',positions{k},'BackgroundColor',[.98 .98 .98]);
            end
            rows=spm_schema; app.Fields=cell(size(rows,1),1);
            for group=1:5
                indices=find(cell2mat(rows(:,5))==group); n=numel(indices);
                for j=1:n
                    k=indices(j); y=.96-j*.91/n; height=min(.20,.76/n);
                    app.text(panels(group),rows{k,2},[.025 y .58 height],10,[]);
                    if isempty(rows{k,6}), style='edit'; values=''; else, style='popupmenu'; values=rows{k,6}; end
                    app.Fields{k}=uicontrol(panels(group),'Style',style,'String',values, ...
                        'Units','normalized','Position',[.61 y .20 height], ...
                        'BackgroundColor','w','FontSize',10, ...
                        'TooltipString',rows{k,1},'Callback',@(~,~) app.invalidate());
                    app.text(panels(group),rows{k,3},[.82 y .175 height],9,[.4 .4 .4]);
                end
            end
            app.text(panels(6),'FEMM 4.2 - mfiles folder',[.03 .80 .90 .10],10,[]);
            app.FemmPath=uicontrol(panels(6),'Style','edit','String','C:\femm42\mfiles', ...
                'Units','normalized','Position',[.03 .68 .75 .12],'BackgroundColor','w');
            uicontrol(panels(6),'Style','pushbutton','String','...', ...
                'Units','normalized','Position',[.80 .68 .15 .12],'Callback',@(~,~) app.browseFemm());
            app.text(panels(6),'Turns per coil side',[.03 .48 .60 .12],10,[]);
            app.Turns=uicontrol(panels(6),'Style','edit','String','5','BackgroundColor','w', ...
                'Units','normalized','Position',[.66 .48 .25 .12], ...
                'Callback',@(~,~) app.invalidateModel());
            app.text(panels(6),'Periodicity factor t',[.03 .31 .60 .12],10,[]);
            app.Periodicity=uicontrol(panels(6),'Style','edit','String','auto', ...
                'Units','normalized','Position',[.66 .31 .25 .12],'BackgroundColor','w', ...
                'TooltipString','auto, or a compatible integer (1 = full motor)', ...
                'Callback',@(~,~) app.invalidateModel());
            app.text(panels(6),sprintf('Sizing generates the motor model.\nAll tests use its periodicity.\nt = auto, or 1 for a full motor.'), ...
                [.03 .015 .93 .25],10,[.3 .35 .4]);
            app.button(app.Figure,'Run sizing',[.025 .055 .16 .055],@(~,~) app.runSizing(),true);
            app.button(app.Figure,'Reset inputs',[.195 .055 .13 .055],@(~,~) app.loadDefaults(),false);
            app.AnalysisButton=app.button(app.Figure,'Open FEMM analysis',[.34 .055 .17 .055],@(~,~) app.openTests(),false);
            app.ModelButton=app.button(app.Figure,'Rebuild model',[.52 .055 .15 .055],@(~,~) app.buildModel(),false);
            app.CancelButton=app.button(app.Figure,'Cancel',[.69 .055 .12 .055],@(~,~) app.cancel(),false);
            app.button(app.Figure,'Save project',[.83 .055 .14 .055],@(~,~) app.saveProject(),false);
            app.Status=app.text(app.Figure,'Ready. Select the rotor configuration and review the inputs.',[.025 .008 .95 .033],10,[.2 .3 .4]);
            app.ModelText=uicontrol(modelTab,'Style','edit','Max',20,'Min',0,'Enable','inactive', ...
                'HorizontalAlignment','left','FontSize',12,'BackgroundColor','w', ...
                'Units','normalized','Position',[.03 .05 .94 .90], ...
                'String','The FEMM model will be generated after sizing.');
            app.loadDefaults(); app.refresh();
        end

        function loadDefaults(app)
            if app.Busy, return; end
            s=spm_backend('defaults',app.Root,app.Topology); rows=spm_schema;
            for k=1:size(rows,1)
                key=rows{k,1};
                if startsWith(key,'wdg.'), value=s.wdg.(extractAfter(key,'.')); else, value=s.(key); end
                if isempty(rows{k,6})
                    if strcmp(key,'mu0'), format='%.5g'; else, format='%.10g'; end
                    set(app.Fields{k},'String',sprintf(format,value/rows{k,4}));
                else
                    set(app.Fields{k},'Value',find(strcmp(value,rows{k,6}),1));
                end
            end
            app.invalidate();
        end
        function s=readInputs(app)
            rows=spm_schema; s=struct;
            for k=1:size(rows,1)
                key=rows{k,1};
                if isempty(rows{k,6})
                    value=str2double(strrep(get(app.Fields{k},'String'),',','.'))*rows{k,4};
                else
                    value=rows{k,6}{get(app.Fields{k},'Value')};
                    if startsWith(key,'wdg.'), value=string(value); end
                end
                if strcmp(key,'mu0'), value=4*pi*1e-7; end
                if startsWith(key,'wdg.'), s.wdg.(extractAfter(key,'.'))=value; else, s.(key)=value; end
            end
            spm_validate(s);
        end
        function runSizing(app)
            if app.Busy, return; end
            app.LastError=[];
            app.setBusy(true); cleanup=onCleanup(@() app.setBusy(false)); %#ok<NASGU>
            try
                inputs=app.readInputs(); app.State=[];
                app.report('Sizing in progress...');
                [state,figs]=spm_backend('sizing',app.Root,inputs,app.Topology,@() app.checkpoint());
                app.State=state;
                spm_mount_figures(figs,app.ResultPlots,true);
                app.MainTabs.SelectedTab=app.ResultsTab;
                app.report('Sizing complete. Generating the FEMM model...');
                app.generateModel();
                app.report('Sizing and FEMM model complete. You can open the analysis window.');
            catch err
                app.failure(err);
            end
        end
        function buildModel(app)
            if app.Busy || isempty(app.State), return; end
            app.setBusy(true); cleanup=onCleanup(@() app.setBusy(false)); %#ok<NASGU>
            try
                app.generateModel(); app.report('FEMM model rebuilt for the current sizing.');
            catch err, app.failure(err); end
        end
        function generateModel(app)
            app.State.modelReady=false; app.State.noLoad=[];
            n=str2double(get(app.Turns,'String'));
            assert(isfinite(n) && n>=1 && n==fix(n),'SPM:Turns','Enter a positive integer number of turns.');
            opts=struct('Nturns',n,'femmPath',get(app.FemmPath,'String'), ...
                'periodicity',get(app.Periodicity,'String'));
            app.State=spm_backend('model',app.Root,app.State,opts,@() app.checkpoint());
            set(app.ModelText,'String',sprintf(['Configuration: %s\nModel: %s\n\n' ...
                'Data source: current sizing\nTurns per coil side: %d\n' ...
                'Periodicity factor t = %d\nSector: %.6g deg\n\nResults folder:\n%s\n\n' ...
                'A fresh copy of the sized model is used for each analysis.\n' ...
                'Load and Curr2Flux run NoLoad automatically when required.'], ...
                app.State.topology,app.State.modelFile,n,app.State.t,360/app.State.t,app.State.folder));
        end
        function openTests(app)
            if isempty(app.State) || app.Busy, return; end
            if ~isempty(app.TestFigure) && isgraphics(app.TestFigure)
                figure(app.TestFigure); app.refresh(); return;
            end
            app.TestFigure=figure('Name','SPM | Sized Motor Analysis', ...
                'NumberTitle','off','MenuBar','none','ToolBar','none','Color',[.96 .97 .98], ...
                'Position',[65 60 1370 830],'CloseRequestFcn',@(~,~) app.closeTests());
            app.text(app.TestFigure,'FEMM analysis  |  Sized motor',[.02 .92 .96 .06],22,[.13 .35 .48]);
            app.text(app.TestFigure,sprintf('%s  |  %d slots  |  %d poles  |  t = %d  |  sector = %.6g deg', ...
                app.State.topology,app.State.inputs.Qs,2*app.State.inputs.p,app.State.t,360/app.State.t), ...
                [.022 .89 .95 .03],10,[.3 .35 .4]);
            panel=uipanel(app.TestFigure,'Title','Test settings','Units','normalized', ...
                'Position',[.015 .12 .255 .76],'BackgroundColor',[.98 .98 .98]);
            app.TestKind=uicontrol(panel,'Style','popupmenu','String',{'NoLoad','Load','Curr2Flux'}, ...
                'Tag','TestKind', ...
                'Units','normalized','Position',[.05 .92 .90 .045], ...
                'Callback',@(~,~) app.refresh());
            specs={
                'nnom','Speed','rpm',2000;
                'dtheta','Max. mechanical step','deg',2;
                'Id','d-axis current','A pk',0;
                'Iq','q-axis current','A pk',50;
                'Imax','Maximum current','A pk',400;
                'Nidiq','Grid points per axis','-',7;
                'Rs','Phase resistance','ohm',.01;
                'V_max','L-L voltage limit','V pk',400;
                'n_max','Maximum speed','rpm',10000};
            for k=1:size(specs,1)
                y=.87-k*.065;
                app.text(panel,specs{k,2},[.035 y .56 .045],10,[]);
                app.TestFields.(specs{k,1})=uicontrol(panel,'Style','edit', ...
                    'String',num2str(specs{k,4}),'BackgroundColor','w', ...
                    'Units','normalized','Position',[.61 y .22 .045]);
                app.text(panel,specs{k,3},[.84 y .15 .045],9,[.4 .4 .4]);
            end
            app.text(panel,sprintf('Load and Curr2Flux require NoLoad.\nThe preliminary test is automatic.\n\nThe actual step is adjusted to\ncomplete the simulated period.'), ...
                [.035 .06 .93 .17],10,[.35 .35 .35]);
            app.TestPlots=uitabgroup(app.TestFigure,'Units','normalized','Position',[.285 .12 .70 .76]);
            app.TestRun=app.button(app.TestFigure,'Run test',[.025 .055 .16 .05],@(~,~) app.runTest(),true);
            cancelButton=app.button(app.TestFigure,'Cancel',[.195 .055 .13 .05],@(~,~) app.cancel(),false);
            set(cancelButton,'Enable','off');
            app.TestStatus=app.text(app.TestFigure,'Ready.',[.025 .005 .95 .035],10,[.2 .3 .4]);
            app.refresh();
        end
        function runTest(app)
            if app.Busy || isempty(app.State) || ~app.State.modelReady, return; end
            app.LastError=[];
            app.setBusy(true); cleanup=onCleanup(@() app.setBusy(false)); %#ok<NASGU>
            try
                o=struct; keys=fieldnames(app.TestFields);
                for k=1:numel(keys)
                    o.(keys{k})=str2double(strrep(get(app.TestFields.(keys{k}),'String'),',','.'));
                    assert(isfinite(o.(keys{k})),'SPM:Test','Non-numeric parameter: %s.',keys{k});
                end
                kinds=get(app.TestKind,'String'); kind=kinds{get(app.TestKind,'Value')};
                app.report([kind ' running on the sized motor model...']);
                [state,~,figs]=spm_backend('test',app.Root,app.State,kind,o,@() app.checkpoint());
                app.State=state; spm_mount_figures(figs,app.TestPlots,true);
                app.report([kind ' complete. Results saved in ' state.folder]);
            catch err, app.failure(err); end
        end
        function checkpoint(app)
            drawnow limitrate;
            if app.Cancelled || app.Closing, error('SPM:Cancelled','Operation cancelled.'); end
        end
        function cancel(app)
            if app.Busy, app.Cancelled=true; app.report('Cancellation requested; waiting for the current FEMM solution to finish.'); end
        end
        function saveProject(app)
            if isempty(app.State), return; end
            [file,folder]=uiputfile('*.mat','Save project','SPM_project.mat');
            if isequal(file,0), return; end
            state=app.State; save(fullfile(folder,file),'state');
            app.report('Project saved. Results and model are in the indicated GUI_runs folder.');
        end
        function close(app)
            if app.Busy, app.Closing=true; app.cancel(); return; end
            app.closeTests(); if isgraphics(app.Figure), delete(app.Figure); end
        end
    end
    methods (Access=private)
        function changeTopology(app)
            names={'InnerRotor','OuterRotor'};
            app.Topology=names{get(app.TopologyControl,'Value')}; app.loadDefaults();
        end
        function invalidate(app)
            app.State=[];
            if ~isempty(app.ModelText) && isgraphics(app.ModelText)
                set(app.ModelText,'String','Inputs changed: run sizing again to generate the current motor model.');
            end
            app.report('Inputs updated. Run sizing to generate the motor.'); app.refresh();
        end
        function invalidateModel(app)
            if ~isempty(app.State), app.State.modelReady=false; app.State.noLoad=[]; end
            app.report('Model inputs updated: rebuild the FEMM model.'); app.refresh();
        end
        function browseFemm(app)
            folder=uigetdir(get(app.FemmPath,'String'),'FEMM mfiles folder');
            if ~isequal(folder,0), set(app.FemmPath,'String',folder); end
        end
        function setBusy(app,value)
            if ~isgraphics(app.Figure), return; end
            app.Busy=value;
            if value, app.Cancelled=false; end
            figures=app.Figure;
            if ~isempty(app.TestFigure) && isgraphics(app.TestFigure), figures(end+1)=app.TestFigure; end
            for f=figures
                controls=findall(f,'Type','uicontrol');
                for k=1:numel(controls)
                    if strcmp(get(controls(k),'Style'),'text'), continue; end
                    if strcmp(get(controls(k),'String'),'Cancel')
                        set(controls(k),'Enable',app.onoff(value));
                    else
                        set(controls(k),'Enable',app.onoff(~value));
                    end
                end
            end
            if ~value && app.Closing, app.close(); return; end
            app.refresh(); drawnow;
        end
        function refresh(app)
            hasState=~isempty(app.State); ready=hasState && app.State.modelReady;
            set(app.AnalysisButton,'Enable',app.onoff(hasState && ~app.Busy));
            set(app.ModelButton,'Enable',app.onoff(hasState && ~app.Busy));
            rows=spm_schema; idx=find(strcmp(rows(:,1),'mu0'));
            set(app.Fields{idx},'Enable','inactive');
            set(app.ModelText,'Enable','inactive');
            set(app.CancelButton,'Enable',app.onoff(app.Busy));
            if ~isempty(app.TestFigure) && isgraphics(app.TestFigure)
                set(app.TestRun,'Enable',app.onoff(ready && ~app.Busy));
                keys=fieldnames(app.TestFields); selected=get(app.TestKind,'Value');
                for k=1:numel(keys)
                    relevant=any(strcmp(keys{k},{'nnom','dtheta'})) || ...
                        (selected==2 && any(strcmp(keys{k},{'Id','Iq'}))) || ...
                        (selected==3 && any(strcmp(keys{k},{'Imax','Nidiq','Rs','V_max','n_max'})));
                    set(app.TestFields.(keys{k}),'Enable',app.onoff(relevant && ~app.Busy));
                end
                if ~ready && ~app.Busy, set(app.TestStatus,'String','Run sizing and generate the model before starting a test.'); end
            end
        end
        function report(app,message)
            if isgraphics(app.Status), set(app.Status,'String',message); end
            if ~isempty(app.TestStatus) && isgraphics(app.TestStatus), set(app.TestStatus,'String',message); end
            drawnow limitrate;
        end
        function failure(app,err)
            app.LastError=err;
            app.report(err.message);
            if ~strcmp(err.identifier,'SPM:Cancelled')
                fprintf(2,'%s\n',getReport(err,'extended','hyperlinks','off'));
                errordlg(err.message,'SPM - Operation incomplete','non-modal');
            end
        end
        function closeTests(app)
            if app.Busy, app.cancel(); return; end
            if ~isempty(app.TestFigure) && isgraphics(app.TestFigure), delete(app.TestFigure); end
            app.TestFigure=[]; app.TestFields=struct;
        end
    end
    methods (Static,Access=private)
        function h=text(parent,label,position,size,color)
            if isempty(color), color=[.12 .14 .17]; end
            if isprop(parent,'BackgroundColor'), background=get(parent,'BackgroundColor');
            else, background=get(parent,'Color'); end
            h=uicontrol(parent,'Style','text','String',label,'Units','normalized', ...
                'Position',position,'FontSize',size,'ForegroundColor',color, ...
                'BackgroundColor',background,'HorizontalAlignment','left');
        end
        function h=button(parent,label,position,callback,primary)
            h=uicontrol(parent,'Style','pushbutton','String',label,'Units','normalized', ...
                'Position',position,'Callback',callback,'FontSize',11);
            if primary, set(h,'BackgroundColor',[.13 .35 .48],'ForegroundColor','w','FontWeight','bold'); end
        end
        function value=onoff(condition)
            if condition, value='on'; else, value='off'; end
        end
    end
end
