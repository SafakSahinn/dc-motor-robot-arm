function ident_figure(cikis)
% IDENT_FIGURE  README figure of the gear-stiffness identification run in the twin (assets/D3_Ks.png):
% arm sweep 90° ± 70°, measured gear deflection, deflection versus torque. Reads the firmware log
% recorded by simulation/simulink/ident_Ks.m (ident_Ks_record.mat, realistic sensor level).
% (Recovered from the removed rapor/betikler/tanilama_sekil.m, D3 panel only.)
kok = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'simulink');
if nargin < 1, cikis = fullfile(fileparts(fileparts(kok)), 'assets'); end
set(groot, 'defaultAxesFontSize', 10, 'defaultLineLineWidth', 1.1, 'defaultFigureColor', 'w');
d = @(x) rad2deg(x);
L = load(fullfile(kok, 'ident_Ks_record.mat'));  R = L.R;
k = find(strcmp({R.duz}, 'gercekci'), 1);  K = R(k).K;  S = R(k).S;   % 'gercekci' = realistic level
f = figure('Position', [0 0 1100 340]);
subplot(1,3,1); plot(K.t, d(K.thL)); grid on; xlabel('t [s]'); ylabel('\theta_L [°]'); title('Arm angle (AS5600 log)');
dm = d(K.phi - K.thL);
subplot(1,3,2); plot(K.t, dm); grid on; xlabel('t [s]'); ylabel('\delta_m = \phi - \theta_L [°]'); title('Measured gear deflection');
subplot(1,3,3); sel = K.t > 1; plot(S.Km*K.i(sel), dm(sel), '.', 'MarkerSize', 2); grid on;
xlabel('K_m i [N·m]'); ylabel('\delta_m [°]'); title('Deflection vs. torque (raw)');
exportgraphics(f, fullfile(cikis, 'D3_Ks.png'), 'Resolution', 200);
close(f);
end
