function model_screenshots(cikis)
% MODEL_SCREENSHOTS  Top-level diagrams of the Simulink / Simscape models for the README:
%   assets/arm_model__top.png, sm_arm_model__top.png, sm_motor_model__top.png, mb_arm_model__top.png
% Rebuild the models first if their builder scripts changed (simulation/simulink/*_build.m).
% (Recovered from the removed rapor/betikler/slx_detay.m; only the screenshot part is kept.)
kok = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'simulink');
if nargin < 1, cikis = fullfile(fileparts(fileparts(kok)), 'assets'); end
addpath(fileparts(kok), kok);
mdls = {'arm_model', 'sm_arm_model', 'sm_motor_model', 'mb_arm_model'};
for k = 1:numel(mdls)
    m = mdls{k};
    load_system(fullfile(kok, [m '.slx']));
    print(['-s' m], '-dpng', '-r200', fullfile(cikis, [m '__top.png']));
    close_system(m, 0);
    fprintf('%s__top.png\n', m);
end
end
