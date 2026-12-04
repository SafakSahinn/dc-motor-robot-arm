function overlay_data(cikis)
% OVERLAY_DATA  Reference cells 5 and 1 (ideal sensors): arm_sim (reference.mat), arm_model.slx and
% sm_arm_model.slx on top of each other. Writes cell5.csv and cell1.csv (t, script, Simulink, Simscape)
% to cikis (default: this folder). Then run:  python overlay_plot.py  ->  assets/overlay.png
% (Recovered from the removed rapor/betikler/ust_uste.m.)
here = fileparts(mfilename('fullpath'));
if nargin < 1, cikis = here; end
kok = fullfile(fileparts(here), 'simulink');
addpath(fileparts(kok), kok);
L = load(fullfile(kok, 'reference.mat'));  R = L.R;
mdls = {'arm_model', 'sm_arm_model'};
for m = 1:2, load_system(fullfile(kok, [mdls{m} '.slx'])); end
for k = [5 1]
    h = R.hucre(k);  ref = R.kos(k);
    q = R.p;  q.adim = h.bas;
    if ~isempty(h.Tmax), q.Tmax = h.Tmax; end
    if h.dA > 0, q.dA = h.dA;  q.df = 6.31;  q.dT = 1; end
    S = sim_param(q, h.ac, ref.kp);
    M = [];
    for m = 1:2
        in = Simulink.SimulationInput(mdls{m});
        in = in.setVariable('S', S).setVariable('Ts', q.Ts).setVariable('dt', q.dt) ...
               .setVariable('T', q.T).setVariable('dec', q.dec);
        if m == 2, in = in.setVariable('gecis', 1e-6); end
        o = sim(in);
        xs = o.yout{1}.Values;  ts = xs.Time;  X = squeeze(xs.Data);
        if size(X,1) == 4 && size(X,2) ~= 4, X = X'; end
        sec = ts > 0.5*q.dt*q.dec;
        th = rad2deg(X(sec, 3));
        if isempty(M), M = [ref.t(:), rad2deg(ref.th(:))]; end
        nn = min(size(M,1), numel(th));
        M = M(1:nn, :);  M(:, end+1) = th(1:nn); %#ok<AGROW>
    end
    writematrix(M, fullfile(cikis, sprintf('cell%d.csv', k)));
    fprintf('cell %d: %d rows, max|script-slx| %.2e, max|script-ssc| %.2e\n', k, size(M,1), ...
        max(abs(M(:,2)-M(:,3))), max(abs(M(:,2)-M(:,4))));
end
for m = 1:2, close_system(mdls{m}, 0); end
end
