function [yuk, tip] = esp32_request(sp, tip, sira, yuk, cevapUzun)
% ESP32_REQUEST  Bir paket gönderir, cevabı bekler ve doğrular (adım kilitli).
%   sp: esp32_open'ın döndürdüğü .NET SerialPort.
%   cevapUzun: cevaptaki yük baytı (bilinmeli; okuma tek seferde yapılır).
esp32_write(sp, prot_pack(tip, sira, yuk));
c = esp32_read(sp, 8 + cevapUzun);
[tip, sira2, yuk, tamam] = prot_decode(c);
if ~tamam, error("esp32:bozuk", "cevap paketi bozuk"); end
if sira2 ~= mod(sira, 65536), error("esp32:sira", "sıra no tutmadı"); end
end
