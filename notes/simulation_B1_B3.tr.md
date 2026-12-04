# Benzetim B1–B3: önceki yöntemlerle karşılaştırma ve ön yük

[English](simulation_B1_B3.md) · **Türkçe**

Son tur benzetimlerinin çalışma notu (21–24 Kasım 2026). Proje bu turdan sonra benzetim çalışması olarak kapatıldı, donanım aşamasına geçilmedi. Notta geçen "donanımda doğrulanacak", "bildiri", "hakem" gibi ifadeler o günkü planı yansıtıyor; kapanış özeti README'nin 7. bölümünde. Literatür ve patent dayanağı `literature/expansion_2026-11-21.md` §2.4–2.6.

## B1. Komut tabanlı yüz kuralları ile yalnız motor sinyalli kestirici (2026-11-21)

**Soru.** Önceki patentlerdeki kurallar (yüzü komut ya da dönüş yönünden, ya da tork işaretinden *varsayan*) 179–181° çevresinde, yani yerçekimi ön yükü sıfıra yakınken, bizim kestiricinin yaptığını zaten yapıyor mu?

**Yöntemler.** Hepsi aynı ofset tablosunu (φ_ref = θ_ref + s·r + mgℓ sin θ_ref / K_s) ve aynı 0,5 s rampayı kullanır; yalnız s'yi seçen kural farklı.

