function app = startSPMGUI
% STARTSPMGUI Open the teaching SPM sizing and FEMM analysis interface.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'gui'));
app = SPMTeachingApp(root);
end
