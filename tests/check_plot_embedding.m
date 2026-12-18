function check_plot_embedding(root,sessionFolder,destination)
% Recreate every original test plot from real saved data without re-solving.
if nargin<3, destination=fileparts(root); end
addpath(fullfile(root,'gui'));
visible=get(groot,'DefaultFigureVisible');
cleanup=onCleanup(@() set(groot,'DefaultFigureVisible',visible)); %#ok<NASGU>
set(groot,'DefaultFigureVisible','off');
host=figure('Name','SPM plot verification','Position',[50 70 1320 800]);
group=uitabgroup(host,'Units','normalized','Position',[0 0 1 1]);
for kind={'NoLoad','Load','Curr2Flux'}
    data=load(fullfile(sessionFolder,[kind{1} '_results.mat']),'result');
    source=fileread(fullfile(sessionFolder,['runtime_' kind{1} '.m']));
    sections=strsplit(source,'%% Plots'); code=sections{end};
    sections=strsplit(code,'%% Saving'); code=sections{1};
    before=findall(groot,'Type','figure');
    spm_eval(code,data.result);
    figures=setdiff(findall(groot,'Type','figure'),before,'stable');
    spm_mount_figures(flipud(figures(:)),group,false);
end
assert(numel(group.Children)==9,'Expected all nine original test figures.');
assert(numel(findall(group,'Type','axes'))==9,'Expected nine embedded axes.');
drawnow;
set(host,'Visible','on');
tab=findall(group,'Type','uitab','Title','Current trajectory');
group.SelectedTab=tab; drawnow; pause(.5);
imwrite(getframe(host).cdata,fullfile(destination,'SPM-GUI-current-trajectory.png'));
delete(host);
fprintf('ALL ORIGINAL TEST PLOTS EMBEDDED SUCCESSFULLY\n');
end
