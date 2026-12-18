function preview_analysis(root,sessionFile,destination)
% Exercise a real Load GUI callback using an already computed NoLoad.
if nargin<1, root=fileparts(fileparts(mfilename('fullpath'))); end
if nargin<3, destination=fileparts(root); end
addpath(fullfile(root,'gui'));
saved=load(sessionFile,'state'); app=SPMTeachingApp(root); app.State=saved.state;
app.openTests();
set(findall(app.TestFigure,'Tag','TestKind'),'Value',2);
set(app.TestFields.dtheta,'String',num2str(app.State.noLoadOptions(2)));
app.runTest();
assert(isempty(app.LastError),'GUI Load callback failed.');
drawnow; pause(.5);
assert(numel(findall(app.TestFigure,'Type','uitab'))==2,'Expected two embedded Load plots.');
imwrite(getframe(app.TestFigure).cdata,fullfile(destination,'SPM-GUI-analysis.png'));
app.close();
fprintf('GUI LOAD CALLBACK AND FIGURE MOUNT PASSED\n');
end
