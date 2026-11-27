function preview_spm(root,destination)
% Exercise sizing callback and mount the original geometry/table figures.
if nargin<1, root=fileparts(fileparts(mfilename('fullpath'))); end
if nargin<2, destination=fileparts(root); end
addpath(fullfile(root,'gui'));
app=SPMTeachingApp(root);
drawnow; pause(.5);
imwrite(getframe(app.Figure).cdata,fullfile(destination,'SPM-GUI-input.png'));
app.runSizing();
assert(isempty(app.LastError),'GUI sizing callback failed.');
assert(~isempty(app.State) && app.State.modelReady,'GUI sizing/model callback did not complete.');
drawnow; pause(.5);
imwrite(getframe(app.Figure).cdata,fullfile(destination,'SPM-GUI-results.png'));
app.openTests(); drawnow; pause(.5);
imwrite(getframe(app.TestFigure).cdata,fullfile(destination,'SPM-GUI-analysis.png'));
app.close();
fprintf('GUI CALLBACK AND FIGURE MOUNT PASSED\n');
end