| Yöntem | Kural | Kaynak |
|---|---|---|
| Tablo | s = sign(τ_g) sabit (Toyoda'nın eşik = 0 hali) | iş sırası 1 |
| Panasonic türü | \|τ_g\| küçükken s = sign(hız komutu), büyükken doğrusal geçişle sign(τ_g) | WO2026074901A1 |
| Toyoda türü | s = sign(τ_g), küçükse dönüş yönü (motor hızının işareti) | JPH07200018A |
| Lenze türü | s = sign(tork), histerezisli (tork sıfır geçişi) | US12259034B2 |
| Önerilen | olay + yoklama kestirici (`twin_verify.m` kanonik ayarı) | — |
| Üst sınır | ikizin gerçek yüzü (hile, yalnız referans) | — |

Taban kurallar kendi lehlerine kuruldu: ideal motor hızını görürler (bizimki gözlemci hızı); ölü bant ya da histerezis üç değerle tarandı, en iyisi özetlendi (Panasonic, Toyoda kuralV ∈ {0,01; 0,05; 0,2} rad/s; Lenze kuralU ∈ {0,005; 0,01; 0,03} N·m).

**Düzen.** D düzeneği, P–PI r_gs 0,5, 1 kHz, AS5600 motor milinde (0,4 ms gecikme, 0,043° RMS gürültü), akım döngüsü 500 Hz. 7 istek (179–181°) × 2 geliş yönü × 3 gürültü tohumu = 42 koşu her senaryoda; sürtünmeli (F_c 0,04, F_s 0,06 N·m) ve sürtünmesiz.

| Senaryo | Tanım |
|---|---|
| temel | hedefe ±1,1° uzaktan basamak |
| a1 darbe | t = 3 s'de kola 180°'ye doğru 0,05 N·m, 20 ms |
| a2 yük | t ≥ 3 s kola sabit 0,02 N·m, kolu öbür yüze iten yönde (doğru son yüz değişir) |
| b salınım | t ≥ 3 s kola 0,01 N·m, 1 Hz sinüs (yerçekimi torkundan büyük: yüz değişir, komut yönü değişmez); son yüz tanımsız, yalnız B12 |
| c yaklaşma | referans hedefin 5° gerisinden 2°/s rampayla gelip durur |
| d yön değiştirme | referans hedefi 1,5° aşar, geri döner, durur |

Kod: `simulation/arm_sim.m`'ye `p.yuzKural`, `p.refYol`, `p.dB` (varsayılan kapalı; eski sürümle beş yapılandırmada θ ve u birebir aynı, kanonik 42/42). Betik `simulation/7_comparison/b1_rule_comparison.m`, log `b1_log.txt`, şekil `b1_comparison.png` (`b1_figure.m`).

**Sonuç (H7 geçen, temel + a1 + a2 + c + d = 210 koşu; B12 tüm senaryoların ortalaması).**

| Yöntem | Sürtünmeli H7 | Sürtünmeli B12 | Sürtünmesiz H7 | Sürtünmesiz B12 |
|---|---|---|---|---|
| Tablo | 60/210 | 0,36 | 42/210 | 0,22 |
| Panasonic türü (en iyi) | 120/210 | 0,55 | 210/210 | 0,96 |
| Toyoda türü (en iyi) | 120/210 | 0,51 | 198/210 | 0,84 |
| Lenze türü (en iyi) | 120/210 | 0,78 | 210/210 | 1,00 |
| **Önerilen** | **210/210** | **0,99** | **210/210** | **0,99** |

Senaryo başına (sürtünmeli):
- **temel, c:** Panasonic ve Toyoda 30/42. Kaybettikleri 12 koşunun hepsi geliş yönünün yerçekimi yüzüne ters düştüğü dört istek: 180,75 ve 181° alttan, 179 ve 179,25° üstten. Kol duruşta yerçekimi yüzüne yaslanıyor, kural ise yaklaşma yüzünü varsayıyor; hata 2r ≈ 3,2°. Beklentimiz "c'de iki yöntem yakın" idi; çıkmadı, çünkü yavaş yaklaşmada da duruş yüzünü yaklaşma yönü belirlemiyor.
- **a1 darbe:** Tablo, Panasonic, Toyoda 0/42. Darbe kolu öbür yüze atıyor, komut yönü değişmediği için kural yüzü düzeltmiyor, kol 2r kayık kalıyor. Lenze en iyi 24/42.
- **a2 yük:** Panasonic ve Toyoda yalnız uygun ölü bantta 30/42, Lenze 42/42 (yük tork işaretini çeviriyor, kural bunu doğru okuyor).
- **b salınım:** B12 Panasonic 0,10, Toyoda 0,10, Lenze 0,75, önerilen 0,96.
- **Lenze sürtünmeli temel 0/42:** durgunken tork işareti sürtünmeyle belirsiz, kural yüzü sürekli değiştiriyor, kol 3–6,6° tepeden tepeye avlanıyor (kendi yarattığı limit cycle).
- Önerilen: her senaryoda 42/42, B13 (yoklama sırasında kol hareketi) en çok 0,33°.

**Yorum.**
1. Katkının kanıtı **sürtünmeli** durumda: en iyi ayarlı taban kural 120/210, önerilen 210/210. Sürtünme, komut ya da tork işaretini dişli yüzünden koparan şey; gerçek dişli kutusunda sürtünme var.
2. **Sürtünmesiz durumda taban kurallar da başarılı** (Panasonic ve Lenze 210/210). Bu dürüstçe yazılmalı: sürtünme yokken tork işareti dişli torkunun işaretine eşit, basit kural yetiyor. Katkı iddiası "sürtünmeli gerçek dişlide" diye sınırlanmalı.
3. **Taban kuralların en iyi ayarı tesise bağlı:** Panasonic için en iyi ölü bant sürtünmeliyken 0,05, sürtünmesizken 0,01 rad/s; yanlış ayarda 30–54/210'a düşüyor. Önerilen tek ayarla iki durumda da 210/210.
4. **Üst sınır (anlık, basamaklı gerçek yüz) sürtünmesizde 96/210:** yüz anında, rampasız değiştirildiğinde 1 kHz ve gecikmeyle kol ±3° salınıyor (ortalama hata küçük, genlik büyük). Gerçek yüzü bilmek tek başına yetmiyor; rampalı geçiş gerekiyor. Bu, rampa kararını destekleyen yan bulgu (iş sırası 3'te seçilmişti).
5. Hakem itirazına cevap: "önceki yöntemler bunu zaten yapıyor" itirazı sürtünmeli durumda geçerli değil. Önceki kurallar yüzü *varsayıyor*; varsayım duruşta, bozucuda ve salınımda tutmuyor.

**Sınırlar.** Taban kurallar patent metinlerinden yeniden kuruldu, ürün kodları değil; eşik ve ölü bant sayıları patentlerde yok, taranarak kural lehine seçildi. Sonuçlar ikizde; donanım D7'de doğrulanacak.

### B1 PIL: kartın kestiricisi yeni senaryolarda (2026-11-21)

Kullanıcı kararı: iki yol da denenip karşılaştırılsın. (1) Yalnız MATLAB (yukarıdaki 42 koşu/senaryo, vektör koşusu). (2) Adım kilitli PIL: kartın C++ kontrolcüsü (`firmware/src/control.cpp`, olay + yoklama) ikizi sürer, MATLAB kontrolcüsü gölge olarak aynı ölçümlerle koşar. Taban kurallar firmware'e yazılmadı; karşılaştırma tesis tarafında, PIL yalnız önerilen yöntemin kartta aynı çalıştığını gösterir.

- a2 ve b (sabit hedef): mevcut firmware'le, `simulation/7_comparison/pil_b1.m`.
- c ve d (zamanla değişen referans): firmware'de hedef yalnız başlatmada geliyordu. Yeni paket `T_KTL_ADIM_REF` (0x24: double referans + ölçüm, cevap aynı) ve `Kontrolcu::hedefAyarla()` (hedef + ofsetin yerçekimi terimi) eklendi; eski paketler değişmedi. `pil_b1_path.m`. Yeni firmware'le eski PIL'in ilk 4 senaryosu yeniden koşuldu: 8/8, kart-gölge kararları aynı, |du| ≤ 3e-7 N·m (gerileme yok).

Her senaryoda 14 koşu (7 istek × 2 yön, tohum 1), PIL ve yalnız MATLAB (n = 1, aynı tohum) yan yana:

| Senaryo | Sürtünme | H7 PIL / MATLAB | B12 PIL / MATLAB | Kart-gölge kararları aynı | En büyük \|du\| [N·m] |
|---|---|---|---|---|---|
| a2 yük | sürtünmeli | 14/14 / 14/14 | 0,996 / 0,996 | 14/14 | 3,8e-7 |
| a2 yük | sürtünmesiz | 14/14 / 14/14 | 0,996 / 0,996 | 12/14 | 5,0e-3 * |
| b salınım | sürtünmeli | — | 0,959 / 0,959 | 13/14 | 3,9e-3 * |
| b salınım | sürtünmesiz | — | 0,941 / 0,941 | 13/14 | 2,6e-3 * |
| c yaklaşma | sürtünmeli | 14/14 / 14/14 | — | 14/14 | 3,2e-7 |
| c yaklaşma | sürtünmesiz | 14/14 / 14/14 | — | 13/14 | 5,5e-4 * |
| d yön değ. | sürtünmeli | 14/14 / 14/14 | — | 14/14 | 4,0e-7 |
| d yön değ. | sürtünmesiz | 14/14 / 14/14 | — | 14/14 | 3,0e-7 |

\* Ayrışmaların hepsi PC tarafındaki Windows/USB takılmasından: 896 bin pakette 5 kez cevap 2 s'de gelmedi, kart o örnekte son torku tuttu (adım kilitli düzende "kayıp" sayılır). Kartta CRC, sıra ya da uzunluk hatası 0. Hiçbir senaryonun H7/B12 sonucunu değiştirmedi. Kart adımı ort. 3,5 µs, en uzun ~9 µs (1 ms bütçe).

**Karşılaştırma (iki yol).** Kartın kestiricisi altı senaryonun hepsinde yalnız MATLAB'la aynı sonucu veriyor: H7 aynı, B12 üç basamağa kadar aynı, ayrık kararlar (yüz, yoklama evresi) kayıpsız koşularda örnek örnek aynı. Yani B1'deki "önerilen 210/210" yalnız benzetim kodunun değil, karta gömülen C++ kodunun da sonucu. 42 koşuluk vektör sonuçla (yol 1) PIL'in tek tohumluk sonucu arasında da fark yok.

**Sonraki.** B2 (yay ön yüklü ikiz + açı × ön yük haritası) planı ve onayı.

## B2. Mekanik ön yük (makas dişli) ile yazılım kestiricisi: açı × ön yük haritası ve bedel (2026-11-21)

**Soru.** Endüstri (Toyoda 1993, Lenze 2019, Panasonic WO2026074901A1) boşluğu yazılımla düzeltmeyi seçmiş. Mekanik ön yük (hocanın örneği yaylı ikinci dişli) yüz belirsizliğini bizim düzenekte ne ölçüde kaldırıyor, bedeli ne? Hocanın dişlisi yalnız örnek; amaç, mekanik çözümün sınırını ve bedelini sayıyla göstermek.

**Model** (`arm_sim.m`, `p.onYuk`, varsayılan kapalı). Makas dişli tek yönlü: asıl yarı A, δ = +r'de sert temas (K_s). Yaylı yarı B pinyonu öbür yüzden τ_p ön yükle A'ya bastırır. B'nin yayı K_p = 0,1 K_s = 1 N·m/rad; 2r sıkışınca B, A'nın dayanağına oturur (δ = −r'de K_s).

τ_s = max(K_s(δ−r) + c_s δ̇, 0)[δ>r] − max(τ_p + K_p(r−δ), 0) + min(K_s(δ+r) + c_s δ̇, 0)[δ<−r]

Durağan eğri tekdüze:
- τ > −τ_p: kol A yüzünde, boşluk yok, sertlik K_s + K_p.
- −τ_p − 2rK_p < τ < −τ_p: tork yumuşak B yayından geçer.
- Daha küçük τ: B dayanağına oturur.

Ön yükün sürtünme bedeli: F_c, F_s += μ_p τ_p. Bizim dişli için kaynak sayısı yok; μ_p ∈ {0; 0,25; 0,5} taranıyor (0,5 ≈ Roozing 2025'teki "sürtünme 2 kata kadar" üst ucu). `p.taupFn` (zamanla gevşeyen ön yük) B3 için hazır. Ek kayıt `p.kayitEk` (motor hızı, akım, gerilim). Gerileme: HEAD sürümüyle beş yapılandırmada (kanonik olay+yok, tablo, ust_sinir, mod1, edilgen) θ ve u farkı 0; taup = Kp = 0 iken açık bayrak da birebir aynı.

**Düzen.** B1 kanonik ayarı: D, P–PI r_gs 0,5, 1 kHz, AS5600 motor milinde (0,4 ms gecikme, 0,043° RMS gürültü), akım döngüsü 500 Hz.

| Eksen | Değerler |
|---|---|
| Hedef açı | 90–357,5°, adım 2,5° (108 açı; 180 = dik yukarı, 360 = dik aşağı) |
| τ_p | {0; 0,03; 0,06; 0,12; 0,18; 0,24; 0,36; 0,48} N·m. 0 = dişlisiz, saf boşluk. mgℓ = 0,24, F_s = 0,06 |
| Geliş yönü × tohum | 2 × 3 |
| Taban sürtünme × μ_p | {sürtünmeli, sürtünmesiz} × 3 |
| Senaryolar | B1'in genellemesi; bozucu, kolu durağan yüzünden öbür yüze iten yönde: temel, a1 darbe, a2 yük 0,02, a2 yük 0,06, b salınım, c yaklaşma, d yön değiştirme |

Toplam 6 ortam × 7 senaryo × 3 kontrolcü, ~200 bin koşu.

Kontrolcüler:
- **Dişli + tablo:** ofset dişlinin durağan eğrisinin tersi. τ_p, K_p, r, K_s, mgℓ bilinir; dış yük bilinmez. Ön yüklü dişliyle yazılabilecek en iyi kestiricisiz kod; τ_p = 0'da B1 tablosu.
- **Kestirici:** olay+yoklama, kanonik ayar. Ön yükü bilmez, anlamlı satırı τ_p = 0.
- **Üst sınır:** ikizin gerçek yüzü, yalnız τ_p = 0.

H7 burada konum ölçütü: son 1 s ortalama |e| ≤ 0,5° ve en büyük ≤ 1°. Yanlış yüz ~3° hata verdiği için yüz kontrolünü kapsar. Toplam, b hariç 6 senaryo: 3888 koşu.

Bedel ayrı betikte: motorElk 3 (akım döngüsü, DRV8874 sınırı, 12 V). Profiller P1 30° basamak, P2 30° rampa (10°/s), P3 c yaklaşma. Açılar {135, 200, 225, 270}° × 2 yön × 3 tohum.

Kod `simulation/7_comparison/b2/`:
- `b2_setup.m`, `b2_map.m` (6 süreç paralel, 42 parça), `b2_merge.m` → `b2_log.txt`
- `b2_cost.m`, `b2_cost_summary.m` → `b2_cost_log.txt`
- `b2_figure.m` → `b2_map.png`, `b2_gearless.png`, `b2_cost_friction.png`, `b2_cost_frictionless.png`

**Sonuç 1: harita (H7 / 3888).**

| Kontrolcü | τ_p | Sürtünmeli μ_p 0 | μ_p 0,25 | μ_p 0,5 | Sürtünmesiz μ_p 0 | μ_p 0,25 | μ_p 0,5 |
|---|---|---|---|---|---|---|---|
| Dişlisiz + tablo (B1) | 0 | 3726 | 3726 | 3726 | 3720 | 3720 | 3720 |
| **Dişlisiz + kestirici** | 0 | **3879** | **3879** | **3879** | **3873** | **3873** | **3873** |
| Üst sınır | 0 | 3888 | 3888 | 3888 | 3843 | 3843 | 3843 |
| Dişli + tablo | 0,03 | 3639 | 3642 | 3639 | 3636 | 3636 | 3642 |
| Dişli + tablo | 0,06 | 3606 | 3591 | 3591 | 3603 | 3609 | 3612 |
| Dişli + tablo | 0,12 | 3561 | 3528 | 3492 | 3522 | 3558 | 3555 |
| Dişli + tablo | 0,18 | 3411 | 3384 | 3072 | 3396 | 3402 | 3405 |
| Dişli + tablo | 0,24 | 3636 | 3636 | 3105 | 3642 | 3639 | 3615 |
| Dişli + tablo | 0,36 | 3888 | 3528 | 2289 | 3888 | 3888 | 3006 |
| Dişli + tablo | 0,48 | 3888 | 3276 | 1041 | 3888 | 3849 | 2088 |

**Yorum.**
1. **Ön yük belirsizliği yok etmiyor, taşıyor (Verl–Engelberth 2018'in bizim düzenekteki karşılığı).** Kayıp bandı, durağan yüz değişimi θ* (mgℓ sin θ* = −τ_p) çevresinde. τ_p büyüdükçe 180° ve 360°'den 270°'ye (yatay) doğru kayıyor (şekil `b2_map.png`, siyah çizgiler). Bandın genişliği |mgℓ sin θ + τ_p| < d kestirimiyle örtüşüyor; d bilinmeyen dış yük. Örnek, sürtünmeli, a2 0,06: τ_p 0'da 165–195°, τ_p 0,12'de 195–250° ve 292,5–342,5°.
2. **İkinci kayıp mekanizması: yumuşak yay bölgesi** (önceden öngörülmemişti). τ_g < −τ_p olan açılarda kol B yayının üstünde duruyor. Sertlik K_p = 1 N·m/rad, yani 0,02 N·m'lik yük 1,1° kaydırıyor. τ_p 0,18'de bu bölge 228,5–311,5°; a2 0,02'de 232,5–307,5° kaybediliyor. Küçük ve orta ön yük bu yüzden dişlisizden de kötü: τ_p 0,03–0,24'te 3411–3642, dişlisiz tablo 3726.
3. **Mekanik çözümün tutması için τ_p > mgℓ + d_en büyük gerekiyor.** Burada 0,24 + 0,06 = 0,30; τ_p 0,36 ve 0,48 sürtünme bedeli yokken (μ_p 0) 3888/3888. Yani ön yük, kolun en büyük yerçekimi torkundan ve bilinmeyen yükten büyük seçilmeli. Bu, endüstrideki "anma torkunun %10–30'u" kuralından (Steinle 2025) çok daha büyük: bizde anma torkunun (0,49) %73'ü ve üstü.
4. **Sürtünme bedeli bunu bozuyor.** μ_p 0,25'te τ_p 0,48 3276; μ_p 0,5'te τ_p 0,36 2289, 0,48 1041. Kayıplar sürtünmeden doğan kalıcı konum hatası: μ_p 0,25, τ_p 0,48, a2 0,02'de e ≈ +0,58°; μ_p 0,5, τ_p 0,48, temel'de |e| ort 1,2°. Sürtünmeli tabanda ve μ_p > 0'da hiçbir ön yük, dişlisiz kestiricinin 3879'una ulaşmıyor; en iyisi 3642.
5. **Dişlisiz kestirici:** sürtünmeli 3879/3888, sürtünmesiz 3873/3888; tablo 3726/3720. Kestiricinin ön yüklü satırları (τ_p > 0'da 0–1710) anlamsız: model simetrik boşluk varsayıyor ve ön yükü bilmiyor. Sadece "yazılım ile mekanik ön yük birlikte kullanılacaksa kestirici ön yükü bilmeli" diye not edilir.

**Kestiricinin dürüst açıkları (B1'in 179–181° penceresinde görülmemişti).**
- **Dik aşağı (360°) çevresi:** yoklama yalnız |θ_ref − 180°| ≤ 1° bandında. c yaklaşma 357,5°'de kol boşlukta kalıyor (e +2,5°, 3 koşu). a2 0,06, 347,5°'de olay modu yüz değişimini yakalamıyor (e −1,9°, 6 koşu). 360° yerçekimi torkunun yine sıfır olduğu ikinci nokta; yoklama bandı oraya da uygulanmalı.
- **Sürtünmesizde 175° ve 185°, a2 0,02:** 12 koşuda 7,2° tepeden tepeye limit cycle. Yük, yerçekimini neredeyse dengeliyor. Sürtünme yokken kestirici ile kontrolcü arasında yüz avlanması gibi duruyor; nedeni ayrıca incelenmeli.
- b salınım 180°'de 6 koşu (H7 toplamına girmiyor; B1'de de son yüz tanımsızdı).

**Sonuç 2: bedel** (`b2_cost_log.txt`, 24 koşu ortalaması; E = sürücüden çekilen enerji, hareket penceresinde).

| Sürtünmeli, P2 rampa 30° | RMS akım hareket [A] | RMS akım tutma [A] | E [J] | H7 |
|---|---|---|---|---|
| Dişlisiz + kestirici | 0,494 | 0,483 | 10,07 | 24/24 |
| Dişli τ_p 0,36, μ_p 0 | 0,498 | 0,483 | 10,02 | 24/24 |
| Dişli τ_p 0,36, μ_p 0,25 | 0,563 | 0,488 | 15,18 (+51 %) | 24/24 |
| Dişli τ_p 0,36, μ_p 0,5 | 0,709 | 0,635 | 23,50 (+133 %) | 15/24 |
| Dişli τ_p 0,48, μ_p 0,5 | 0,805 | 0,690 | 27,11 (+169 %) | 9/24 |

Sürtünmesiz tabanda aynı eğilim: τ_p 0,36'da E 8,89 → 12,15 J (μ_p 0,25) ve 19,23 J (μ_p 0,5). τ_p 0,48, μ_p 0,5'te P1 ve P2'de H7 3/24. μ_p 0'da ön yükün akım ve enerji bedeli yok: iç kuvvet motor torkuna binmiyor. Bedel tamamen ön yüke bağlı sürtünmeden geliyor; Du 2025 ve Roozing 2025 bunun gerçekte var olduğunu gösteriyor. Enerjinin çoğu yerçekimini tutmanın bakır kaybı (her ortamda aynı); hareketteki artış oranı bu yüzden tabloda olduğundan daha büyük. Ayrıca θ* çevresindeki açılarda (ör. 200°, τ_p 0,06) yay bölgesinde 1–1,6° tepeden tepeye salınım çıkıyor (`b2_cost_*.png`, alt satır).

**Kanıt zincirine katkı.** (4. halka) Bizim düzenekte mekanik ön yük:
- (i) küçük/orta değerde belirsizliği taşıyor ve yumuşak yay bölgesi yüzünden dişlisiz tablodan da kötü;
- (ii) ancak τ_p > mgℓ + d (anma torkunun ~%73'ü) olunca tutuyor;
- (iii) o değerde ön yüke bağlı sürtünme varsa hareket enerjisi %51–169 artıyor ve konum hatası geri geliyor.

Dişlisiz kestirici aynı haritada 3879/3888.

**Sınırlar.**
- μ_p, K_p ve "ön yük sürtünmesi doğrusal" varsayımı kaynaktan değil, taranarak seçildi.
- Makas dişlinin tek yönlü modeli bir temsilci; elektriksel (çift motorlu) ön yük ayrıca modellenmedi.
- Bedel 4 açıda ölçüldü.
- Simscape çapraz kontrolü kol tarafı geri beslemeli kontrolcüyle yapıldı (Simulink kontrol bloğunda motor tarafı ofset ve kestirici yok). Haritanın kendisi Simscape'te koşulmadı.
- Donanım D7'de.

**Simscape çapraz kontrolü** (`simulation/simulink/verify_b2.m`, `sm_model_build(..., 'ideal', true)`, `block_load_preload.m`).
- Kurulum: A teması ve −r dayanağı Simscape Hard Stop'ta; B kolunun torku, yerçekimi ve sürtünmeyle aynı tork kaynaklarından.
- Hücreler: 5 açı × τ_p {0,06; 0,24; 0,48} × μ_p {0; 0,5} × bozucu {yok, 0,05 N·m 1 Hz}.
- Sonuç: 60/60 hücrede rejim sınıfı aynı, salınan hücrelerde genlik ve frekans farkı < %1, en büyük |Δθ| 0,03°.
- 200° / τ_p 0,06'da (yumuşak yay bölgesi, θ* = 194,5°'nin hemen ötesi) kol tarafı geri beslemeyle 1,43° genlikli 2,5 Hz çevrim çıkıyor. İki modelde de aynı, adım boyutu 4 kat küçülünce değişmiyor. Bu, yay bölgesinin yalnız yükle kaymaya değil, kendi başına limit cycle'a da yol açtığını gösteriyor (bedel şekillerindeki τ_p 0,06 tepesinin kaynağı).
- Not: ilk koşuda yay sertliği `sim_param`'da PID kazancı `S.Kp` ile aynı adı taşıdığı için yanlış değer aldı (22/60). `S.KpB` olarak düzeltildi; sonuçlar düzeltilmiş koşudan.

## Açıklar: yoklama bölgesi ve θ* hedef kaydırma (2026-11-22)

**Soru.** B2'de kestiricinin (dişlisiz) kaybettiği koşular, yoklama bölgesi genişletilerek kapanır mı?

**Teşhis** (`simulation/7_comparison/gaps/gaps_diagnosis.m`, log `gaps_diagnosis_log.txt`). Kayıpların hepsi net durağan torkun (yerçekimi + dış yük) küçük olduğu yerlerde:

| Kayıp | Net tork [N·m] | Ne oluyor |
|---|---|---|
| sürtünmeli a2 0,06, 347,5° (6 koşu) | +0,008 | yük kolu öbür yüze geçiriyor; olay modu görmüyor (d^ 0,040, sürtünme aralığında), yoklama yok |
| c yaklaşma 357,5°, yön −1 (iki ortam, 6 koşu) | −0,0105 | kol boşlukta 360°'ye sarkıyor, s^ yanlış, yoklama yok |
| sürtünmesiz a2 0,02, 175/185° (12 koşu) | ±0,0009 | yüz avlanması, 7,24° çevrim |

(b salınım 180° kayıpları H7 toplamına zaten girmiyor: b'de son yüz tanımsız.)

**Denenen.** `arm_sim.m`'ye `p.yokBolge` (varsayılan `'180'`, eski davranış; gerileme 5 yapılandırmada θ ve u farkı 0, kanonik 42/42):
- A `'180+360'`: ±`yokBant` (1°) bandı 360°'ye de.
- B `'tork'`: 180 bandı YA DA durgunken |d^| ≤ FsN + `yokTorkEsik` (1°/2°/3° eşdeğeri). d^ gözlemcinin dişli torku tahmini (yerçekimi ve yükü zaten içeriyor).

Betikler `gaps_compare.m` (5 paralel süreç, ~5 dk), `gaps_merge.m` → `gaps_log.txt`.

| Varyant | B2 sürtünmeli (3888) | B2 sürtünmesiz (3888) | B1 sürtünmeli / sürtünmesiz (210) |
|---|---|---|---|
| 180 (eski) | 3879 | 3873 | 210 / 210 |
| 180+360 | 3879 | 3873 | 210 / 210 |
| tork 1° | 3738 | 3877 | 210 / 210 |
| tork 2° | 3743 | 3877 | 210 / 210 |
| tork 3° | 3735 | 3874 | 210 / 210 |

**Sonuç: iki çözüm de açıkları kapatmadı.**
1. A hiçbir şey değiştirmedi: ızgarada 360° yok, en yakın 357,5° ±1° bandının dışında.
2. B sürtünmesizde yalnız 357,5° c'yi (3 koşu) kapattı. Sürtünmeli durumda yoklama 150–210° ve 330–357,5°'ye yayıldı (sürtünme aralığı 0,06 N·m) ve **141 koşu kaybettirdi** (e 0,5–1,3°, App ~2°; yoklama kolu oynatıyor, B13 en çok 0,22° → 3–4°).
3. 175/185° çevrimi ve 347,5° a2 0,06, yoklama yapılsa da sürüyor. Bunlar "yüz bilinmiyor" değil, net torkun kolu bir yüze bastıramayacak kadar küçük olduğu durumlar: 180°'nin yüksüz hali gibi, bilinmeyen sabit yük yerçekimini dengeleyip yeni bir sıfır tork noktası (θ*) yaratıyor. Yöntem 180°'de bunu hedef kaydırmayla (ε = 0,5°) çözüyordu; θ*'da bunu yapmıyor.

**θ* hedef kaydırma (kullanıcı kararı: dene, olmazsa sınır olarak yaz).** 180°'deki ε = 0,5° kuralının genellemesi: net torku küçük hedefte hedefi en çok 0,5° kaydır. `arm_sim.m`'ye `p.thYildiz` (+ `p.tyArama`), varsayılan kapalı, gerileme 0 fark.

- **Kâhin testi** (`gaps_ty_single.m`, log `gaps_ty_single_log.txt`; 175°, sürtünmesiz, 0,02 yük): yükü bilerek hedef 0,275° kaydırılınca (net tork = mgl sin 0,5°) çevrim tamamen kalkıyor (App 7,24° → 0,11°, e −0,16°). Fikir doğru.
- **Yük kestirimiyle (`thYildiz`)**: süzülmüş d^'dan yük kestirilip gereken kaydırma hesaplanıyor. Çalışmadı (kaydırma −0,13°, App 6,66°): çevrim sürerken kolun ortalama açısı hedeften ~0,7° sapıyor, yük kestirimi bu kadar bozuluyor.
- **Arama (`tyArama`)**: referans dururken s^ ~2 s'de 2 kez değişirse (yüz avlanması) hedef 0,25°/s ile kaydırılır (net tork sign(n0) yönüne; en çok 0,5°; uçta 1 s daha avlanırsa bir kez öbür yön), avlanma durunca tutulur. 175° ve 185°'de 0,035° kaydırmayla çevrim kalktı (App 0,18°).

| Varyant | B2 sürtünmeli (3888) | B2 sürtünmesiz (3888) | B1 sürtünmeli / sürtünmesiz (210) | B13 en çok |
|---|---|---|---|---|
| 180 (eski) | 3879 | 3873 | 210 / 210 | 0,22° / 0,23° |
| θ* kestirim | 3879 | 3873 | 210 / 210 | 0,22° / 0,23° |
| **θ* arama** | **3879** | **3885** | **210 / 210** | 0,22° / 0,23° |

**Sonuç.** Arama 175/185° çevrimini (12 koşu) kapattı, başka hiçbir koşuyu bozmadı (B1 dahil; B12 0,990 / 0,987). Kaydırma yalnız yüz avlanmasında devreye giriyor, diğer koşularda kontrolcü eskisiyle aynı.

**Kalan sınırlar (yayında yazılacak), toplam 7776 koşunun 12'si:**
1. **Sürtünmeli, 347,5° + 0,06 N·m yük (6 koşu):** yük yerçekimini aşıp kolu öbür yüze geçiriyor, net tork +0,008 N·m sürtünme aralığının (±0,06) içinde. Olay modu d^'yı sürtünmeden ayıramıyor; yoklama da bu yüzden sonradan tetiklenmiyor (yokPer = Inf, s^ değişmedi). Kol 2r kayık kalıyor (e −1,9°).
2. **357,5°'ye yukarıdan yaklaşma (iki ortamda 3'er koşu):** 360° kararlı denge; kol boşlukta 360°'ye sarkıyor, dişliye dayanmadığı için ne olay ne d^ bir şey gösteriyor (e +2,5°). Yoklama bandını 360°'ye ±1° genişletmek ızgarada etkisiz (357,5° bandın dışında); net torka göre geniş yoklama sürtünmeli durumu bozuyor (yukarıda).
- Ortak nokta: ikisi de net torkun sürtünmeye göre küçük olduğu, kolun dişliyi yüklemediği ya da yüklediğinin motor tarafından ayırt edilemediği durumlar. Yalnız motor sinyaliyle çalışan bir kestiricinin gözlenebilirlik sınırı.

**PIL (kart).** Arama kuralı `firmware/src/control.cpp`'ye taşındı (`kontrol::AyarEk`, `notes/esp32.tr.md`). `gaps/pil_gaps.m`, 16 koşu (175/185° 0,02 yük sürtünmesiz ve sürtünmeli, 347,5° 0,06 sürtünmeli, B1 temel 179,25/179,5/180,75° iki ortamda):

- H7 PIL 14/16, MATLAB 14/16 (kaybedilen ikisi 347,5°: kartta da sınır).
- 175/185° sürtünmesiz: kartta da çevrim yok (App 0,17–0,18°, e ±0,08°).
- Kart-gölge ayrık kararları 16/16 aynı, en büyük |du| 4,6e-7 N·m, kayıp 0, kart hata sayaçları 0.
- Eski PIL (`6_esp32/pil.m`, 84 koşu) yeni firmware'le 84/84, kararlar aynı, |du| ≤ 3,6e-7 (gerileme yok).
- Not: 179,5° sürtünmesiz yüksüz koşuda da arama bir kez devreye girdi (−0,05°); H7 etkilenmedi.

---

## B1-L. Literatürdeki yalnız motor sinyalli kestiricilerle karşılaştırma ve dayanıklılık (2026-11-22)

**Neden.** B1'deki tabanların hepsi patent kuralı. Hakemin "literatürdeki gözlemci/kestirici yöntemlerle neden karşılaştırmadınız?" sorusuna cevap. Yayın hedefi nedeniyle olası bütün itirazlar ayrıca sınandı (aşağıda "Hakem soruları").

**Yeniden kurulan yöntemler** (`arm_sim.m`, `p.yuzKes`, varsayılan kapalı; gerileme 9 yapılandırmada θ ve u farkı 0):
- **L1 `momentum`:** Ruderman–Iwasaki 2016 *TIE* sanal sensörünün tork kısmı. Genelleştirilmiş momentum gözlemcisi r = L(J_M w − ∫(u − b_M w + r)), r → −d. Dişli torku = −r − sign(ŵ)·F_cN (hareketteyken). Yüz = işaret, histerezis eşiği. Hız: enkoder farkı (makaledeki gibi) ya da gözlemci ŵ.
- **L2 `sta`:** Ruderman–Fridman 2019 *TCST*, model içermeyen süper-burulma türevleyicisi (denklem 5–6), k2 = 1,1 L, k1 = 2,028 √k2. PDF metninde "k1 = 2,028 k2" okunuyor; birimler gereği kök işareti metin çıkarımında kaybolmuş. Makale yöntemi kayıt üzerinde çevrimdışı uyguluyor; burada çevrim içi kural: |e| > eşik ve sgn e = −sgn ŵ (ani yavaşlama) → yüz = sgn ŵ. **L2 + uyarım:** makalenin S1 adımı, 180° bandında durgunken U sin(2πft) 1 s, integral donuk, en çok 3 kez.
- **L3 `edilgen`:** Neubauer 2015 *Mech. Sci.* kuralı, durgunken s = sign(u).
- **Ablasyon `olay`:** bizim kestirici yoklamasız.

**Betikler.** `7_comparison/b1_literature_baseline.m` (B1 senaryo/ölçütleri; `B1L_SOGUK`: başlangıç inancı ters, `B1L_MOMEK`: L1'e büyük eşikler), `b1l_summary.m`, `b1d_robustness.m` (`B1D_SURT`: sürtünme bilgisi ince tarama), `b1d_summary.m`, `b1l_sta/sta_detection.m`. Günlükler: `b1l_log.txt`, `b1ls_log.txt`, `b1lm_log.txt`, `b1d_log.txt`, `b1dS_log.txt`, `b1l_sta/sta_detection_log.txt`. Kontrol: `olay+yok` satırı B1'i aynen verdi (210/210, B12 0,989 / 0,985); hiç tetiklenmeyen STA ayarları 60/210 = B1'deki sabit tablo kuralı.

**1. Ana tablo** (H7 / 210, temel+a1+a2+c+d, 3 tohum; tabanlar kendi lehine en iyi ayarla):

| Yöntem | Izgara | Sürtünmeli | Sürtünmesiz |
|---|---|---|---|
| L1 momentum | L {30,100,300} × eşik {0,005..0,03} × hız {fark, ŵ} | 138 (temel 0/42, App 6,6°: yüz avlanması) | 210 |
| L1, eşik ≥ F_s (`b1lm`) | eşik {0,045..0,15} | 186 (en iyi eşik = F_s = 0,06) | 210 |
| L2 STA | L {10,30,100,300} × eşik {3,10,30} q_M | 71 | 49 |
| L2 STA + uyarım | 4 STA ayarı × U {0,03, 0,06, 0,12} × f {2, 5} Hz | 22 | 46 |
| L3 sign(u) | – | 96 | 210 (avl 376) |
| olay (ablasyon) | – | 210 | 210 |
| olay+yok (bizim) | – | 210 | 210 |
| olay+yok + θ* arama | – | 210 (B12 0,990) | 210 (0,987) |

- L1'in enkoder farkıyla hızı AS5600 gürültüsünde L = 100–300'de saniyede yüzlerce yüz değişimi (avl 229–1242). ŵ ile sakin.
- Büyük eşik L1'i 186'ya çıkarıyor, ama ancak F_s bilinirse (en iyi eşik tam F_s). Bizim farkımız yalnız büyük eşik değil: hareketteyken F_c, dururken ±F_s aralığı ve kalıcılık (N_per). Kalan fark temel ve a1'de (30/42 vs 42/42).

**2. Soğuk başlangıç (başlangıç inancı ters, `b1ls`).** olay 210, olay+yok 210, L1 en iyi 163, lenze 168, panasonic 108, toyoda 60, sign(u) 126, STA 69, STA+uyarım 45 (sürtünmeli). Sürtünmesizde patent kuralları ve L1 210, STA ≤ 56. Kol boşluğun ortasından başlıyor ve ilk hareketteki temas olayı yanlış inancı düzeltiyor.

**3. L2 neden çalışmıyor: tespit edilebilirlik (`sta_detection`).** Ölçüt: çarpma ±10 ms içindeki max|e| / geçişlerden ≥ 50 ms uzak örneklerin %99'u (eşiksiz, kestirici lehine).
- Pozitif kontrol (makalenin §III-D örneği; m2, sertlik, sönüm makalede yok, varsayıldı): tepe yalnız sert temas (√(k/m1) = 7500 rad/s) + 0,1 ms örnekleme + nicemsiz durumda belirgin (44×, 3,6×). 750 rad/s'de ya da 1 ms'de ya da 12 bit nicemde oran ≈ 1.
- Bizim tesis (√(K_s/J_M) = 52,7 rad/s): 3 senaryo × 2 sürtünme × Ts {0,1, 1} ms × {12, 16, 20} bit × gürültü, oranların ortancası 0,6–1,8; tek aykırı 11,6 (20 bit, 0,1 ms, gürültüsüz, tek çarpma). AS5600 + 1 kHz'de hiçbir koşulda ayırt edilemiyor.
- Yorum: STA'nın varsayımı "çarpma dürtü biçiminde bozucu". Yumuşak dişli (K_s = 10 N·m/rad) ve 180°'de kolun boşlukta yavaş düşmesi çarpmayı dürtü olmaktan çıkarıyor; 1 kHz'te ayrık STA'nın kendi titreşimi (≈ k2·Ts²) tabanı belirliyor. Makalenin kendisi "düşük örnekleme ve nicemlemeye duyarlılığı" gelecek çalışmaya bırakıyor; bu sonuç o sorunun bizim tesis için cevabı.

**4. Dayanıklılık (`b1d`, `b1dS`), H7 doğru / ters başlangıç, sürtünmeli tesis:**

| Koşul | olay | olay+yok | L1 (L100 e0,06 ŵ) | lenze 0,03 | sign(u) |
|---|---|---|---|---|---|
| AS5600 (kanonik) | 210 / 210 | 210 / 210 | 186 / 210 | 120 / 168 | 96 / 126 |
| enkoder 0,017° | 180 / 204 | 207 / 210 | 183 / 180 | 117 / 165 | 102 / 123 |
| enkoder 0,068° | 165 / 138 | 198 / 210 | 189 / 198 | 114 / 162 | 105 / 129 |
| J_MN × 0,8 / × 1,2 | 210 / 210, 210 / 204 | 210 / 210 her ikisi | ≈ 186 / 210 | aynı | aynı |
| sürtünme bilgisi × 0 | 114 / 126 | 155 / 168 | 144 / 138 | – | – |
| × 0,25 | 131 / 143 | 180 / 168 | 144 / 138 | – | – |
| × 0,5 | 198 / 210 | 210 / 210 | 144 / 138 | – | – |
| × 0,75 | 210 / 210 | 210 / 210 | 160 / 160 | – | – |
| × 1,1 | 210 / 204 | 210 / 210 | 186 / 210 | – | – |
| × 1,25 | 210 / 185 | 210 / 210 | 186 / 210 | – | – |
| × 1,5 | 165 / 160 | 159 / 138 | 198 / 192 | – | – |
| × 2 | 38 / 36 | 41 / 22 | 210 / 197 | – | – |
| sürtünmesiz tesis, bilgi 0,04/0,06 | 4 / 6 | 52 / 29 | 210 / 210 | – | – |

Sürtünmesiz tesiste (enkoder satırları) olay ve olay+yok hep 210; L1 117–198, 0,068°'de 84.

**Bulgular.**
1. **Literatür tabanları:** sürtünmeli dişlide 180°'de hiçbiri 210'a ulaşmıyor (en iyi L1, F_s'yi bilerek 186). Sürtünmesiz dişlide L1 ve patent kuralları da 210, yani katkı yine sürtünmeli dişlide (B1 ile aynı sonuç).
2. **Yoklamanın katkısı AS5600'de görünmüyor**, ne B1 senaryolarında ne soğuk başlangıçta (eski `5_planning/face_estimator_as5600` ile tutarlı: orada da olay tek başına 42/42, yalnız 0,017°'de 38/42). Katkı **daha kaba enkoderde ve yanlış başlangıçta**: 0,068°'de olay 165 / 138, olay+yok 198 / 210. Yayında yoklama "ucuz enkodere ve yanlış başlangıca karşı güvenlik ağı" olarak sunulmalı, AS5600'de zorunlu diye değil.
3. **Sürtünme bilgisi asıl donanım riski.** olay+yok penceresi: gerçek sürtünmenin 0,5–1,25 katı (her iki başlangıçta 210). Fazla tahmin daha tehlikeli (× 1,5: 159 / 138, × 2: 41 / 22): sürtünme aralığı gerçek dişli torkunu yutuyor, olay hiç oluşmuyor, yoklamanın temas eşiği (−F_cN) de temas göremiyor. Eksik tahmin × 0,5'e kadar zararsız. **Deneyden önce F_c ve F_s ölçülmeli ve kestiriciye düşük tarafta (≈ 0,75 ×) verilmeli.** L1'in sabit büyük eşiği bu belirsizliğe daha dayanıklı (× 2'de 210), ama kanonik durumda 186'da kalıyor; iki yaklaşımı birleştirmek (ör. eşik = max(F_s aralığı, sabit taban)) açık bir seçenek, denenmedi.
4. J_M'nin ±%20 hatası etkisiz.

### Hakem soruları ve cevapları (çalışma için, rapora değil)

1. **"Literatürdeki kestiricilerle karşılaştırma yok."** Var: L1 (Ruderman–Iwasaki 2016), L2 (Ruderman–Fridman 2019, uyarımlı ve uyarımsız), L3 (Neubauer 2015), kendi lehlerine ızgarayla, aynı algılayıcılarla, ayrıca soğuk başlangıçta.
2. **"STA'yı yanlış kurdunuz."** Pozitif kontrol: makalenin örneğinde sert temas + hızlı örneklemede tepeler belirgin; bizim tesiste hiçbir çözünürlük/örneklemede değil. Neden: yumuşak dişli + 180°'de yavaş konma + 1 kHz. Sınır: pozitif kontrolde makalede verilmeyen m2/sertlik varsayıldı.
3. **"Olay kipinin farkı yalnız büyük eşik."** L1'e F_s'yi aşan eşikler verildi: en iyisi 186/210 (eşik = F_s), olay 210.
4. **"Yoklama gereksiz."** AS5600'de evet, test edilen senaryolarda sonucu değiştirmiyor. Kaba enkoder ve yanlış başlangıçta gerekli (0,068°: 138 → 210). Dürüstçe böyle yazılmalı.
5. **"Gerçek donanımda çalışır mı?"** Benzetimde AS5600 nicemleme + gürültü + gecikme, INA228 ölçümü, akım döngüsü, Coulomb + statik sürtünme var; kestirici ESP32 kartında PIL ile MATLAB'la aynı karar veriyor. Modelde olmayanlar: dişin doğrusal olmayan temas sertliği, konuma bağlı sürtünme, motor dişli (cogging) torku, sıcaklıkla sürtünme değişimi. En büyük bilinen risk sürtünme bilgisi (madde 3): pencere −%50 / +%25. Henüz sınanmayanlar: konuma bağlı/değişken sürtünme, cogging, Stribeck. (23 Kasım güncellemesi: B1-M'de sınandı. Cogging ≥ 0,25 F_c ve r'nin %40 yanlış bilinmesi asıl riskler. AS5600 harmonik hatası ve Stribeck biçimi zararsız. Ayrıntı B1-M bölümünde.)
6. **"Neubauer 2015'ten sonra konuyu bıraktı; belki çözülemediği için."** Kayıtlı bilgi: Neubauer 2017'den sonra robotik yayını yok, ulaşım/lojistik alanına geçmiş (OpenAlex, `literature/expansion_2026-11-21.md`). Ekip (Gattringer, JKU Linz) 2017'de boşluklu kalibrasyonu sürdürmüş. Amaçları endüstriyel robot kalibrasyonu; sıfır tork duruşlarından kaçınmak onlar için yeterli, yani sorunu çözmeye ihtiyaçları yoktu. "Çözemedikleri için bıraktılar" iddiası için kanıt yok, tersi için de yok; yalnız olgular yazılır. Ruderman çizgisi boşluk üzerinde çalışmaya devam ediyor, yani alan terk edilmiş değil; bizim açık (tork sıfırken yüz) kapatılmamış.
7. **"Sonuç çıkmazsa?"** Benzetim tarafı zaten sonuç verdi. Donanımda kestirici çalışmazsa bile karşılaştırmanın kendisi (patent kuralları, literatür yöntemleri, ön yük bedeli, STA'nın düşük maliyetli algılayıcıda uygulanamazlığı, sürtünme bilgisi penceresi) yayınlanabilir bir katkı; ama ana iddia buna göre daraltılır.
8. **"Motor tarafı boşluk içindeki çıkış konumunu göremez (gözlenebilirlik)."** (23 Kasım ek taramasında bir blog yazısında görülen itiraz, `literature/expansion_2026-11-21.md` §2.7.) Biz boşluk içindeki sürekli konumu değil, ayrık temas yüzünü kestiriyoruz. Yüz yalnız tork aktaran geçişlerde değişir ve bu geçişler motor tarafında tork gözlemcisinde iz bırakır (olay). İzsiz kalan tek durumda (yerçekimi sıfır, tork aktarılmıyor) yoklama yüzü etkin olarak sorgular. Gözlenebilirlik edilgen değil, etkin algılamayla sağlanıyor.

## B1-M. Modelde olmayan etkiler altında dayanıklılık (2026-11-23)

**Neden.** "Gerçek donanımda patlar mı?" kaygısı (tur 61). B1-D bilinen belirsizlikleri (enkoder, sürtünme bilgisi, J_M) sınamıştı. Burada kestiricinin hiç bilmediği tesis ve sensör etkileri sınanıyor. Amaç: siparişten önce riski ölçmek, tanılama deneyinin devam/dur ölçütlerini sayıyla yazmak.

**Yöntem.** `arm_sim.m` dosyasına varsayılanı kapalı dört tesis/sensör seçeneği eklendi (başlıkta "Model dışı etkiler"). Eski sürümle (9c2379a) 9 yapılandırmada gerileme yapıldı, θ ve u farkı 0.
- cogging: motor torkuna `cogA sin(12 N φ + faz)` eklenir. Kol tarafında 0,004 / 0,01 / 0,02 N m (= 0,1 / 0,25 / 0,5 F_c), motor milinde 0,13 / 0,33 / 0,67 mN m.
- Stribeck biçimi: tesiste v_s 0,01 ya da 0,2 rad/s (varsayılan 0,05), F_s/F_c 1 ya da 2 (varsayılan 1,5). Kestirici 0,04/0,06 bilir.
- konuma bağlı sürtünme: sürtünme × (1 + a sin(Nφ + faz)), mil turu başına bir kez, a = 0,2 / 0,4 / 0,6.
- açıya bağlı boşluk: r(θ) = r (1 + b sin(r_K θ + faz)). r_K = 1 çıkış dişlisi eksantrikliği, r_K = 6 pinyon varsayımı. b = 0,2 / 0,4. Kestirici ve ofset r_N = r'yi sabit bilir.
- AS5600 harmonik hatası: mil açısı ölçümüne E sin(ψ + f1) + E/2 sin(2ψ + f2) eklenir. E = 0,25° / 0,5° / 1° (veri sayfasındaki sistem INL'si, mıknatıs kaymasız ±1°).
- birleşik: cogging 0,25 F_c + a 0,4 + b 0,2 (r_K 1) + E 0,5°.

Fazlar tohuma bağlı. Kurulum, senaryolar ve H7 ölçütü B1-D ile aynı (AS5600 kanonik, 5 senaryo × 14 × 3 tohum = 210, doğru/ters başlangıç). Tek fark: son yüz dişli torkunun işaretinden okunuyor. r değişkenken eski delta ≥ r ölçütü yanıltıyor (logda "d" sütunu, denetim satırında ikisi aynı). Betik `simulation/7_comparison/b1m_unmodeled.m`, özet `b1m_summary.m`, log `b1m_log.txt`.

**olay+yok için en kötü hücre (tesis × başlangıç, /210):**

| Etki | hafif | orta | ağır |
|---|---|---|---|
| cogging (0,1 / 0,25 / 0,5 F_c) | 210 | 186 | 66 (sürtünmesiz tesiste 115) |
| Stribeck (v_s 0,01 / 0,2; F_s/F_c 1 / 2) | 210 / 210 | 210 | 183 (F_s/F_c 2) |
| konuma bağlı sürtünme (a 0,2 / 0,4 / 0,6) | 210 | 201 | 190 |
| r(θ), r_K 1 (b 0,2 / 0,4) | 185 | 84 | |
| r(θ), r_K 6 (b 0,2 / 0,4) | 210 | 84 | |
| AS5600 harmonik (0,25° / 0,5° / 1°) | 210 | 210 | 210 |
| birleşik orta | sürtünmeli 123, sürtünmesiz 182 | | |

Karşılaştırma (aynı en kötü hücre): momentum (L1) her koşulda daha kötü (denetimde bile 117). lenze denetimde 120, ağır cogging ve birleşik sürtünmesizde olay+yok'tan biraz iyi (81 / 190), r(θ) b 0,4 sürtünmesizde eşit (84). Bütün yöntemler aynı etkilerde bozuluyor. Hiçbir koşulda bir taban, kestiriciyi açık farkla geçmiyor.

**Başarısızlığın türü** (olay+yok, |e| son 1 s ortalaması): |e| > 1,5° yanlış yüz izi, 0,5–1,5° konum kayması, |e| ≤ 0,5° ama e_max > 1° salınım.
- **r(θ) b 0,4:** başarısızlıkların neredeyse hepsi kayma (sürtünmesiz 0/252 yüz izi, ortalama |e| 0,6°; sürtünmeli 3/141). **Kestirici yüzü doğru buluyor.** Ofset tablosu ise r_N'yi kullandığı için kol (r − r_N) kadar kayık duruyor. Yani sorun yüz kestirimi değil, tablonun r bilgisi. r_K 1'de θ ≈ 180° çevresinde r(θ) neredeyse sabit, yani bu aslında "r %40'a kadar yanlış bilinirse" durumu. r ±%20 içinde biliniyorsa sorun yok (sürtünmesizde 210).
- **cogging 0,25 F_c (sürtünmeli):** 40 başarısızlığın 24'ü yüz izi, 12'si kayma. Cogging, dişli torkunun sürtünme aralığından ayrılmasını gölgeliyor (olay ya geç ya da yanlış oluşuyor). 0,5 F_c'de bütün yöntemler çöküyor, sürtünmesiz tesiste bile (çoğu kayma + salınım: cogging motoru detent'e çekiyor, konum kontrolü o hassasiyete inemiyor).
- **konuma bağlı sürtünme ve F_s/F_c 2:** az sayıda, karışık (yarısı yüz izi). Sürtünme bilgisi penceresinin (B1-D, 0,5–1,25×) yerel ihlali gibi davranıyor.
- **AS5600 harmonik hatası 1°'ye kadar etkisiz.** Mil tarafındaki hata dişliden sonra 30'a bölünüyor (kol tarafında ≤ 0,033°), olay da hız/tork izine bakıyor, mutlak açıya değil.
- **birleşik orta (sürtünmeli 123):** tek tek zararsız ya da hafif olan etkiler birlikte belirgin bozulma veriyor (69 yüz izi, 73 kayma). En büyük pay büyük olasılıkla cogging 0,25 F_c (tek başına 186) ve r ±%20'nin (tek başına 185) birleşimi. Birer birer çıkarma (leave-one-out) denenmedi.

**Devam/dur ölçütleri taslağı** (tanılama deneyinde ölçülecek; hepsi kol tarafı ve B1 senaryoları için):

| Ölçülen | Devam | Dikkat (önlem gerekir) | Dur / donanım değiştir |
|---|---|---|---|
| Boşluk r ve açıya göre değişimi | r_N gerçek r'nin ±%20'si içinde, her açıda (ya da r(θ) haritası ofsette) | harita olmadan ±%20–40: r(θ) haritası ölçülüp ofset tablosuna konmalı (B1-M ek: kayma tamamen kalkıyor) | (dur gerekmez; haritayla ±%40'ta sürtünmeli tesiste 192–194 kalıyor) |
| Cogging genliği | ≤ 0,2 F_c (motor milinde ≲ 0,27 mN m; B1-M ek: 0,125–0,2 hepsi 210) | 0,2–0,25 F_c (0,25'te 186, kenar keskin) | ≥ 0,5 F_c: motor değişmeli ya da cogging telafisi (denenmedi) |
| Konuma bağlı sürtünme değişimi | ≤ ±%40 | ±%40–60 | ölçülmedi (> ±%60) |
| F_s/F_c oranı | ≤ 1,5 (1 de güvenli) | ≈ 2: F_sN seçimi yeniden ayarlanmalı | |
| F_c, F_s bilgisi (B1-D) | 0,5–1,25 × gerçek | | > 1,25× |
| AS5600 açı hatası | ≤ 2° (mil; 2°'de 208, B1-M ek) | | > 2° denenmedi |

**Sınırlar.** (1) Her etki ayrı, birleşim tek noktada sınandı. (2) Cogging tek harmonik ve mil turu başına 12 periyot. Gerçek motorun periyodu ve genliği ölçülmeli. (3) r_K = 6 bir varsayım (son kademe oranı bilinmiyor). (4) AS5600'de mıknatıs kayması için ±1°'nin üstü denenmedi.

**Açık sorular (kullanıcıya):** (a) r(θ) bilinirse (ofset r_N(θ) haritasıyla) kayma kayboluyor mu? Bu, "sorun tabloda, kestiricide değil" savının doğrudan kanıtı olur. (b) Birleşik koşulda birer birer çıkarma: hangi etki baskın? (c) AS5600 2° (mıknatıs kayması). (d) Cogging 0,1–0,25 F_c ince taraması. Cogging telafisi yeni bir yöntem olur, sorulmadan girilmez.


### B1-M ek. Açık soruların koşuları (2026-11-23, tur 66)

**Değişiklik.** `arm_sim.m` dosyasında `p.rN` artık benzetim başına bir değer (1 × n) alabiliyor (`sOf.*rN`). 59421c6 ile 9 yapılandırmada gerileme yapıldı, θ ve u farkı 0. Ayrıca r_N = r·1 vektörü skalerle bire bir aynı sonucu veriyor. Betik `b1m_unmodeled.m` (`B1M_EK=1`, önek `b1mE`), özet `B1M_ONEK=b1mE b1m_summary`, başarısızlık türü yeni kalıcı betik `b1m_failure_type.m`, log `b1mE_log.txt`. Kurulum B1-M ile aynı: 5 yöntem, iki tesis, iki başlangıç, tohuma bağlı faz.

**(a) Ofsette r(θ) haritası.** r_N = r (1 + b sin(r_K θ_hedef + faz)), yani tablo gerçek r(θ)'yi hedef açıda okuyor. Bu bir yaklaşıklık: kararlı durumda θ ≈ hedef olduğu için yeterli, geçişte tablo hedefteki r'yi kullanıyor.

| olay+yok, en kötü hücre /210 | harita yok (B1-M) | harita var |
|---|---|---|
| r_K 1, b 0,2 | 185 | 210 |
| r_K 1, b 0,4 | 84 | 194 (sürtünmesiz 210) |
| r_K 6, b 0,2 | 210 | 210 |
| r_K 6, b 0,4 | 84 | 192 (sürtünmesiz 210) |

Haritayla **kayma tamamen kalkıyor** (kayma 0/420, her koşulda). b 0,4 sürtünmeli tesiste kalan 27–28 başarısızlığın hepsi yüz izi, ortalama |e| 1,9–2,1°. Böylece "B1-M'deki r(θ) başarısızlığı kestiriciden değil, ofset tablosunun r bilgisinden" savı doğrudan doğrulanmış oluyor. Kalan küçük pay sürtünmeli tesise özgü: ±%40'lık r değişimi olay penceresini (dişlinin boşlukta kaldığı süre) değiştiriyor. Tek etki olarak dayanılabilir düzeyde.

**(b) Birleşik orta, birer birer çıkarma** (olay+yok, en kötü hücre /210; birleşik: sürtünmeli 123, sürtünmesiz 182):

| Çıkarılan etki | sürtünmeli | sürtünmesiz |
|---|---|---|
| cogging 0,25 F_c | **186** | 210 |
| konum sürt. a 0,4 | 169 | 182 |
| r(θ) b 0,2 | 155 | 210 |
| AS5600 0,5° | 127 | 185 |

**Baskın etki cogging.** Onu çıkarmak sürtünmeli tesiste 123'ü 186'ya çıkarıyor. Bu değer, cogging tek başına uygulandığında alınan 186 ile aynı düzeyde. Ardından konuma bağlı sürtünme ve r(θ) geliyor. AS5600 hatasının payı yok denecek kadar az (123 → 127). Sürtünmesiz tesiste konum sürtünmesini çıkarmak bir şey değiştirmiyor (182), çünkü çarpılacak sürtünme yok. Bu aynı zamanda bir denetim. Orada bozulmayı cogging ile r(θ) birlikte yapıyor: ikisinden biri çıkınca 210. Başarısızlık türü (sürtünmeli): cogging çıkınca 21 yüz izi, 16 kayma; r(θ) çıkınca 54 yüz izi, 34 kayma.

**(c) AS5600 harmonik 2°** (E1 2°, E2 1°; mıknatıs kayması): olay+yok 208/210. Sürtünmeli tesiste ters başlangıç ve d senaryosunda 2 yüz izi var. Sürtünmesizde 210. Mil hatası dişliden sonra 30'a bölündüğü için 2° de etkisiz sayılır. Karşılaştırma: momentum 126, lenze 111.

**(d) Cogging ince taraması** (0,125 / 0,15 / 0,175 / 0,2 F_c): olay+yok her ikisi tesiste 210/210. Olay yöntemi 0,2 F_c sürtünmeli tesiste 203'e iniyor. B1-M'deki 0,25 F_c değeri 186'ydı. Yani **eşik 0,2 ile 0,25 F_c arasında ve kenar keskin.** Devam eşiği 0,1'den 0,2 F_c'ye (motor milinde ≈ 0,27 mN m) çekildi.

**Devam/dur tablosu güncellendi** (yukarıdaki tabloda r, cogging, AS5600 satırları). Donanım için asıl risk sıralaması şimdi şöyle: (1) cogging, ölçülmeli, ≤ 0,2 F_c olmalı; (2) r ±%20'den fazla değişiyorsa r(θ) haritası ölçülüp tabloya konmalı; (3) birleşik etkiler. Tek tek güvenli olan cogging ve r birlikte sürtünmesiz tesisi de bozuyor, bu yüzden tanılama deneyinde cogging ile r(θ) birlikte ölçülmeli.

**Sınırlar.** Harita hedef açıda okunuyor (geçişte yaklaşık). Birleşimde yalnız tek nokta ve tek-çıkarma sınandı, ikili etkileşim taraması yapılmadı. Cogging yine tek harmonik.


## B1-G. Net torku sıfıra yakın eklemler (2026-11-23, tur 67)

> **İşaret hatası giderildi (2026-11-24, tur 68).** İlk koşumlarda (065880c, abf9117, 84af864) a1 darbesi ve a2 sabit yükü `-s0` yönünde verilmişti. Kol denkleminde bozucu `+d` olarak giriyor ve durağan dişli torku `mgl sin θ − d`, yani `-s0` kolu yüze bastırıyordu. B1-M'de işaret `+s0` idi. Betik düzeltildi (c7b6373). Bütün B1-G partileri (1, 2a, 2a-ε, 2b, 3) düzeltilmiş betikle yeniden koşuldu (tek zincir, 10 paralel MATLAB). Aşağıdaki tablolar ve yorumlar yeni koşumdan. Temel, c ve d senaryoları bozucusuz, sayıları gürültü düzeyinde (±1–2) aynı çıktı.

**Neden.** B1'in bütün senaryoları dik kolda geçiyordu: yerçekimi, 180° çevresi dışında kolu bir yüze bastırıyor. Genişletme planı (kullanıcı onaylı, sıra 1 → 2a → 2b → 3) net durağan torkun her açıda sıfıra yakın olduğu eklemleri soruyor: yatay eklem, karşı ağırlık, yay dengeleme, dış bozucu.

**Ortak kurulum.** B1-M ile aynı: 5 yöntem, sürtünmeli ve sürtünmesiz tesis, 3 tohum, AS5600 kanonik, P-PI, INA228 tork ölçümü, gözlemci hızı. Senaryolar temel / a1 darbe / a2 sabit yük / c yaklaşma / d yön değişimi. Bunlara altıncı yöntem olarak olay+yok'un **her açıda yoklama** varyantı eklendi (`yokBant = pi`, bant her hedefi kapsar). Varsayılan varyantta bant 180° ± 1°. Betik `simulation/7_comparison/b1g_net_torque.m` (`B1G_SEN`, `B1G_PARCA`/`B1G_NPAR`), özet `b1g_summary.m` (`B1G_ONEK`).
- **Ölçüt (yeni):** |e| ≤ 0,5° ve e_max ≤ 1° (son 1 s), ayrıca kestiricinin son yüzü (`o.yuzSon`) tesisin son 1 s'deki gerçek dişli torkunun işaretine eşit olmalı. Son 1 s'de hiç dişli torku oluşmadıysa (kol boşlukta serbest) yüz tanımsız: H7 sayılmaz, logda ayrıca "temassız" olarak sayılır.
- **`yokTorkEsik`** sabit 0,0042 N m (D düzeneğinin dik kolundaki mgl sin 1°). Yalnız `yokBolge = 'tork'` kipinde kullanılıyor, iki varyant da bu kipte değil. Ama mgl = 0'da varsayılanı 0'a düştüğü için belirsizlik kalmasın diye B1'deki değere sabitlendi.

### Senaryo 1. Yatay eklem (mgl = 0)

Tesiste mgl = 0, kestirici de mglN = 0 biliyor. Kod değişikliği yok. Hedefler 45 / 120 / 180 / 270°, ± yaklaşma (8 hedef). Başlangıç inancı: doğru = ilk hareket yönü (motor kolu o yöne itiyor). Darbe ve sabit yük ilk yüzün tersine. Hücre /120 (5 senaryo × 8 × 3 tohum). Log `b1g1_log.txt`.

| H7 /120 (doğru / ters) | sürtünmeli | sürtünmesiz |
|---|---|---|
| olay | 24 / 24 | 24 / 24 |
| olay+yok | 25 / 24 | 24 / 26 |
| olay+yok her açı | 24 / 24 | 24 / 28 |
| momentum | 24 / 24 | 24 / 24 |
| lenze | 24 / 24 | 24 / 24 |
| edilgen | 24 / 0 | 24 / 24 |

**Bütün yöntemler yalnız a2'de (sabit yük) geçiyor: 24/24. Öbür dört senaryo neredeyse tamamen başarısız.** Başarısızlıkların çoğu "temassız": sürtünmeli tesiste 96–137/240, sürtünmesizde 167–192/240 (edilgen hariç). Temassız koşularda konum ölçütü neredeyse hiç tutmuyor: 1599 temassız koşunun yalnız 7'sinde |e| ≤ 0,5°. e ±3°'ye (≈ ±2r) yayılıyor, son 1 s içinde de hâlâ değişiyor. a2 yükü `+s0`, yani ilk temas yüzünün tersine. Kol yük gelmeden önce boşlukta serbest olduğu için bozucu penceresinde "yüz çevirme" görülmüyor: yük kolu doğrudan −s0 yüzüne bastırıyor ve bütün yöntemler bu yüzü buluyor. Edilgen yöntemin sürtünmeli tesisteki a2 sonucu başlangıç inancına bağlı. İlk (yanlış işaretli) koşumda yalnız "ters", şimdi yalnız "doğru" başlangıçta geçiyor: yükün yönü değişince hangi başlangıcın yükle uyumlu olduğu da değişti.

**Neden (tek koşu izi, olay+yok, sürtünmeli, 45°, doğru başlangıç).** Motor hedefte duruyor. Kol ise boşluğun içinde serbest bir kütle gibi bir yüzden öbürüne gidip geliyor: e 0,4° ile 3° arasında, periyot yaklaşık 4 s. Son 4 s'de temas oranı %1,4, kestirici yüzü bir kez bile değiştirmiyor. Sürtünmesiz tesiste de durum aynı. Bunun nedeni tesiste kol tarafında yalnız viskoz yatak sürtünmesi olması: bL = 1e-4 N m s/rad, J_L ile zaman sabiti yaklaşık 36 s. Coulomb sürtünmesi yalnız motor tarafında. Kolu bir yüze bastıran tork olmayınca dişli çarpması kolu geri fırlatıyor ve kol neredeyse sönümsüz kalıyor.

**Yorum.** Burada sorun yüz kestirimi değil, gözlenecek bir yüzün olmaması. Kol bir yüze yaslanmıyorsa motor tarafındaki hiçbir bilgi kolun boşluktaki yerini veremez. Bu, gözlenebilirlik itirazının (hakem sorusu 8) sınır durumu. Yöntemler arasındaki fark gürültü düzeyinde. Her açıda yoklama da yardımcı olmuyor: yoklama "temas mı, boşluk mu" sorusunu soruyor, ama kol serbestçe yüzerken her iki cevap da birkaç saniye sonra geçersiz kalıyor. a2'nin geçmesi tam tersini gösteriyor: küçük ama kalıcı bir tork (0,02 N m ≈ 0,5 F_c) kolu bir yüze bastırınca bütün yöntemler (edilgen dahil) her hedefte doğru. Edilgen yöntemin sürtünmesiz tesisteki farklı davranışı (temassız yalnız 8, ama 132 konum başarısızlığı, ortalama |e| 1,07°) yöntemin kendinden geliyor: s^ = sign(u) seçimi kolu sürekli bir yüze itiyor ve titreşen bir temas oluşturuyor.

**Sonuç (senaryo 1).** Yatay eklemde bu kestiriciler tek başına anlamsız. Kola bir yüze bastıran kalıcı bir tork gerekiyor. Bu tork mekanik ön yükle (B2, makas dişli), ya da kontrolle sağlanabilir: motoru kolu sürekli bir yüze dayayacak kadar sabit bir tork farkıyla tutmak. İkincisi yeni bir yöntem, plan dışında, sorulmadan denenmedi. **Model sınırı:** kol tarafındaki Coulomb sürtünmesi (rulman) tesiste yok. Gerçek eklemde kol boşlukta salınmak yerine bir yerde durur. Bu durumda da kol yüzde değil, boşlukta herhangi bir konumda kalır ve hata 2r'ye kadar çıkabilir. Sonuç değişmez, ama başarısızlığın biçimi değişir (salınım yerine sabit kayma). Bunu sınamak için tesise kol tarafı sürtünmesi eklemek gerekir. Bu bir kod değişikliği ve plan dışında. (Kullanıcı onayıyla yapıldı, aşağıda senaryo 1b.)

### Senaryo 1b. Yatay eklem + kol yatağı sürtünmesi (2026-11-24, tur 69)

**Kod.** `arm_sim.m` dosyasına varsayılanı kapalı `p.FcL` ve `p.FsL` eklendi (FsL'nin varsayılanı FcL). Kol denklemine motor tarafıyla aynı biçimde yumuşatılmış Stribeck sürtünmesi giriyor: (FcL + (FsL − FcL) e^−(θ'/v_s)²) tanh(θ'/v_eps). Aynı v_s ve v_eps kullanılıyor. Kestirici bunu bilmiyor. Gerileme e375aa7'ye karşı yapıldı: 9 yapılandırmada θ ve u farkı 0, açıkça verilen `FcL = 0` da birebir aynı. Senaryo `B1G_SEN=1b`, önek `b1g1b`, log `b1g1b_log.txt`.

**FcL değerleri:** 0,001 / 0,004 / 0,01 N m, yani motor tarafı F_c'nin %2,5 / 10 / 25'i. FsL = 1,5 FcL, motor tarafındaki F_s/F_c oranıyla aynı. Gerekçe: kol yatağındaki küçük bir bilyalı rulmanın sürtünmesi 10⁻³ N m mertebesinde. Üst değer contalı ya da yağlı bir yatağı temsil ediyor ve a2 yükünün (0,02 N m) yarısında kalıyor, böylece a2 kolu hâlâ yüze bastırabiliyor. Öbür her şey senaryo 1 ile aynı.

**Öngörü doğrulandı: kol salınmıyor, boşlukta bir yerde duruyor ve hata 2r'ye kadar çıkıyor.** Olay tabanlı yöntemlerde kol son 1 s'de 240/240 koşuda durgun (e_max − |e| ≤ 0,05°). Temassız koşu sayısı senaryo 1'deki kadar ya da daha çok: sürtünmeli tesiste 144–192/240, sürtünmesizde 176–192/240. Durgun ama temassız koşularda |e| 0 ile ≈ 2r arasında dağılıyor. Üst uç sürtünmeli tesiste 2,79°, sürtünmesizde 2,99° (2r = 3°), ortalama 0,9–1,5°, sınırı (0,5°) aşan koşular 96–144/192. Başarısızlığın biçimi değişti (salınım yerine sabit kayma), sonuç değişmedi.

| H7 /240 (iki başlangıç) | FcL 0,001 sürt.li | sürt.siz | FcL 0,004 sürt.li | sürt.siz | FcL 0,01 sürt.li | sürt.siz |
|---|---|---|---|---|---|---|
| olay | 48 | 48 | 48 | 48 | 72 | 48 |
| olay+yok | 48 | 48 | 48 | 48 | 72 | 50 |
| olay+yok her açı | 48 | 48 | 48 | 48 | 72 | 64 |
| momentum | 48 | 48 | 96 | 48 | 144 | 48 |
| lenze | 72 | 48 | 192 | 48 | 225 | 48 |
| edilgen | 140 | 68 | 168 | 52 | 190 | 93 |

(48 = yalnız a2, senaryo 1'deki gibi: kalıcı yük kolu yüze bastırıyor.)

- **Olay tabanlı yöntemler kurtulmuyor.** FcL 0,01 sürtünmelide yalnız c (yaklaşma) "doğru" başlangıçta 24/24'e çıkıyor. Bu koşularda kol temas hâlinde duruyor (hangi yüzde durduğu ayrıca incelenmedi). Her açıda yoklama durgun koşulardaki hatayı biraz azaltıyor (FcL 0,004 sürtünmesizde en büyük |e| 2,97° → 1,74°), ama H7'yi neredeyse değiştirmiyor.
- **Komut tabanlı yöntemler (lenze, edilgen) ve momentum sürtünmeli tesiste FcL arttıkça kazanıyor.** Lenze FcL 0,01'de 225/240. Tek koşu izi (FcL 0,004 ve 0,01, temel, 45°, doğru başlangıç; lenze ile olay karşılaştırması) mekanizmayı gösteriyor. Motor sürtünmesine yaslanmış integratör yavaşça boşalırken u işaret değiştiriyor (+0,06 → −0,03 → −0,06 N m). Lenze u < −0,03'te s^'yi çeviriyor. Ofset 2r kayıyor, motor boşluğu geçip öbür yüze dayanıyor (δ = −1,02 r ve −1,05 r). Kolu bu yüzde **kol yatağının yapışma sürtünmesi** tutuyor: τ_s = −0,0056 N m (FsL 0,006) ve −0,012 N m (FsL 0,015). Sonuçta kalıcı bir temas ve doğru bir yüz var, e 0,06–0,18°. Olay kestiricisi aynı durumda s^ = +1'de kalıyor. Motor F_s'yi yenemiyor ve δ = 0,86 r'de, temassız duruyor. e 0,22° konum ölçütünü geçiyor ama yüz tanımsız, bu yüzden H7 sayılmıyor. Olay eşiği (`tauEsik` 0,015 N m) FsL'nin üstünde ya da ona eşit olduğu için kol sürtünmesinin taşıyabildiği temas torku kestiriciye hiç "olay" olarak görünmüyor.
- **Bu kazanç dayanaksız.** Lenze'nin yaptığı şey aslında kendiliğinden bir "kontrolle ön yük": motor kolu bir yüze dayıyor, tepkiyi de kol sürtünmesi veriyor. Bu ancak dayama torku FsL'nin altında kalırsa çalışıyor. FsL bilinmiyor ve zamanla değişiyor. Sürtünmesiz motorda (u kalıcı durumda sıfıra gidiyor) hiç oluşmuyor: lenze orada her FcL'de 48/240. Edilgen'in sürtünmesiz tesisteki düşük H7'si ise ölçütten geliyor: durgun ve temassız koşularda |e| yalnız 0,02–0,11°. Kol hedefte duruyor ama dişli torku yok, yüz tanımsız.

**Sonuç (senaryo 1b).** Kol tarafı sürtünmesi senaryo 1'in yargısını değiştirmiyor: yatay eklemde kolu bir yüze bastıran net tork yok ve yüz kestirimi tek başına anlamsız. Sürtünme yalnız başarısızlığın biçimini değiştiriyor. Kol yüzmüyor, boşlukta bir yerde duruyor ve kalıcı hata 0–2r arasında, ortalama yaklaşık r. Komut tabanlı kuralların sürtünmeli tesisteki görünür başarısı, kol sürtünmesine yaslanan rastlantısal bir ön yükten geliyor. Bu da kontrolle ön yükün sınırını önceden gösteriyor: tek motorda dayama torkunun karşılığını ancak kol tarafındaki bir tork (sürtünme, yük, yerçekimi) verebilir.

### Senaryo 2a. Karşı ağırlık (mgl × 0,1 ve × 0,05)

Tesiste mgl, D'nin dik kolunun 0,1 ve 0,05 katı (0,024 / 0,012 N m, yani F_c'nin 0,6 ve 0,3 katı; tork her açıda sürtünme aralığının içinde). Kestiricinin bildiği mglN üç durumda: doğru, × 0,5, × 1,5. Kod değişikliği yok. Hedefler ve senaryolar senaryo 1 ile aynı. Başlangıç inancı B1 kuralıyla: doğru = sign(sin hedef), 180°'de ilk hareket yönü. Darbe ve yük +s0 yönünde: darbe kolu yüzden koparır, yük yüzü çevirmeye çalışır (0,02 N m). İki koşum yapıldı: 180° tam hedef (`b1g2a_log.txt`), ve B1'in 180° ε kuralıyla, yani hedef 180 − 0,5·Y (`B1G_EPS=1`, `b1g2ae_log.txt`). Hücre /120.

| ε kuralıyla, H7 /120 (doğru / ters) | ×0,1 sürt.li | ×0,1 sürt.siz | ×0,05 sürt.li | ×0,05 sürt.siz |
|---|---|---|---|---|
| olay | 93 / 97 | 98 / 96 | 91 / 96 | 96 / 96 |
| olay+yok (iki varyant aynı) | 92 / 97 | 98 / 96 | 94 / 96 | 96 / 96 |
| momentum | 98 / 95 | 85 / 90 | 97 / 84 | 90 / 88 |
| lenze | 66 / 66 | 96 / 96 | 72 / 58 | 96 / 96 |
| edilgen | 30 / 51 | 91 / 90 | 35 / 61 | 96 / 96 |

(mglN doğru. ×0,5 ve ×1,5 satırları ±3 içinde aynı. 180° tam hedefle olay ve olay+yok her hücrede 90–96, yani ε kuralı burada da bir şey kazandırmıyor.)

**Hedefe göre ayrıştırınca** (olay+yok, iki başlangıç, mglN doğru):
- **45 / 120 / 270°: 180/180, her tesiste, her iki mgl'de, ε kuralı olsun olmasın.** Yerçekimi F_c'nin %30'u kadar küçük olsa da kolu bir yüze bastırmaya yetiyor. Sürtünme motor tarafında, kolu tutmuyor. Bu yüz de kestirici tarafından doğru bulunuyor. Temassız koşu yok denecek kadar az (0–3/240).
- **a2 yükü bu açılarda yüzü gerçekten çeviriyor ve kestirici her çevirmeyi yakalıyor.** Yük 0,02 N m, durağan dişli torku mgl sin θ − 0,02·s0. mgl × 0,05'te (0,012 N m) yük yerçekiminden her açıda büyük: 45 / 120 / 270°'de bozucu penceresinde 6/6 koşuda gerçek yüz değişiyor, 6/6'sı H7. mgl × 0,1'de (0,024 N m) yalnız 45°'de çeviriyor (0,017 < 0,02). 120° (0,021) ve 270° (0,024) yerçekimi yükü tutuyor, yüz değişmiyor, yine 6/6 H7. a1 darbesi (50 ms) bu açılarda yüzü hiç çevirmiyor: kol koparılıyor ama yerçekimi onu aynı yüze geri getiriyor.
- **180°: yalnız a2 (sabit yük) geçiyor, 12/60.** Orada yerçekimi sıfır olduğu için yük, senaryo 1'deki gibi kolu kendi yüzüne bastırıyor. Temel, a1, c ve d 180°'de 0/6. ε kuralı yardım etmiyor (7–14/60), sürtünmeli tesiste a2'yi bile 6'dan 3–5'e düşürüyor. mgl × 0,1'de 0,5° kaydırmanın verdiği tork 0,024 · sin 0,5° ≈ 2·10⁻⁴ N m, yani F_c'nin %0,5'i. Kolu bir yüze bastırmak için çok küçük. B1'de (tam mgl) aynı kaydırma 0,0021 N m veriyordu. Başarısızlıklar yanlış yüz (11–46/60) ya da konum hatası, ortalama |e| 1,2–2,3°.
- **Kestiricinin mgl hatası (±%50) sonucu değiştirmiyor.** Ofsetteki mgl·sin θ / K_s terimi bu kadar küçük mgl'de ihmal edilebilir. Yüz kararı da mgl'yi kullanmıyor.
- **Her açıda yoklama varyantı burada olay+yok ile bire bir aynı.** 180° dışında yüz zaten doğru olduğu için yoklama bir şey değiştirmiyor. 180°'de ise senaryo 1'deki gibi kalıcı bir yüz olmadığından yoklamanın cevabı tutmuyor.
- Komut tabanlı yöntemler (lenze, edilgen) sürtünmeli tesiste kötüleşiyor: yerçekimi sürtünme aralığının içinde kalınca u'nun işareti artık yüzü göstermiyor. Olay tabanlı kestirici bundan etkilenmiyor, çünkü sürtünme aralığını hesaba katıyor.

**Sonuç (senaryo 2a).** Karşı ağırlıklı kolda kestirici, kolu bir yüze bastıran net tork olduğu sürece çalışıyor. Bu net tork bir yük yüzünden işaret değiştirse bile yeni yüz bulunuyor (a2). Bu tork F_c'nin %30'u kadar küçük olabilir (denenen en küçük değer; alt sınır taranmadı), çünkü yalnız kol tarafında tutucu sürtünme yok. Başarısızlık, senaryo 1'deki gibi, net torkun sıfırlandığı noktaya (burada 180°) sıkışıyor. Bu noktanın çevresindeki "ölü bant" mgl küçüldükçe genişliyor. Kabaca |mgl sin(θ − 180°)| ≲ birkaç 10⁻³ N m olan açılarda yüz tutunmuyor. Bu bandın açı cinsinden genişliği ölçülmedi.

### Senaryo 2b. Yay dengeleme (artık tork ε sin 2θ)

**Kod.** `arm_sim.m` dosyasına varsayılanı kapalı `p.yayE` eklendi. Kolun hareket denklemine −yayE·sin 2θ ekleniyor. Gerileme 4f4c889'a karşı yapıldı: 9 yapılandırmada θ ve u farkı 0, açıkça verilen `yayE = 0` da bire bir aynı. İşaret denetimi de tutuyor: mgl = 0 ve yayE 0,04 ile durağan dişli torku 45°'de +0,040, 135°'de −0,040. Tesis mgl = 0. Kestirici mglN = 0 biliyor, artığı bilmiyor (ofset tablosunda bu terim yok).

**ε değerleri:** 0,5 / 1 / 2 F_c = 0,02 / 0,04 / 0,08 N m. Gerekçe: artığın tepe değeri sürtünme aralığının altında, eşitinde ve üstünde olsun, böylece yüzü sürtünmeye karşı tutup tutamadığı görülsün. Hedefler aynı (45 / 120 / 180 / 270). sin 2θ için 45° ve 120° tepe ya da tepeye yakın. 180° **kararlı** sıfır: artık kolu geri çeken bir yay gibi. 270° **kararsız** sıfır: artık kolu itiyor. Başlangıç inancı sign(sin 2·hedef), sıfırda ilk hareket yönü. Log `b1g2b_log.txt`.

**Hedefe göre** (olay+yok, iki başlangıç × 5 senaryo × 3 tohum = /30 her hedef-yön):

| | 45° / 120° | 180° (kararlı sıfır) | 270° (kararsız sıfır) |
|---|---|---|---|
| 0,5 F_c sürtünmeli | 24 / 30 | 15 | 3 |
| 0,5 F_c sürtünmesiz | 24 / 30 | 29 | 6 |
| 1 F_c sürtünmeli | 30 / 30 | 24 | 6–7 |
| 1 F_c sürtünmesiz | 30 / 30 | 30 | 6 |
| 2 F_c sürtünmeli | 24 / 24 | 24 | 20–21 |
| 2 F_c sürtünmesiz | 30 / 30 | 30 | 6 |

- **Tepe açılarında (45 / 120) 1 F_c'de tam, 0,5 F_c'de 45°'de yalnız a2 kaybediliyor (0/6).** 2a ile aynı sonuç: kolu bir yüze bastıran net tork varsa kestirici çalışıyor. 0,5 F_c'deki kayıp bunun tersini gösteriyor: artığın 45°'deki değeri (0,02 N m) a2 yüküne (0,02 N m) tam eşit, net durağan tork sıfırlanıyor ve kol senaryo 1'deki duruma düşüyor. Kestirici 6/6 koşuda yanlış yüzde kalıyor. 120°'de artık 0,017 N m, yük ondan büyük: yüz 6/6 koşuda gerçekten çevriliyor ve 6/6'sı yakalanıyor. 1 F_c'de yük artığın altında kaldığı için tepe açılarında yüz çevrilmiyor.
- **2 F_c'de 45 / 120'de kalan kayıp yüzden değil, ofset tablosundan.** Ofset artık torkun dişli esnemesini (yayE sin 2θ / K_s) bilmiyor. 2 F_c'de bu 0,08/10 rad = 0,46°. Temel senaryoda ölçülen kayma 45°'de −0,46°, 120°'de +0,40°, yani tam bu değer. Sürtünmesiz tesiste kayma 0,5° sınırının hemen altında kalıyor ve bütün koşular geçiyor (ortalama |e| 0,43 / 0,38°). Sürtünmeli tesiste yaklaşma yönüne göre c ya da d senaryosu sınırı aşıyor (6/30 kayıp, hepsi "konum", yüz doğru). r(θ) durumunda olduğu gibi sorun tablonun bilgisinde. Artık ölçülüp tabloya eklenirse giderilebilir. (Denendi, giderildi: aşağıda "2b ek".)
- **Kararlı sıfır (180°) çoğunlukla geçiyor**, sürtünmesiz tesiste tam ya da tama yakın. Geri çeken artık, kol hedeften kayınca onu motora doğru bastırıyor. Sürtünmeli tesiste ε küçükken (0,5 F_c) yarıya iniyor (15/30, 9 temassız).
- **Kararsız sıfır (270°) neredeyse hep başarısız: 3–7/30, yalnız a2 (sabit yük) geçiyor.** Sabit yük kolu bir yüze bastırarak avlanmayı durduruyor. Tek koşu izi (olay+yok, sürtünmesiz, 1 F_c): kol yüzler arasında avlanıyor. e 1, 2, 3, 5 ve 8. saniyelerde sırasıyla +1,0 / −1,4 / +1,8 / +2,5 / −3,3°, δ her seferinde ±r'de. Kestirici son yüzü genellikle doğru buluyor ama kol hedefte durmuyor. Bu, B1'deki θ* "yüz avlanması" ile aynı olay (dik kolda 180°). Tek istisna 2 F_c sürtünmeli (20–21/30): orada sürtünme avlanmayı durduruyor olabilir. Bu doğrulanmadı.
- **Her açıda yoklama** 0,5–2 F_c sürtünmelide "yanlış yüz" sayısını azaltıyor (66 → 26, 12 → 1, 11 → 3). Bu koşuların çoğu "konum" hatasına kayıyor, H7 toplamı yalnız biraz artıyor (/240'ta +6, +3, +9; kazancın çoğu 270°'de, 2 F_c'de 20–21'den 23–27'ye).

**Sonuç (senaryo 2b).** Yay dengelemeli kolda belirleyici olan şey sıfır noktasının türü. Kararlı sıfırda (geri çeken artık) kestirici çalışıyor. Kararsız sıfırda kol avlanıyor ve bunu hiçbir yöntem çözmüyor. Bir dış yük artığı tam karşılarsa (0,5 F_c'de 45°'de a2) tepe açısı da sıfır noktasına dönüşüyor. Tepe açılarında artık büyüdükçe (≥ 2 F_c) ofset tablosuna artığın esneme terimi girmeli.

#### 2b ek. Artığın esneme terimi ofsette (2026-11-24, tur 69)

**Kod.** `arm_sim.m` dosyasına varsayılanı 0 olan `p.yayEN` eklendi: kestiricinin bildiği yay artığı. Ofsete yayEN·sin 2θ_ref / K_sN ekleniyor. Durağan dişli torku mgl sin θ + yayE sin 2θ olduğu için bu, mgl teriminin yanına gelen esneme payı. Terim `yuzKes` ve `yuzKural` ofsetlerinde, `refYol` ile değişen referansta ve θ* kaydırmasında kullanılıyor. Gerileme 1395a71'e karşı: 9 yapılandırmada fark 0, açıkça verilen `yayEN = 0` da birebir aynı. Ön denetim (sürtünmesiz, 2 F_c, temel): son kayma 45°'de −0,457° → +0,0015°, 120°'de +0,402° → +0,0014°. Senaryo `B1G_SEN=2bN`, önek `b1g2bN`, log `b1g2bN_log.txt`. Kestiricinin bildiği yayEN 2a'daki mglN gibi üç durumda: doğru, × 0,5, × 1,5. Öbür her şey 2b ile aynı.

**Öngörü doğrulandı: 2 F_c sürtünmeli tesiste 45 / 120°'deki 6/30 "konum" kaybı kapanıyor** (olay+yok, /30 her hedef-yön):

| 2 F_c | 45° / 120° sürt.li | ort. \|e\| | 45° / 120° sürt.siz | ort. \|e\| |
|---|---|---|---|---|
| yayEN yok (2b) | 24 / 24 | 0,42 / 0,36° | 30 / 30 | 0,43 / 0,38° |
| yayEN doğru | 30 / 30 | 0,12 / 0,11° | 30 / 30 | 0,02 / 0,02° |
| yayEN × 0,5 | 30 / 30 | 0,20 / 0,16° | 30 / 30 | 0,20 / 0,18° |
| yayEN × 1,5 | 30 / 30 | 0,26 / 0,24° | 30 / 30 | 0,25 / 0,22° |

- **±%50 hatalı yayEN de yetiyor.** Kalan kayma hatanın yarısı kadar (0,5 × 0,46 ≈ 0,23°) ve 0,5° sınırının içinde kalıyor. Sürtünmeli tesiste |e| 0,12°'nin altına inmiyor: kalan kısım motor sürtünmesinin bıraktığı konum hatası, 1 F_c'de de aynı mertebede (0,12°).
- **1 F_c ve 0,5 F_c'de H7 değişmiyor**, çünkü orada esneme payı (0,23° ve 0,11°) zaten sınırın altındaydı. Yalnız |e| küçülüyor (1 F_c sürtünmesiz 0,19 → 0,02°). 0,5 F_c'de 45°'deki a2 kaybı (24/30) olduğu gibi kalıyor. O kayıp ofsetten değil, net torkun sıfırlanmasından geliyor (yukarıda).
- **180° ve 270° değişmiyor** (180° sürtünmeli 15 / 24 / 24, 270° 3 / 6–7 / 20–21; sayılar 2b ile ±1 içinde aynı). sin 2θ orada sıfır, terim ofsete hiçbir şey eklemiyor. Kararsız sıfırdaki yüz avlanması ofset sorunu değil.

**Sonuç (2b ek).** Yay dengelemeli kolda tepe açılarındaki kayıp tamamen ofset tablosundan geliyormuş. Artığın genliği kabaca (±%50) biliniyorsa tablo bunu kapatıyor. Sıfır noktalarındaki sorunlar (270° avlanması, a2'nin artığı sıfırladığı durum) ofsetle çözülmüyor.

### Senaryo 3. Dış bozucu, net torku küçük eklemde

**Kurulum.** Tesis 2a'nın karşı ağırlıklı kolu: mgl × 0,05 ve × 0,1 (0,012 / 0,024 N m), kestirici mglN doğru biliyor. Yalnız temel senaryo, bozucu t = 3 s'de başlıyor. İki bozucu türü var:
- **dA, sinüs:** 2 s süren, 1 / 5 / 25 Hz, genlik 0,005 / 0,01 / 0,02 / 0,05 N m (F_c'nin 0,12 / 0,25 / 0,5 / 1,25 katı).
- **dB, sabit yük:** 0,005 / 0,01 / 0,02 N m, t = 3 s'den sona kadar.

Bozucular +s0 yönünde, yani yerçekiminin bastırdığı yüzden koparan yönde. Hedefler 45 / 120 / 180 / 270°, ± yaklaşma. Hücre /24 (8 hedef × 3 tohum). Log `b1g3_log.txt`, sonunda `b1g3_summary` ayrıntı tablosu var.

**Soru.** Bozucu yüzü çeviriyor mu, çeviriyorsa kestirici bunu yakalıyor mu? Ayrıntı tablosu 180° hedeflerini dışarıda bırakıyor (/36: 2 başlangıç × 6 hedef-yön × 3 tohum) ve dört sayı veriyor:
- **çevir:** bozucu penceresinde (3–5 s) gerçek dişli torku iki işareti de aldı.
- **kalıcı:** son yüz ilk yüzün tersi.
- **yakala:** kalıcı çevrilen koşularda kestiricinin son yüzü doğru.
- **H7:** her zamanki ölçüt.

**Sinüs bozucu (dA): yüzü yalnız geçici çeviriyor, kestirici her durumda toparlanıyor.**
- Genlik kolu bastıran yerçekiminden (mgl sin θ, × 0,05'te 0,008–0,012, × 0,1'de 0,017–0,024 N m) büyükse ve frekans 1–5 Hz ise yüz pencerede çevriliyor. × 0,05'te bu 0,02 ve 0,05 N m'de oluyor, × 0,1'de yalnız 0,05 N m'de. Çoğu hücrede 36/36. İstisnalar eşiğe yakın: × 0,05, 5 Hz, 0,02 N m'de sürtünmeli 33, sürtünmesiz 0. × 0,1, 5 Hz, 0,05 N m, sürtünmesizde 24. 25 Hz'de hiçbir genlikte çevirme yok: kol eylemsizliği bozucuyu süzüyor.
- Bozucu bitince yerçekimi kolu ilk yüze geri getiriyor. Kalıcı çevirme hiçbir sinüs koşusunda yok.
- **Olay ve olay+yok her sinüs hücresinde 36/36 H7**, çevirme olsun olmasın, iki tesiste de. Momentum 33–36. Lenze ve edilgen sürtünmeli tesiste düşüyor: lenze × 0,05'te 24–36, edilgen × 0,05'te 18–36, × 0,1'de 9–36. Bu 2a'daki aynı nedenden geliyor: yerçekimi sürtünme aralığının içinde kalınca u'nun işareti yüzü göstermiyor.

**Sabit yük (dB): yerçekiminden büyükse yüzü kalıcı çeviriyor, olay tabanlı kestirici bunu yakalıyor.**

| dB (N m) | mgl × 0,05: kalıcı çevrilen /36 | yakalanan (olay / olay+yok) | mgl × 0,1: kalıcı /36 | yakalanan |
|---|---|---|---|---|
| 0,005 | 0 | – | 0 | – |
| 0,01 | 12 (yalnız 45°) | sürt.li 6/12, sürt.siz 12/12 | 0 | – |
| 0,02 | 36 | 36/36, iki tesiste | 12 (yalnız 45°) | 12/12, iki tesiste |

- Yük ancak mgl sin θ'yı aştığı yerde yüzü çeviriyor, yani beklenen eşikte. × 0,05'te 0,01 N m yalnız 45°'yi geçiyor (0,0085 < 0,01 < 0,0104). × 0,1'de 0,02 N m yalnız 45°'yi geçiyor (0,017 < 0,02).
- Olay ve olay+yok kalıcı çevirmenin hepsini yakalıyor. **Tek istisna eşiğe çok yakın durum:** × 0,05, dB 0,01, 45°, sürtünmeli tesis, yakalama 6/12. Orada yeni net tork 0,01 − 0,0085 = 0,0015 N m, yani F_c'nin %4'ü. Kalan 6 koşu H7'yi kaçırıyor (H7 30/36). Sürtünmesiz tesiste aynı hücre 12/12.
- Komut tabanlı ve momentum yöntemleri kalıcı çevirmede daha kötü. Örnek × 0,05, dB 0,01, sürtünmesiz: momentum 3/12, lenze 0/12. × 0,1, dB 0,02, sürtünmesiz: momentum 0/12. Edilgen sürtünmeli tesiste 0,02 N m'de 27/36.
- **180°'de yalnız sabit yük kolu kurtarıyor.** Sinüs koşularında 180° hedefleri hiç geçmiyor (0/12; olay, olay+yok ve her açı varyantının bütün sinüs hücrelerinde yalnız 1 koşu geçiyor). Sabit yük ise en küçük değerinde bile (0,005 N m ≈ 0,12 F_c) olay+yok'ta 12/12 H7, olay'da 6–12/12. Bu senaryo 1 ve 2a'daki a2 sonucunun aynısı: kalıcı bir tork, sıfır noktasında yüzü kendisi oluşturuyor.
- Her açıda yoklama varyantı burada da olay+yok ile bire bir aynı.

**Sonuç (senaryo 3).** Bozucu yüzü ancak kolu bastıran net torkun üstüne çıktığında çeviriyor. Hızlı (25 Hz) bozucular eylemsizlikle süzülüyor. Geçici çevirmeler (sinüs) kestiriciyi bozmuyor: bozucu bitince yüz geri geliyor ve olay tabanlı kestirici iki tesiste de tam. Kalıcı çevirmeler (sabit yük) de yakalanıyor. Kayıp yalnız yeni net torkun sürtünme aralığının birkaç yüzdesinde kaldığı eşik durumunda, sürtünmeli tesiste ortaya çıkıyor. Bu, B1-G'nin genel sonucuyla aynı: kestirici bir yüz olduğu sürece onu buluyor, yüzü belirleyen net tork sıfıra yaklaştıkça başarısız oluyor.

### Kontrolle ön yük: tek motorda sınır (2026-11-24, tur 69; kod yok)

**Soru.** Senaryo 1'in sonucu iki çözüm öneriyordu: mekanik ön yük (B2) ya da motorun kolu sabit bir tork farkıyla bir yüze dayaması. İkincisi yatay eklemde ve 2a/2b'nin sıfır noktalarında (180°, 270°) denenecekti.

**Neden tek motorda olmuyor.** Kol durgun kaldığı sürece kol denkleminden dişli torku kola etkiyen net dış torka eşit: τ_s = mgl sin θ + yayE sin 2θ − d, buna kol yatağının yapışması en çok ±FsL ekleyebiliyor. Motor yalnız dişli üzerinden etkiyor. Sıfır noktalarında net dış tork sıfır olduğu için kalıcı durumdaki dişli torku |τ_s| ≤ FsL ile sınırlı. Motor bundan büyük bir torkla kolu bir yüze dayarsa kol hızlanır ve yüzden ayrılır. Yani tek motorla kalıcı bir ön yük ancak kola karşı tork veren bir şey varsa kurulabilir: yerçekimi, dış yük ya da kol sürtünmesi. Sıfır noktasında bunların yalnız sonuncusu kalıyor.

**Kanıt (senaryo 1b).** Lenze kuralının sürtünmeli tesisteki 192–225/240'lık sonucu bu sınırın içinde kalan rastlantısal bir ön yük: kolu tutan temas torku −0,0056 ve −0,012 N m, FsL (0,006 / 0,015) ile sınırlı. Sürtünmesiz motorda (u kalıcı durumda sıfıra gidiyor) bu temas oluşmuyor.

**Karar (kullanıcı, 2026-11-24).** Çalışma tek motorlu kalıyor. Çift motorlu elektriksel ön yük (iki pinyon arasında tork farkı, literatürdeki dual-motor anti-backlash) ikinci bir motor, yani donanım değişikliği istediği için kapsam dışı. Sıfır noktalarında boşluğu kaldırmanın yolu mekanik ön yük (B2) olarak kalıyor. Tek motorlu sistem için çıkarılacak ders: yüz kestirimi ancak net dış tork sürtünme aralığına göre küçük değilken anlamlı. Sıfır noktaları ya kaçınılacak bölgeler olarak tanımlanmalı ya da mekanik ön yük gerektiriyor.

#### Senaryo 1d. Kol yatağı yapışmasına bilinçli dayama (2026-11-24, tur 70)

**Soru.** Yukarıdaki sınırın içinde kalan tek seçenek (B): 1b'deki lenze etkisini kasıtlı yapmak. Motor durunca kolu kestiricinin inandığı yüze küçük bir τ_d ile dayamak, karşılığı kol yatağının yapışması (FsL) versin. Kullanıcı "emin olalım" dedi, beklentiden bağımsız tarandı.

**Kod.** `arm_sim.m` dosyasına varsayılanı kapalı `p.dayama` (τ_d) eklendi, yalnız `yuzKes` açıkken çalışıyor. Bölge: kestiricinin bildiği net durağan tork |mglN sin θ_ref + yayEN sin 2θ_ref| ≤ `p.dayEsik` (0,0042 N m). Yatay eklemde bu her hedef demek. Motor ilk kez `dayBekle` (0,5 s) durgun kalınca (yoklama dışında) dayama 0,5 s rampayla devreye giriyor ve kalıyor. Ofsete s_of·τ_d/K_sN (fazladan yay sıkışması), torka s_of·τ_d ileri besleme ekleniyor. Saf tork itişi kullanılmadı: motorun kendi Coulomb sürtünmesi (0,04 N m) τ_d'nin (≤ 0,018 N m) çok üstünde, motor hiç kıpırdamazdı. İleri besleme olduğu için integratör dayamayla çekişmiyor. Gerileme 5e76556'ya karşı yapıldı: 9 yapılandırmada fark 0. Açıkça verilen `dayama = 0` birebir aynı, bölge dışındaki hedefler (D kolu, 175/185°) dayama açıkken de birebir aynı. Senaryo `B1G_SEN=1d`, önek `b1g1d`, log `b1g1d_log.txt`. Lenze yok, çünkü dayama yalnız `yuzKes` yöntemlerinde var.

**Tarama.** FcL 0,004 ve 0,01 (FsL = 1,5 FcL). τ_d / FsL oranları 0,25 / 0,5 / 0,8 / 1,2 (FsL doğru biliniyor). Ayrıca 0,8 oranında kestiricinin bildiği FsL × 0,5 ve × 2 (gerçek oran 0,4 ve 1,6). Bunlara FcL = 0 (sürtünmesiz rulman) eklendi, FsLN 0,006 ve 0,015 varsayılarak. Toplam 14 koşul × 5 yöntem × 2 tesis × 2 başlangıç × 5 senaryo × 3 tohum. Karşılaştırma tabanı 1b (dayamasız).

**H7 /240 (iki başlangıç birlikte), 1b tabanı → dayama oran 0,25 / 0,5 / 0,8 / 1,2 / (0,8; FsLN × 0,5) / (0,8; FsLN × 2):**

| | olay | olay+yok her açı | edilgen |
|---|---|---|---|
| FcL 0,004 sürt.li | 48 → 48 / 48 / 48 / 48 / 48 / 48 | 48 → 64 / 72 / 72 / 72 / 72 / 72 | 168 → 168 (hepsi) |
| FcL 0,004 sürt.siz | 48 → 48 (hepsi) | 48 → 48 (hepsi) | 52 → 84 / 135 / 139 / 145 / 120 / 170 |
| FcL 0,01 sürt.li | 72 → 69 / 49 / 48 / 48 / 59 / 48 | 72 → 72 / 72 / 72 / 72 / 72 / 63 | 190 → 207 / 203 / 188 / 183 / 207 / 176 |
| FcL 0,01 sürt.siz | 48 → 48 (hepsi) | 64 → 64 / 64 / 63 / 48 / 64 / 48 | 93 → 163 / 186 / 199 / 179 / 171 / 180 |

Olay+yok, olay ile her açı varyantının arasında. Momentum her koşulda 1b ile aynı (96 / 48 / 144 / 48).

- **Olay tabanlı yöntemlerde dayama işe yaramıyor.** Temassız koşu sayısı oranla neredeyse değişmiyor (144–192/240). Ortalama |e| oran büyüdükçe biraz artıyor (FcL 0,004 sürtünmeli olay 1,10 → 1,14°). Neden (`b1g1d_direction.m`, `b1g1d_direction_log.txt`): olay ve olay+yok yöntemlerinin temassız koşularının **hepsinde** (sürtünmeli 2363 ve 2296, sürtünmesiz 2631 ve 2627) kol inanılan yüzün **önünde** duruyor: e·s^ > 0, ortalama |e| 1,0–1,15°. Motor yavaşlarken kol kendi ataletiyle boşluk içinde ileri kayıyor ve yatak sürtünmesiyle orada duruyor. Motor yalnız itebildiği için inanılan yüze dayama kolu geri getiremiyor. Hedefe gelirken yalnız temas kurup kolu biraz daha ileri itiyor. Ön deneme (FcL 0,01, olay, 45°, sürtünmeli): oran 0 / 0,25 / 0,5 / 0,8 / 1,2 / 2'de e = 0,22 / 0,26 / 0,29 / 0,34 / 0,41 / 0,54°, τ_s hep 0. Doğru yüz bu koşularda öbür yüz: kol hedefin ilerisinde ve onu ancak öbür yüzden gelen motor hedefe geri itebilir.
- **Kazanan tek yöntem edilgen, o da sürtünmesiz motorda.** Edilgen s^ = sign(u) seçiyor. Kol ileri kaçınca integratör u'nun işaretini çeviriyor, s^ öbür yüze geçiyor, motor boşluğu geçip kolu öbür yüzden yakalıyor ve dayama onu orada tutuyor. Temassız sayısı 183 → 7–108/240'a, H7 52 → 84–170 ve 93 → 163–199'a çıkıyor. Ama "yanlış yüz" 35–88/240 kalıyor. Sürtünmeli motorda edilgen zaten hiç temassız değildi, kayıp yanlış yüz. Dayama orada H7'yi ±20 içinde oynatıyor.
- **Beklenen "τ_d > FsL iken kol kaçar" görülmedi.** Oran 1,2 ve gerçek oranı 1,6 olan FsLN × 2 durumu, 0,8'den belirgin farklı değil. Dayama konum tabanlı olduğu için kendi kendini sınırlıyor: motor hedefte tutuluyor, kol yapışmayı aşarsa yalnız yay gevşeyene kadar kayıyor. Bu kayma (τ_d − τ_s)/K_s ≤ 0,024/10 rad, yani en çok 0,14°. Dolayısıyla FsL'nin bilinmemesi yöntemi kırmıyor. Sorun yöntemin zaten yanlış yüzde çalışması.
- **FcL = 0 (sürtünmesiz rulman):** kolu tutacak bir şey yok, kol senaryo 1'deki gibi yüzüyor. Sonuçlar senaryo 1 ile karışık yönde ±24 içinde (ör. sürtünmeli olay 48 → 48 ve 41, sürtünmesiz 48 → 48 ve 72). Bazı koşularda temassız koşular "konum" başarısızlığına dönüşüyor (24–61), kalıcı bir düzelme yok.

**Sonuç (senaryo 1d).** Kol yapışmasına bilinçli dayama tek motorlu yatay eklemde kurtarıcı değil. Bunun nedeni beklenen neden (τ_d'nin FsL'yi aşması) değil. Konum tabanlı dayama FsL'ye karşı dayanıklı çıktı. Asıl sorun kestiricilerin kolun durduğu yüzü bilmemesi: kol hedefe yaklaşırken her koşuda inanılan yüzün önüne kayıyor, ve motor kolu yalnız iterek tuttuğu için yanlış yüzdeki dayama kolu hiç yakalamıyor. Dayama ancak yüzü zaten u'nun işaretinden seçen (edilgen) yönteme eklenince ve sürtünmesiz motorda temas üretiyor, ama yanlış yüz oranı yüksek kalıyor. Böylece "Kontrolle ön yük: tek motorda sınır" yargısı sayıyla doğrulandı: sıfır noktalarında tek motorlu kontrol kalıcı ve güvenilir bir yüz kuramıyor. Pratik ders: yatay ya da dengelenmiş eklemde hedefe hep aynı yönden yaklaşıp kolu hedefte durdurmak (tek yönlü yaklaşma) gerekir. Bu, dayamadan ayrı bir yöntem, burada denenmedi.

## B3. Tam geçiş yoklamasıyla boşluk izleme (aşınma) (2026-11-24, tur 71)

**Soru.** Ofset tablosunun bildiği r zamanla büyürse (aşınma) yalnız motor sinyalleriyle izlenebilir mi? Ne doğrulukla, kaç ölçümde, tutma hatasına etkisi ne? (İkinci bildiri adayı. Rakipler §F: Giovannitti 2022 sabit hızda yerçekimi sıfır geçişi darbesi, Ruderman–Yamada–Fujimoto 2018 röleyle bilerek LC. Bizimki görev arasında, dik aşağıda, yavaş ve iki yönlü bir geçiş; kontrolcü çalışırken ofset tablosunu çevrim içi düzeltiyor.)

**Neden yeni yoklama.** Eski yoklama motor `yokD` (0,5°) yol alınca frenliyordu, yani 2r'yi değil yalnız yüzü ölçüyordu.

**Kod** (`arm_sim.m`, hepsi varsayılan kapalı, her adım ayrı gerileme: 9 yapılandırmada θ ve u farkı 0, yeni bayrak açıkça kapalı verilince birebir aynı):
- `p.rFn` (a34ac91): tesiste r(t) = r·rFn(t). Makas dişlinin B yayı, analizdeki temas kenarı ve ofsetYuz üst sınırı da r(t)'yi kullanıyor.
- `p.rOlc` (34a570a): tam geçiş. Kontrolcü donar. Motor yavaş yol izleyiciyle (0,1 rad/s, PD 10 Hz, ileri besleme FcN) önce inanılan yüze, sonra öbür yüze, sonra yine ilk yüze gider, ilk geçiş yolunun yarısı kadar geri gelip ortada bırakılır. Temas: itiş yönündeki dişli torku kestirimi, Stribeck'li sürtünme modeli çıkarılmış, 0,01 N·m'yi geçer. Ayrıca motor 0,8·v_R'yi geçmiş ve o andan 0,03 s geçmiş olmalı. 2r̂ = iki geçişin ortalaması (yol − (τ_a + τ_b)/K_sN). |yol_a − yol_b| ≤ 0,75° ise "tutarlı".
- `p.rGun`, `p.rNKahin` (e802c56) ve akla yatkınlık kapısı `p.rGunKapi` (sonraki commit): 'mutlak' rN += 0,5(r̂ − rN); 'fark' rN = rN0 + D, D ilk ölçüme göre değişimin üstel ortalaması. Yalnız tutarlı ve yeniliği (mutlak: r̂ − rN, fark: r̂ − r̂₀ − D) ≤ 0,3 rN olan ölçüm yazılır. Kâhin rN = gerçek r(t).

**Tek koşu izleri (360° ve 180°, sabit hedef; scratchpad, repoda yok).**
- **Neden 360°:** 180°'de kol kararsız, geçişte düşüyor (e −4°/+5,9°, iptaller). Plandaki öneri doğrulandı.
- **360°'de kolu yerinde tutan tek şey kol yatağının yapışması FsL.** Yerçekiminin geri getirme sertliği mgℓ ≈ 0,24 N·m/rad, dişli sertliği K_s = 10'un yanında çok küçük. Temas torku FsL'yi aşınca motor kolu (eşik − FcL)/mgℓ kadar sürüklüyor. Ölçüm, kolun bu hareketi ile kısalıyor (eksi sapma).
- **FcL = 0:** kol boşlukta serbest sarkaç (±0,8°, ~1,3 Hz, bL çok küçük, sönmüyor). r̂ sapması +0,33° ve r büyüdükçe azalıyor.
- **Eşik ve hız:** eşik 0,005–0,0075 gürültüde yanlış temas üretiyor. v ≤ 2v_s yapış-kay yüzünden yanlış temas, v = 0,2 kolu sürüklüyor. Seçilen 0,01 N·m / 0,1 rad/s.
- **Tutarlılık:** iki yönlü geçiş, kolun kayıp kaymadığını yalnız motordan gösteriyor. Örnek: hata −0,87°'lik aykırı ölçümde |yol_a − yol_b| = 2,64°.

**Görev döngüsü** (`7_comparison/b3_r_tracking.m`, `b3_summary.m`, `b3_figure.m`; loglar `b3_main_log.txt`, `b3_sens_log.txt`, `b3_180_log.txt`; şekil `b3_r_tracking.png`). B1 kanonik ayarı (D, P–PI r_gs 0,5, 1 kHz, AS5600 motor milinde, INA228, olay+yoklama). 16 s'lik çevrim: 0°'de 5 s bekleme (ölçüm), 45°'de ve 120°'de 4 s tutma. T = 80 s, 5 çevrim, çevrim başına bir ölçüm. Aşınma 2. çevrimden başlıyor ve sona kadar doğrusal: r 1,5° → 1,875° (A = 0,25) ya da 2,25° (A = 0,5). Ölçüt: her tutmanın son 1 s ortalaması e; son iki çevrim (aşınmanın %75–100'ü); H7 = |e ort| ≤ 0,5° ve en büyük ≤ 1°; 3 tohum × 2 tutma × 2 çevrim = 12. İlk denemede tutma 2 s'ydi; P–PI orada oturmadığı için aşınmasız taban bile −0,06…−0,5° çıktı, 4 s'ye çıkarıldı.

**Sonuç 1: ana tarama, A = 0,5** (son iki çevrim |e| ort [°], H7/12).

| Tesis (motor sürt., FcL) | sabit rN | mutlak | fark | kâhin |
|---|---|---|---|---|
| sürt., 0 | 0,43, 6 | 0,07, **12** | 0,30, 12 | 0,16, 12 |
| sürt., 0,004 | 0,45, 6 | 0,17, **12** | 0,06, 12 | 0,15, 12 |
| sürt., 0,01 | 0,47, 6 | 0,11, **12** | 0,28, 10 | 0,12, 12 |
| sürtünmesiz, 0 | 0,61, 3 | 0,12, **12** | 0,43, 9 | 0,001, 12 |
| sürtünmesiz, 0,004 | 0,58, 3 | 0,28, **12** | 0,25, 12 | 0,02, 12 |
| sürtünmesiz, 0,01 | 0,56, 6 | 0,21, **12** | 0,15, 12 | 0,04, 12 |

A = 0,25'te sabit rN zaten 12/12 (|e| 0,13–0,30°): r'nin %25 büyümesi H7'yi bozmuyor. Güncelleme yine |e|'yi düşürüyor: mutlak 0,02–0,27°, fark 0,03–0,23°.

**Yorum.**
1. **Mutlak kip her tesiste 12/12.** Sabit rN 3–6/12. Hata, büyüyen r'nin büyük kısmını geri alıyor.
2. **Kalan hatanın iki kaynağı var.** (i) Gecikme: çevrim başına tek ölçüm ve K = 0,5. Benzetim sonunda rN − r = −0,2…−0,4°; bunun ~0,15°'i son ölçümden sonraki aşınma. (ii) Ölçüm sapması: sürtünmesiz tesiste kâhin ~0,02°'ye inerken mutlak 0,2–0,28°'de kalıyor. Sürtünmeli tesiste sapma ile sürtünme artığı rastlantısal olarak birbirini götürebiliyor, mutlak bazen kâhinden iyi çıkıyor (0,07 < 0,16). Bunu yöntemin üstünlüğü saymamak gerekir.
3. **Fark kipi ancak ölçüm sapması r'den bağımsızsa işe yarıyor.** FcL = 0'da sapma r büyüdükçe küçüldüğü için kötü (9/12). Tek bir kötü başvuru ölçümü de bütün koşuyu bozabiliyor (kapı öncesi ilk koşuda sürtünmeli + FcL 0,004: 8/12). **Varsayılan öneri mutlak.**
4. **Kol hareketi (yalnız değerlendirme, gerçek θ):** yoklama başına ortalama 0,2–0,3° (FcL 0,01), 0,55–0,6° (FcL 0,004 sürtünmeli motor), 0,8–1,0° (FcL 0). Yoklama "kolu oynatmadan" değil, "kolu boşluk içinde bırakarak" ölçüyor. 0° görev dışı bir bekleme noktası olduğu için kabul edilebilir, ama bildiride açıkça yazılmalı.

**Sonuç 2: duyarlılık** (A = 0,5, sürtünmeli, FcL 0,004; mutlak / fark, H7/12; aynı tesiste sabit 6, mutlak 12).
- **INA228 gürültüsü 0,005 N·m:** 10 / 12. Tork gürültüsü yanlış temas sayısını artırıyor, ama kapıyla sınırlı kalıyor.
- **FcN × 1,25:** temas hiç bulunmuyor, 15/15 iptal → 6 / 6. Güvenli başarısızlık, rN sabit kalıyor.
- **FcN × 0,75 ve AS5600 gürültüsü × 3:** tork kestirimi eşiği sürekli geçiyor, r̂ ≈ 0 (yanlış temas). İki yön aynı biçimde yanıldığı için tutarlılık testi bunu yakalamıyor. **Kapı yokken** mutlak kip rN'yi sıfıra çekti (|e| 1,9°, 0/12). **Kapıyla** hiçbir ölçüm yazılmıyor → 6 / 6 (sabite düşüyor).
- **Motor nicemlemesi × 4:** ölçümlerin yarısı tutarsız, 3/17'si yazılıyor → 8 / 8.
- **K_sN × 0,5 / × 2:** taban da bozuluyor (ç1 |e| 0,4–1,2°), 0–3/12. Ofsetin yerçekimi terimi (mgℓ sin θ / K_sN) yanlış. Bu r izlemenin değil, tablonun duyarlılığı; ölçümdeki τ/K_sN düzeltmesi küçük.
- **Sonuç:** yöntemin zayıf noktası FcN. Temas eşiği 0,01 N·m, sürtünme kestirimindeki 0,01'lik bir hatayla aynı mertebede. Kapı felaketi önlüyor, ama izlemeyi de kapatıyor. Donanımda FcN önce tanılanmalı, ya da eşik çevrim içi uyarlanmalı (ör. serbest geçişin ortasındaki tork kestirimi sıfır kabul edilerek; denenmedi).

**Sonuç 3: ölçüm 180°'de** (A = 0,5, mutlak / fark). Sürtünmeli + FcL 0,004: 14/21 yoklama iptal, H7 6 / 5. Sürtünmeli + FcL 0,01: 12 / 12. Sürtünmesiz + FcL 0,004: 12 / 12, ama 6 iptal ve kol hareketi 0,8°. 360° her tesiste eşit ya da daha iyi.

**Kanıt zinciri / bildiri çekirdeği.** Görev arasında dik aşağıda yapılan iki yönlü yavaş tam geçiş, yalnız enkoder ve akımla r'yi:
- kol yatağı sürtünmeli tesiste ±0,05° (motor sürtünmesiz) ile −0,1…−0,2° (motor sürtünmeli) arası doğrulukla ölçüyor;
- yalnız motordan bir güvenilirlik göstergesi veriyor (iki yön tutarlılığı + yenilik kapısı);
- r %50 büyüdüğünde H7'yi 3–6/12'den 12/12'ye geri getiriyor.

**Sınırlar.**
- Ölçüm 0°'de görev dışı bir bekleme gerektiriyor.
- Çevrim başına tek ölçüm.
- FcN duyarlılığı yüksek.
- Kol yatağı sürtünmesi yoksa kol boşlukta salınıyor, sapma r'ye bağlı.
- τ_p (makas ön yükü) gevşemesi senaryosu koşulmadı (aşağıda).
- Donanım yok.

**Açık: τ_p gevşemesi (planın ikinci senaryosu, ertelendi).** Makas dişlide geçiş yoklaması ilk temasta τ_p'ye takılır (B yayı serbest yolu engelliyor). τ_p'yi ölçmek için tork rampası yoklaması (motor serbest kaymaya başladığı andaki tork ≈ τ_p + sürtünme) ve refYol ile çalışan, τ̂_p'yi çevrim içi kullanan bir makas tablosu kipi gerekiyor (B2'deki `b2_gear_offset` yalnız sabit hedefte, `p.ofset` ile). Ayrı bir alt iş.
