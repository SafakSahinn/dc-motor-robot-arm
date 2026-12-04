function S = presentation_demo
% PRESENTATION_DEMO  Danışman sunumu için tek komutluk gösterim (11 Kasım 2026).
% S = presentation_demo da çağrılabilir: S benzetim çıktılarını taşır (presentation_animation.m kullanır).
% face_estimator_as5600.m'nin gerçekçi koşusu (AS5600 motor milinde, 1 kHz, 0,4 ms gecikme,
% veri sayfası gürültüsü, sürtünmeli ikiz): 42 senaryo, iki yöntem:
%   edilgen      : motor durunca yüz = sign(u)  ("akımın işaretine bak", basit yöntem)
%   olay+yoklama : tork gözlemcisi çarpmayı yakalar + küçük tork itişiyle yoklama (katkı)
% Komut penceresine H7 sayısını yazar (edilgen 20/42 civarı, kestirici 42/42) ve üç bozucu
% türünden (yok / darbe / yanlış başlangıç yüzü) edilgenin kaybettiği birer senaryoyu çizer.
% Kol açısı yalnız hakem (gerçek yüz = ikizin boşluk içi konumu); kontrolcü kolu görmez.
% Sonuçlar kayıt etmez; arm_sim.m'ye dokunmaz.
kok = fileparts(fileparts(mfilename('fullpath')));
addpath(kok);
p0 = setup_options('D');  wa = sqrt(p0.Ks/p0.JL);
p0.kontrol = 'PPI';  p0.KV = wa*(p0.JM+p0.JL);  p0.KI = 0.05*wa*p0.KV;
p0.Pkaynak = 'motor';  p0.Tan = p0.T;  p0.dec = 10;
p0.qM = 2*pi/(4096*30);
p0.Fc = 0.04;  p0.Fs = 0.06;
p0.Ts = 1e-3;  p0.gM = 4e-4;  p0.nM = deg2rad(0.043)/p0.N;
p0.Nper = 10;  p0.yuzN = 20;
kpv = 0.50^2*p0.Ks/p0.KV;  eps_ = 0.5;  tD = 3;

istek = [179 179.25 179.75 180 180.25 180.75 181];
[I, Y, B] = ndgrid(istek, [1 -1], 1:3);
I = I(:)';  Y = Y(:)';  B = B(:)';
hedef = I;  kay = abs(I - 180) < eps_;
hedef(kay) = 180 - eps_*Y(kay);
s0 = sign(sind(hedef));
yuz0 = s0;  yuz0(B == 3) = -s0(B == 3);
dA = 0.05*sign(180 - hedef).*(B == 2);
n = numel(hedef);  ac = hedef;

yt = {'edilgen', 'olay+yoklama'};
ad = {'Basit yöntem (akımın işareti)', 'Yüz kestirici (olay + yoklama)'};
adEn = {'Simple rule (current sign)', 'Face estimator (event + probing)'};   % figure labels
O = cell(1, 2);  H7 = false(2, n);  E = zeros(2, n);
fprintf('\n=== Yüz kestirici gösterimi: 42 senaryo, AS5600 + 1 kHz + gecikme + gürültü, sürtünmeli ikiz\n');
for m = 1:2
    p = p0;
    p.adim = 1.1*Y;  p.dA = dA;  p.df = 25;  p.dT0 = tD;  p.dT = tD + 0.02;
    p.yuzKes = yt{m};  p.yuz0 = yuz0;
    if m == 2, p.yokOrta = 0.6;  p.vDurF = 10; end
    tic;  o = arm_sim(p, ac, kpv*ones(1,n));  sure = toc;
    sap = rad2deg(o.th) - ac;  son = o.t > o.t(end)-1;
    gy = sign(o.delta).*(abs(o.delta) >= p0.r);
    yuzS = sign(sum(gy(son,:), 1));
    e = mean(sap(son,:), 1);  emax = max(abs(sap(son,:)), [], 1);
    H7(m,:) = abs(e) <= 0.5 & emax <= 1 & yuzS == s0;
    E(m,:) = e;  O{m} = o;
    fprintf('  %-32s : %2d / %d senaryo geçti   (en kötü kalıcı hata %.2f°, %.0f s)\n', ...
        ad{m}, nnz(H7(m,:)), n, max(abs(e)), sure);
end
fprintf('  Ölçüt (H7): son 1 s ortalama |hata| <= 0,5°, en büyük <= 1°, kol doğru yüzde.\n');

% Edilgenin kaybettiği, kestiricinin geçtiği senaryolardan her bozucu türüne bir tane
bozAd = {'no disturbance', 'arm impulse at t = 3 s', 'wrong initial face'};
sec = [];
for b = 1:3
    j = find(~H7(1,:) & H7(2,:) & B == b, 1);
    if isempty(j), j = find(B == b, 1); end
    sec(end+1) = j; %#ok<AGROW>
end

f = figure('Name', 'Face estimator: around 180°', 'Color', 'w', 'Position', [60 60 1250 780]);
tl = tiledlayout(f, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, sprintf('Around 180°, realistic sensors: simple rule %d/42, face estimator %d/42', ...
    nnz(H7(1,:)), nnz(H7(2,:))), 'FontWeight', 'bold');
renk = [0.80 0.25 0.20; 0.15 0.40 0.75];
for k = 1:3
    j = sec(k);
    yon = 'from below';  if Y(j) < 0, yon = 'from above'; end
    ax = nexttile(tl, k);  hold(ax, 'on');  grid(ax, 'on');
    for m = 1:2
        o = O{m};
        plot(ax, o.t, rad2deg(o.th(:,j)) - ac(j), 'Color', renk(m,:), 'LineWidth', 1.4);
    end
    yline(ax, [-0.5 0.5], 'k:');  yline(ax, 0, 'k-');
    ylabel(ax, 'arm angle - target [°]');
    title(ax, sprintf('setpoint %.2f° (%s), %s', I(j), yon, bozAd{B(j)}), 'FontWeight', 'normal');
    if k == 1, legend(ax, adEn, 'Location', 'best'); end
    xlim(ax, [0 o.t(end)]);

    ax = nexttile(tl, k + 3);  hold(ax, 'on');  grid(ax, 'on');
    o = O{2};
    gy = sign(o.delta(:,j)).*(abs(o.delta(:,j)) >= p0.r);
    stairs(ax, o.t, gy, 'Color', [0.45 0.45 0.45], 'LineWidth', 2.2);
    stairs(ax, o.t, o.shat(:,j), 'Color', renk(2,:), 'LineWidth', 1.2);
    yline(ax, s0(j), 'g--', 'true face', 'LabelHorizontalAlignment', 'left');
    ylim(ax, [-1.4 1.4]);  yticks(ax, [-1 0 1]);  yticklabels(ax, {'− face', 'in backlash', '+ face'});
    xlabel(ax, 't [s]');  xlim(ax, [0 o.t(end)]);
    if k == 1, legend(ax, {'true contact (arm sensor, referee only)', 'estimator output'}, 'Location', 'best'); end
    title(ax, sprintf('steady-state error: simple %.2f°, estimator %.2f°', E(1,j), E(2,j)), 'FontWeight', 'normal');
end
if nargout > 0
    S = struct('O', {O}, 'ac', ac, 'istek', I, 'Y', Y, 'B', B, 's0', s0, 'H7', H7, 'E', E, ...
               'sec', sec, 'ad', {ad}, 'adEn', {adEn}, 'r', p0.r, 'sekil', f);
end
end
