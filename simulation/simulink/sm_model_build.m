function sm_model_build(ad, motor, onyuk)
% SM_MODEL_BUILD  Kolun mekaniğini Simscape fiziksel bloklarıyla kurar (arm_model'den bağımsız çapraz kontrol).
%
% Fiziksel ağ (Simscape, mekanik dönel alan):
%   motor:  Inertia JM + Rotational Damper bM (zemine) + Ideal Torque Source (tm)
%   dişli:  Rotational Hard Stop, R = motor, C = kol; sınırlar +-r, sertlik Ks, sönüm cs,
%           'smooth' model (geçiş bölgesi 'gecis' rad, sıfıra giderken arm_sim'in temas yasası)
%   kol:    Inertia JL + Rotational Damper bL (zemine) + Ideal Torque Source (ta)
%   ölçüm:  iki Ideal Rotational Motion Sensor (mutlak açı + hız)
% Simulink tarafı: block_discrete (sensör + kontrolcü, arm_model ile aynı hesap, durumlar Unit Delay'de),
%                  block_load (sürtünme, yerçekimi, bozucu).
% Çözücü: global ode4, adım dt (arm_model ile aynı). Çalışma alanında S, Ts, dt, T, dec, gecis gerekir.
%
% motor = 'ideal'    (varsayılan) motor = ideal tork kaynağı (arm_sim ile aynı varsayım)
% motor = 'elektrik' Simscape Electrical DC Motor (Ra, La, Km; kol tarafına indirgenmiş eşdeğer) +
%                    kontrollü gerilim kaynağı (DRV8874 ortalama modeli) + akım sensörü (IPROPI);
%                    tork komutu -> gerilim çevrimi block_driver'da (S.mot = 1, 2, 3), örnekleme Tsur.
%                    Ek çıkışlar: 3 = akım i [A], 4 = gerilim V [V]. Ek değişken: Tsur.
% onyuk = true (varsayılan false; B2): makas dişlinin yaylı yarısı. yuk bloğu block_load_preload.m olur:
%   B kolunun torku max(taup + Kp(r - δ), 0) kola eksi, motora artı (mevcut tork kaynaklarıyla), A teması
%   ve -r dayanağı ağdaki Hard Stop'ta. Sürtünme bedeli sim_param'da S.Fc, S.Fs'ye eklenir.
%   (Simscape Rotational Spring yerine tork yazımı: denklem arm_sim'le aynı, ön yük ve B'nin pinyondan
%   ayrılması max(., 0) ile birebir.)
if nargin < 1, ad = 'sm_arm_model'; end
if nargin < 2, motor = 'ideal'; end
if nargin < 3, onyuk = false; end
elk = strcmp(motor, 'elektrik');
kok = fileparts(mfilename('fullpath'));
if bdIsLoaded(ad), close_system(ad, 0); end
new_system(ad);  load_system(ad);
load_system('fl_lib');  load_system('nesl_utility');  if elk, load_system('ee_lib'); end
fm = 'fl_lib/Mechanical/';

% --- fiziksel bloklar ---
ekle(ad, 'nesl_utility/Solver Configuration', 'solver', [40 420]);
ekle(ad, [fm 'Rotational Elements/Mechanical Rotational Reference'], 'ground', [300 520]);
ekle(ad, [fm 'Rotational Elements/Inertia'], 'JM', [260 300], 'inertia', 'S.JM', 'w_specify', 'on', 'w', 'S.x0(2)');
ekle(ad, [fm 'Rotational Elements/Inertia'], 'JL', [620 300], 'inertia', 'S.JL', 'w_specify', 'on', 'w', 'S.x0(4)');
ekle(ad, [fm 'Rotational Elements/Rotational Damper'], 'bM', [200 420], 'D', 'S.bM');
ekle(ad, [fm 'Rotational Elements/Rotational Damper'], 'bL', [680 420], 'D', 'S.bL');
% Simscape ağı göreli 0'dan başlar (sensörler S.x0'ı ofset olarak ekler); Hard Stop sınırları ağın göreli
% açısına göredir. Başlangıçta dişli boşluğun ortasında değilse (δ0 = phi0 - th0 ≠ 0) sınırlar δ0 kadar
% kaydırılır, yoksa temas noktaları ±r yerine ±r - δ0'a düşer. δ0 = 0 (varsayılan) için değişiklik yok.
ekle(ad, [fm 'Rotational Elements/Rotational Hard Stop'], 'gear', [440 300], ...
     'upper_bnd', 'S.r - (S.x0(1) - S.x0(3))', 'lower_bnd', '-S.r - (S.x0(1) - S.x0(3))', ...
     'model', 'simscape.enum.hardstop.smooth', ...
     'stiff_up', 'S.Ks', 'stiff_low', 'S.Ks', 'D_up', 'S.cs', 'D_low', 'S.cs', 'transition', 'gecis');
ekle(ad, [fm 'Mechanical Sources/Ideal Torque Source'], 'torque_m', [260 180]);
ekle(ad, [fm 'Mechanical Sources/Ideal Torque Source'], 'torque_L', [620 180]);
ekle(ad, [fm 'Mechanical Sensors/Ideal Rotational Motion Sensor'], 'sensor_m', [340 420], ...
     'reference', 'foundation.enum.MeasurementReference.absolute', 'acceleration_port', 'false', ...
     'velocity_port', 'true', 'position_port', 'true', 'offset', 'S.x0(1)');
ekle(ad, [fm 'Mechanical Sensors/Ideal Rotational Motion Sensor'], 'sensor_L', [560 420], ...
     'reference', 'foundation.enum.MeasurementReference.absolute', 'acceleration_port', 'false', ...
     'velocity_port', 'true', 'position_port', 'true', 'offset', 'S.x0(3)');
ekle(ad, 'nesl_utility/Simulink-PS Converter', 'sps_m', [180 120], 'Unit', 'N*m');
ekle(ad, 'nesl_utility/Simulink-PS Converter', 'sps_L', [540 120], 'Unit', 'N*m');
c = {'phi','rad'; 'dphi','rad/s'; 'th','rad'; 'dth','rad/s'};
for i = 1:4
    ekle(ad, 'nesl_utility/PS-Simulink Converter', ['ps_' c{i,1}], [820 80+60*i], 'Unit', c{i,2});
end

% --- Simulink blokları ---
add_block('simulink/Signal Routing/Mux', [ad '/mux'], 'Inputs', '4', 'Position', [920 120 925 340]);
add_block('simulink/Sources/Clock', [ad '/clock'], 'Position', [960 20 990 50]);
add_block('simulink/User-Defined Functions/MATLAB Function', [ad '/load'], 'Position', [1040 40 1140 120]);
add_block('simulink/User-Defined Functions/MATLAB Function', [ad '/controller'], 'Position', [1200 220 1300 280]);
add_block('simulink/Discrete/Unit Delay', [ad '/state'], 'Position', [1200 320 1240 360], ...
          'InitialCondition', 'S.st0', 'SampleTime', 'Ts');
add_block('simulink/Sinks/Out1', [ad '/x_out'], 'Position', [1000 360 1030 380], 'Port', '1');
add_block('simulink/Sinks/Out1', [ad '/u_out'], 'Position', [1360 240 1390 260], 'Port', '2');
if onyuk, yukDosya = 'block_load_preload.m'; else, yukDosya = 'block_load.m'; end
kod_yaz([ad '/load'],       fullfile(kok, yukDosya),           '');
kod_yaz([ad '/controller'], fullfile(kok, 'block_discrete.m'),     'Ts');   % sensör + kontrolcü, durumlar Unit Delay'de

% --- fiziksel bağlantılar ---
fb(ad, 'solver', 'R1', 'ground', 'L1');
fb(ad, 'JM', 'L1', 'gear', 'L1');            % hard stop R = motor
fb(ad, 'gear', 'R1', 'JL', 'L1');            % hard stop C = kol
fb(ad, 'bM', 'L1', 'JM', 'L1');   fb(ad, 'bM', 'R1', 'ground', 'L1');
fb(ad, 'bL', 'L1', 'JL', 'L1');   fb(ad, 'bL', 'R1', 'ground', 'L1');
% Ideal Torque Source: L1, R2 mekanik düğümler, R1 = S (giriş); L1 gövdeye, R2 zemine (pozitif S gövdeyi hızlandırır)
fb(ad, 'torque_m', 'L1', 'JM', 'L1');  fb(ad, 'torque_m', 'R2', 'ground', 'L1');
fb(ad, 'torque_L', 'L1', 'JL', 'L1');  fb(ad, 'torque_L', 'R2', 'ground', 'L1');
fb(ad, 'sps_m', 'R1', 'torque_m', 'R1');  fb(ad, 'sps_L', 'R1', 'torque_L', 'R1');
% Motion sensor (mutlak): L1 = R (gövde), R1 = W (hız), R2 = A (açı)
fb(ad, 'sensor_m', 'L1', 'JM', 'L1');  fb(ad, 'sensor_L', 'L1', 'JL', 'L1');
fb(ad, 'sensor_m', 'R2', 'ps_phi', 'L1');  fb(ad, 'sensor_m', 'R1', 'ps_dphi', 'L1');
fb(ad, 'sensor_L', 'R2', 'ps_th', 'L1');   fb(ad, 'sensor_L', 'R1', 'ps_dth', 'L1');

% --- sinyal bağlantıları ---
for i = 1:4, add_line(ad, ['ps_' c{i,1} '/1'], sprintf('mux/%d', i), 'autorouting', 'on'); end
add_line(ad, 'mux/1', 'load/1', 'autorouting', 'on');
if elk   % motor torku elektrik ağından gelir; tork_m yalnız Stribeck sürtünmesini taşır (yuk'a u = 0)
    add_block('simulink/Sources/Constant', [ad '/zero'], 'Value', '0', 'Position', [960 70 990 90]);
    add_line(ad, 'zero/1', 'load/2', 'autorouting', 'on');
else
    add_line(ad, 'controller/1', 'load/2', 'autorouting', 'on');
    add_block('simulink/Sinks/Terminator', [ad '/v_unused'], 'Position', [1340 300 1360 320]);
    add_line(ad, 'controller/3', 'v_unused/1', 'autorouting', 'on');
end
add_line(ad, 'clock/1', 'load/3', 'autorouting', 'on');
add_line(ad, 'load/1', 'sps_m/1', 'autorouting', 'on');
add_line(ad, 'load/2', 'sps_L/1', 'autorouting', 'on');
add_line(ad, 'mux/1', 'controller/1', 'autorouting', 'on');
add_line(ad, 'state/1', 'controller/2', 'autorouting', 'on');
add_line(ad, 'clock/1', 'controller/3', 'autorouting', 'on');     % deney kaynağının zamanı
add_line(ad, 'controller/2', 'state/1', 'autorouting', 'on');
add_line(ad, 'mux/1', 'x_out/1', 'autorouting', 'on');
add_line(ad, 'controller/1', 'u_out/1', 'autorouting', 'on');

if elk
    elektrik_ekle(ad, kok);
else   % firmware ölçüm kaydı [th_L; phi; v; u] (Ts)
    add_block('simulink/Sinks/Out1', [ad '/meas_out'], 'Position', [1360 300 1390 320], 'Port', '3');
    add_line(ad, 'controller/4', 'meas_out/1', 'autorouting', 'on');
end

set_param(ad, 'SolverType', 'Fixed-step', 'Solver', 'ode4', 'FixedStep', 'dt', ...
          'StopTime', 'T', 'SaveOutput', 'on', 'OutputSaveName', 'yout', ...
          'SaveFormat', 'Dataset', 'Decimation', 'dec', 'SaveTime', 'off', ...
          'ReturnWorkspaceOutputs', 'on', 'SaveState', 'off', 'SignalLogging', 'off', ...
          'AlgebraicLoopMsg', 'none');   % Hard Stop'un yapısal döngüsü; gerçek bağımlılık yok
save_system(ad, fullfile(kok, [ad '.slx']));
close_system(ad, 0);
fprintf('%s.slx kuruldu\n', ad);
end

function elektrik_ekle(ad, kok)
% DC motor + DRV8874 (ortalama) + akım ölçümü + firmware'in tork -> gerilim çevrimi.
ekle(ad, 'ee_lib/Electromechanical/Brushed Motors/DC Motor', 'motor', [120 300], ...
     'field_option', 'ee.enum.field_option.pm', 'parameterization', 'ee.enum.dcparam_option.circuit_param', ...
     'Ra', 'S.Ra', 'La', 'S.La', 'emf_or_torque', 'ee.enum.emf_or_torque.kv', ...
     'Kv', 'S.Km', 'Kv_unit', 'V*s/rad', 'J', '0', 'lam', '0');   % rotor eylemsizliği JM bloğunda
ekle(ad, 'fl_lib/Electrical/Electrical Sources/Controlled Voltage Source', 'voltage_source', [-80 300]);
ekle(ad, 'fl_lib/Electrical/Electrical Sensors/Current Sensor', 'current_sensor', [20 220]);
ekle(ad, 'fl_lib/Electrical/Electrical Elements/Electrical Reference', 'elec_ground', [20 420]);
ekle(ad, 'nesl_utility/Simulink-PS Converter', 'sps_V', [-160 220], 'Unit', 'V', ...
     'FilteringAndDerivatives', 'zero');   % gerilim Tsur'da sabit tutulur (ZOH): türev sıfır
ekle(ad, 'nesl_utility/PS-Simulink Converter', 'ps_i', [60 140], 'Unit', 'A');
% elektrik devresi: kaynak L1 -> akım sensörü -> motor L1, motor R1 -> toprak, kaynak R2 -> toprak
fb(ad, 'voltage_source', 'L1', 'current_sensor', 'L1');   fb(ad, 'current_sensor', 'R2', 'motor', 'L1');
fb(ad, 'motor', 'R1', 'elec_ground', 'L1'); fb(ad, 'voltage_source', 'R2', 'elec_ground', 'L1');
fb(ad, 'sps_V', 'R1', 'voltage_source', 'R1');  fb(ad, 'current_sensor', 'R1', 'ps_i', 'L1');
% mekanik: motor rotoru JM düğümüne, gövdesi zemine
fb(ad, 'motor', 'L2', 'JM', 'L1');      fb(ad, 'motor', 'R2', 'ground', 'L1');
% sürücü (Tsur örneklemeli, akım PI integrali Unit Delay'de)
add_block('simulink/User-Defined Functions/MATLAB Function', [ad '/driver'], 'Position', [1200 420 1300 500]);
add_block('simulink/Discrete/Unit Delay', [ad '/state_i'], 'Position', [1200 540 1240 580], ...
          'InitialCondition', '0', 'SampleTime', 'Tsur');
add_block('simulink/Signal Routing/Selector', [ad '/select_w'], 'Position', [1100 470 1130 490], ...
          'InputPortWidth', '4', 'Indices', '2');
kod_yaz([ad '/driver'], fullfile(kok, 'block_driver.m'), 'Tsur');
add_line(ad, 'controller/1', 'driver/1', 'autorouting', 'on');
add_line(ad, 'controller/3', 'driver/2', 'autorouting', 'on');
% akım ölçümü bir Tsur gecikmeli: ADC örneği -> PI hesabı -> PWM bir sonraki periyotta (gerçek firmware sırası)
add_block('simulink/Discrete/Unit Delay', [ad '/i_adc'], 'Position', [1100 400 1130 430], ...
          'InitialCondition', '0', 'SampleTime', 'Tsur');
add_line(ad, 'ps_i/1', 'i_adc/1', 'autorouting', 'on');
add_line(ad, 'i_adc/1', 'driver/3', 'autorouting', 'on');
add_line(ad, 'mux/1', 'select_w/1', 'autorouting', 'on');
add_line(ad, 'select_w/1', 'driver/4', 'autorouting', 'on');
add_line(ad, 'state_i/1', 'driver/5', 'autorouting', 'on');
add_line(ad, 'driver/2', 'state_i/1', 'autorouting', 'on');
add_line(ad, 'driver/1', 'sps_V/1', 'autorouting', 'on');
add_block('simulink/Sinks/Out1', [ad '/i_out'], 'Position', [1360 140 1390 160], 'Port', '3');
add_block('simulink/Sinks/Out1', [ad '/V_out'], 'Position', [1360 440 1390 460], 'Port', '4');
add_line(ad, 'ps_i/1', 'i_out/1', 'autorouting', 'on');
add_line(ad, 'driver/1', 'V_out/1', 'autorouting', 'on');
% firmware ölçüm kaydı (Ts): [th_L; phi; v; u; V; i_olc]. V komut (PWM görev oranından bilinir),
% i_olc IPROPI -> ESP32 ADC (block_current: gürültü + nicemleme). Akım döngüsü (mod 3) i_adc'yi gürültüsüz kullanır.
add_block('simulink/Discrete/Zero-Order Hold', [ad '/zoh_V'], 'Position', [1420 440 1450 470], 'SampleTime', 'Ts');
add_block('simulink/Discrete/Zero-Order Hold', [ad '/zoh_i'], 'Position', [1420 520 1450 550], 'SampleTime', 'Ts');
add_block('simulink/Sources/Random Number', [ad '/noise_i'], 'Position', [1420 580 1450 610], ...
          'Mean', '0', 'Variance', '1', 'Seed', 'S.iSeed', 'SampleTime', 'Ts');
add_block('simulink/User-Defined Functions/MATLAB Function', [ad '/current_meas'], 'Position', [1500 520 1580 600]);
kod_yaz([ad '/current_meas'], fullfile(kok, 'block_current.m'), 'Ts');
add_block('simulink/Signal Routing/Mux', [ad '/mux_meas'], 'Inputs', '3', 'Position', [1640 300 1645 400]);
add_block('simulink/Sinks/Out1', [ad '/meas_out'], 'Position', [1700 340 1730 360], 'Port', '5');
add_line(ad, 'driver/1', 'zoh_V/1', 'autorouting', 'on');
add_line(ad, 'i_adc/1', 'zoh_i/1', 'autorouting', 'on');
add_line(ad, 'zoh_i/1', 'current_meas/1', 'autorouting', 'on');
add_line(ad, 'noise_i/1', 'current_meas/2', 'autorouting', 'on');
add_line(ad, 'controller/4', 'mux_meas/1', 'autorouting', 'on');
add_line(ad, 'zoh_V/1', 'mux_meas/2', 'autorouting', 'on');
add_line(ad, 'current_meas/1', 'mux_meas/3', 'autorouting', 'on');
add_line(ad, 'mux_meas/1', 'meas_out/1', 'autorouting', 'on');
end

function ekle(ad, lib, ad_blk, xy, varargin)
b = add_block(lib, [ad '/' ad_blk], 'Position', [xy xy + [60 40]]);
if ~isempty(varargin), set_param(b, varargin{:}); end
end

function fb(ad, b1, p1, b2, p2)
% Fiziksel port bağlantısı: 'L1' = LConn(1), 'R2' = RConn(2)
h1 = port(get_param([ad '/' b1], 'PortHandles'), p1);
h2 = port(get_param([ad '/' b2], 'PortHandles'), p2);
add_line(ad, h1, h2, 'autorouting', 'on');
end

function h = port(ph, p)
if p(1) == 'L', h = ph.LConn(str2double(p(2:end))); else, h = ph.RConn(str2double(p(2:end))); end
end

function kod_yaz(blk, dosya, Tsadi)
rt = sfroot;
ch = rt.find('-isa', 'Stateflow.EMChart', 'Path', blk);
ch.Script = fileread(dosya);
d = ch.find('-isa', 'Stateflow.Data', 'Name', 'S');
d.Scope = 'Parameter';
if ~isempty(Tsadi)
    ch.ChartUpdate = 'DISCRETE';
    ch.SampleTime = Tsadi;
end
end
