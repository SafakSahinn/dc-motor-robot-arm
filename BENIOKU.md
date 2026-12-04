# Dişli DC Motorlu Robot Kolda Sensörsüz Boşluk Yüzü Kestirimi

[English](README.md) · **Türkçe**

Tek eklemli bir kol dik yukarıyı gösterdiğinde (≈ 180°) yerçekimi dişlileri birbirine bastırmayı bırakır; kolun dişli boşluğunun hangi yüzüne yaslandığı belirsizleşir. Bu projede bu yüzü **kola sensör koymadan, yalnız motor akımı ve motor açısıyla** kestiren bir algoritma tasarlandı. Dijital ikizde 42 senaryonun hepsinde başarılı (akımın işaretine bakan basit kural 42'de 20), algoritma ESP32'de de çalışıyor.

<p align="center"><img src="assets/face_estimator.gif" width="720" alt="Kol 180 derecede: basit yöntem yanlış yüze düşüp 3 derece sapıyor, yüz kestirici hedefte kalıyor"></p>

<p align="center"><i>Kol 180°'de, iki yöntem aynı koşulda. Kırmızı: akımın işaretine bakan basit yöntem, 4,8 s'de yanlış yüze karar verip ≈ 3° sapıyor. Mavi: yüz kestirici hedefte kalıyor. Sapma çizimde 10 kat büyütüldü.</i></p>

> **Durum: benzetim çalışması olarak tamamlandı (Ekim–Kasım 2026).** Bütün sonuçlar dijital ikizden (MATLAB, Simulink, Simscape) ve ESP32 kartındaki adım kilitli (PIL) benzetimden. Fiziksel düzenek kurulmadı, gerçek dişlide deney yapılmadı. Ne elde edildiği, yöntemin nerede işe yaramadığı ve neyin açık kaldığı: [Sınırlar ve açık kalanlar](#7-sınırlar-ve-açık-kalanlar).

| | |
|---|---|
| **Web sitesi** | [safaksahinn.github.io/dc-motor-robot-arm/tr](https://safaksahinn.github.io/dc-motor-robot-arm/tr/): bu sayfanın çalışma notlarındaki ara sonuçlarla genişletilmiş hâli |
| **Araçlar** | MATLAB R2026b, Simulink, Simscape (Multibody, Electrical), ESP32 (C++, PlatformIO) |
| **Dene** | tek komut: `presentation_demo` (bkz. [Kendin çalıştır](#8-kendin-çalıştır)) |

## İçindekiler

1. [Problem](#1-problem)
2. [Arka plan: literatür ve patentler](#2-arka-plan-literatür-ve-patentler)
3. [Yöntem](#3-yöntem)
4. [Sonuçlar](#4-sonuçlar)
5. [Genişletilmiş değerlendirme](#5-genişletilmiş-değerlendirme)
6. [Dijital ikiz ve gömülü gerçekleme](#6-dijital-ikiz-ve-gömülü-gerçekleme)
7. [Sınırlar ve açık kalanlar](#7-sınırlar-ve-açık-kalanlar)
8. [Kendin çalıştır](#8-kendin-çalıştır)
9. [Dosya yapısı](#9-dosya-yapısı)
- [Ek: temel model](#ek-temel-model) · [Kaynaklar](#kaynaklar)

---

## 1. Problem

Motor ile kol arasındaki dişlide ≈ 3° boşluk var. Motor yön değiştirdiğinde dişli bu boşluk kadar boşta döner, kol o sırada motoru izlemez. Bu bir **ölü bölge** doğrusalsızlığıdır.

Kol düşey düzlemde döndüğü için yerçekimi torku $mg\ell\sin\theta$ dişliyi sürekli bir yüze bastırır, yani doğal bir **ön gerilim** gibi davranır (AB sınıfı kuvvetlendiricide geçiş bozulmasını gideren ön gerilim gibi):

- **90° (kol yatay):** ön gerilim en büyük, kolun hangi yüzde durduğu belli.
- **180° (kol dik yukarı):** ön gerilim sıfır. Kol boşluğun iki ucundan birinde olabilir. Kontrolcü yanlış yüzü varsayarsa kol hedeften **≈ 3°** sapar.

<p align="center"><img src="assets/dead_zone.svg" width="470" alt="Dişlinin aktarım karakteristiği: ölü bölge ve ön gerilim"></p>

<p align="center"><i>Dişlinin aktarım karakteristiği. Yerçekimi çalışma noktasını ölü bölgeden çıkarır (90°); 0° ve 180°'de çalışma noktası ölü bölgenin ortasında kalır.</i></p>

<details>
<summary><b>Boşluğun etkisi, 3B fiziksel modelde (animasyon)</b></summary>

<p align="center"><img src="assets/backlash_oscillation.gif" width="560" alt="Simscape Multibody modelinde boşluk salınımı"></p>

<p align="center"><i>Simscape Multibody modeli, kol 90°'de: kontrolcü kol açısını geri beslerse boşluk sürekli bir salınım üretiyor (çevrim ≈ 142 ms). Döngü motor tarafından kapatılınca bu salınım kayboluyor; geriye 180°'deki yüz belirsizliği kalıyor, bu proje onu ele alıyor.</i></p>
</details>

## 2. Arka plan: literatür ve patentler

Yaklaşık 50 makalenin tam metni okundu (IEEE Xplore, Web of Science, OpenAlex, Semantic Scholar, arXiv), yaklaşık 50 patent incelendi (Google Patents, Espacenet; İngilizce, Çince ve Japonca sorgular). Her kaynağa düşülen notlar: [`literature/reading_notes.md`](literature/reading_notes.md); patent ve ileri atıf taraması: [`literature/expansion_2026-11-21.md`](literature/expansion_2026-11-21.md).

<p align="center"><img src="assets/literature_groups.svg" width="660" alt="Literatürdeki dört grup ve bu çalışmanın yeri"></p>

| Grup | Ne yapıyor | Eksik kalan |
|---|---|---|
| **1 · Salınımı inceleyenler**: Ghaffari 2013 (TMECH), Kollár–Stépán 2002 (CDC) | Ön yükün salınımı önlediğini; ters sarkaçta (180°) boşluğun salınım ürettiğini gösteriyor | Sorunu tarif ediyor, çözmüyor |
| **2 · Gözlemciyle telafi**: DOB / ESO çalışmaları (Wang 2024, Horng 2006) | Boşluğu bozucu gözlemcisiyle telafi ediyor | Yerçekimi yok |
| **3 · Motor sinyaliyle ölçüm**: Gebler–Holtz 1998 (IECON), Ruderman–Iwasaki 2016 (TIE), Giovannitti 2022 (JIM) | Kola sensör koymadan, tork darbesiyle ya da gözlemciyle boşluğu / dişli torkunu kestiriyor | Kolun hangi yüzde durduğunu kestirmiyor |
| **4 · Kalıcı hatayı düzeltme**: Neubauer 2015 (Mech. Sci.) | Motor torkunun işaretinden yüzü seçip hedefe ofset ekliyor | Tork = 0 iken (tam 180°'de) tanımsız |

**Patentler.** Sanayi yüz sorusunu ya donanımla çözüyor (yaylı ya da makas dişli, ikinci motor, çıkış tarafında enkoder) ya da yüzü komuttan *varsayan* kurallarla: Toyoda 1993 (yerçekimi torkunun işareti, değilse hareket yönü), Lenze 2019 (tork sıfır geçişlerini sayma), Panasonic 2024 başvurusu (yerçekimi küçükken yüzü hız yönünden alma). Hiçbiri yüzü çalışma sırasında, yalnız motor sinyalleriyle kestirmiyor.

**Boşluk.** Yerçekimi torku sıfırken temas yüzünü **kola sensör koymadan, yalnız motor akımı ve motor açısıyla** bulan bir çalışma bulunamadı. Yeni bir parça icat edilmedi: 3. gruptan tork gözlemcisi ve küçük tork darbesi fikri, 4. grubun kuralının çalışmadığı noktaya uygulandı.

| Parça | Literatürde | Bu projede |
|---|---|---|
| Motor tarafı döngü + açıya göre ofset tablosu | Biliniyor (Neubauer 2015) | Temel olarak kullanılıyor |
| 180°'de yüz kestirimi, yalnız motor sinyalleriyle | **Bulunamadı** | **Ana katkı** |
| Boşluk ve dişli sertliğinin çevrim içi tanılanması | Kısmen yapılmış (Giovannitti 2022) | Kapsam dışı, bir kez ölçülüyor |

## 3. Yöntem

<p align="center"><img src="assets/solution_block.svg" width="900" alt="Blok şema: ofset tablosu, kontrolcü, sürücü, motor, dişli boşluğu, kol; yüz kestirici motor sinyallerinden yüzü kestirip ofset tablosuna veriyor"></p>

<p align="center"><i>Yeşil blok katkı (yüz kestirici). Turuncu blok sorunun kaynağı. Kol açısı sensörü (kesik çizgi) kontrol döngüsünde yok, yalnız doğrulama için.</i></p>

Motorun gideceği açı: $\varphi_{ref} = \theta_{ref} + s \cdot r + mg\ell\sin\theta_{ref}/K_s$. Burada $s = \pm 1$ kolun yaslandığı yüz, $r$ boşluğun yarısı. 10–175°'de $s$ yerçekiminin işaretinden belli; 180° çevresinde yüz kestirici seçer:

1. **Olay yakalama:** kol boşluğun öbür yüzüne çarparsa bu çarpma motor torkunda iz bırakır; motor tarafı **tork gözlemcisi** bunu yakalar.
2. **Yoklama:** çarpma görünmeyecek kadar küçükse motora **küçük bir tork itişi** verilir ve kolun hangi yüzde olduğu yoklanır (yazılım benzetmesiyle: cevap gelmeyince gönderilen "ping").
3. **Yumuşak geçiş:** ofset, yüz değişince basamakla değil rampayla değişir.

Tam 180° istekleri kolun geldiği tarafa göre 179,5° / 180,5°'ye kaydırılır: yüz kusursuz bilinse bile tam 180°'de yerçekimi işaret değiştirdiği için kol karşı yüze düşebiliyor. Bu yöntemin bir sınırı.

## 4. Sonuçlar

| 42 / 42 | 3° → 0,2° | 0 / 114 | 4 µs |
|:---:|:---:|:---:|:---:|
| 180° çevresindeki senaryoların hepsi başarılı (basit yöntem: 42'de 20) | kol yanlış yüzde kaldığında kalıcı hata | açı × kazanç taramasında boşluk salınımı (motor tarafı döngü) | algoritmanın ESP32'de bir adımı (1 kHz döngü) |

<p align="center"><img src="assets/results_42scenarios.png" width="900" alt="presentation_demo çıktısı: üç senaryoda basit yöntem ve yüz kestirici"></p>

<p align="center"><i><code>presentation_demo</code> çıktısı (gerçekçi koşul: motor milinde AS5600, 1 kHz, sensör gecikmesi ve gürültüsü, sürtünme). Üst: kol açısının hedeften sapması, kırmızı basit yöntem, mavi yüz kestirici, noktalı çizgiler ±0,5° başarı bandı. Alt: gri gerçek temas yüzü (kol sensöründen, yalnız hakem), mavi kestiricinin tahmini.</i></p>

| Çalışma | Sonuç |
|---|---|
| Belirsiz bant | Kol yanlış yüze yalnız 180°'nin ±1°'si içinde düşüyor. Orada kolu tutan tork sürtünmenin onda biri, bu yüzden akımın işaretine bakmak işe yaramıyor |
| Donanıma uygunluk | Motor arka miline AS5600 (kol tarafında 0,003°; motorun kendi 0,27°'lik enkoderi yetmiyor), 1 kHz, sensör gecikmesi ve gürültüsü, INA228 akım gürültüsünün ≈ 20 katı, gerilim sürüşü: hepsinde 42/42 |
| Dayanıklılık | Yük ve dişli sertliği ±%20, boşluk ±%10, sürtünme ×0,5–1,5 tek başına sonucu değiştirmiyor |
| Doğrulama | Dijital ikiz Simscape fiziksel modeliyle karşılaştırıldı; algoritma C++'a çevrildi, ESP32'de 84 senaryoda MATLAB'la birebir aynı kararları veriyor |

Başarı ölçütü (H7): son 1 s ortalama hata ≤ 0,5°, en büyük hata ≤ 1°, kol doğru yüzde.

## 5. Genişletilmiş değerlendirme

Son turda yöntem önceki çözümlerle karşılaştırıldı ve bilerek zorlandı. Ayrıntılar ve bütün sayılar: [`notes/simulation_B1_B3.tr.md`](notes/simulation_B1_B3.tr.md). Betikler ve günlükler: [`simulation/7_comparison/`](simulation/7_comparison/).

| Çalışma | Soru | Sonuç |
|---|---|---|
| **B1** · patent kuralları | Patentlerdeki kurallar (yüzü komuttan ya da tork işaretinden *varsayan* Toyoda, Lenze ve Panasonic türü) bunu zaten yapıyor mu? | Sürtünmeli dişlide en iyi ayarlı kural 120/210, önerilen yöntem 210/210. **Sürtünmesiz dişlide kurallar da 210/210:** katkı yalnız sürtünmeli dişlide geçerli. ESP32'de PIL ile aynı sonuç |
| **B1-L** · akademik yöntemler | Literatürdeki yalnız motor sinyalli kestiriciler ne yapıyor? | Sürtünmeli dişlide momentum gözlemcisi 138/210 (eşik sürtünmeye eşitlenince 186), STA çarpma dedektörü 71, Neubauer'in tork işareti kuralı 96, önerilen 210. Yoklama AS5600 ile sonucu değiştirmiyor; kaba enkoderde ve yanlış başlangıçta güvenlik ağı oluyor |
| **B2** · mekanik ön yük | Makas dişli kestirimi gereksiz kılar mı? | Ön yük belirsizliği yok etmiyor, başka açılara taşıyor. Küçük ve orta ön yük, ön yüksüz durumdan da kötü. Ancak motor anma torkunun ≈ %73'ünü aşınca tutuyor, o zaman da sürtünme bedeli bozuyor (μ 0,5'te 1041/3888). Ön yüksüz kestirici 3879/3888 |
| **B1-M** · modelde olmayan etkiler | Gerçek dişlideki bilinmeyen etkiler yöntemi bozar mı? | AS5600 doğrusalsızlığı ve Stribeck biçimi zararsız (210). Cogging 0,25 F_c'de 186, 0,5 F_c'de 66: bütün yöntemler çöküyor. Boşluğun açıya göre ±%40 değişmesinde 84. Birkaç orta düzey hata birlikte: 123/210 |
| **B1-G** · net torku sıfıra yakın eklemler | Yatay eklem, karşı ağırlıklı ve yay dengeli kolda ne olur? | Kolu bir yüze bastıran net tork yoksa kestirilecek yüz de yok: yatay eklemde **hiçbir yöntem çalışmıyor**. Tek motorla kontrol yoluyla ön yük de kurulamıyor (sayıyla gösterildi). Net tork olduğu sürece (karşı ağırlık, dış yük) yöntem çalışıyor |
| **B3** · aşınma izleme | Boşluk zamanla büyürse yalnız motor sinyaliyle izlenebilir mi? | Kol dik aşağıdayken iki yönlü yavaş tam geçiş boşluğu ±0,05–0,2° ölçüyor. Boşluk %50 büyüyünce sabit tablo 3–6/12, izlemeli 12/12. Zayıf nokta sürtünme bilgisi: yanlışsa ölçüm kendini güvenli biçimde kapatıyor |

<p align="center"><img src="simulation/7_comparison/b1_comparison.png" width="900" alt="B1: patent kuralları ile önerilen yöntemin karşılaştırması"></p>

<p align="center"><i>B1: sürtünmeli ve sürtünmesiz ikizde patent kuralları ile önerilen yüz kestirici.</i></p>

## 6. Dijital ikiz ve gömülü gerçekleme

Dijital ikiz dört ayrı modelle kuruldu ve birbiriyle karşılaştırıldı: MATLAB betiği (`arm_sim.m`), Simulink blok modeli, Simscape fiziksel modeli (motorun elektrik tarafıyla birlikte) ve Simscape Multibody 3B modeli. Aşağıdaki komutlar `simulation/simulink` klasöründe çalıştırılır.

### 6.1 Mekanik yapı (Simscape Multibody, 3B)

<p align="center"><img src="assets/mb_3d_view.png" width="560" alt="Simscape Multibody 3B görünüm: motor gövdesi, rotor, kol ve uç kütlesi"></p>

<p align="center"><i>Motor gövdesi, rotor (motor açısı φ), 15 cm kol ve uç kütlesi; yerçekimi aşağı. Açı tanımı: 0° kol sarkık, 90° yatay, 180° dik yukarı. Dişli boşluğu rotor ile kol eklemi arasında.</i></p>

`open('mb_arm_model.slx')` modeli açar; `mb_animation(5)` Mechanics Explorer'da koşturur (arayüzlü MATLAB gerekir).

<details>
<summary><b>Multibody modelinin blok şeması</b></summary>

<p align="center"><img src="assets/mb_arm_model__top.png" width="900" alt="mb_arm_model blok şeması"></p>

<p align="center"><i>Alt kısım 3B mekanizma (dünya çerçevesi, rotor ve kol için iki döner eklem, rotor diski, kol, uç kütlesi, gövde). Ortada yeşil 1B mekanik ağ (dişli boşluğu, sönümler, tork kaynakları), 3B dünyaya bağlı. Sağ üstte ayrık zamanlı kontrolcü ve sensör modeli, yük bloğu.</i></p>
</details>

### 6.2 Fiziksel model (Simscape)

<p align="center"><img src="assets/sm_arm_model__top.png" width="900" alt="sm_arm_model: Simscape fiziksel modeli"></p>

<p align="center"><i>Yeşil çizgiler mekanik bağlantılar: JM motor rotoru, <b>dis</b> dişli boşluğu (sert durdurucu: boşluk + dişli sertliği + temas sönümü), JL kol, bM / bL sürtünme ve sönüm, açı ölçerler. Sağda kontrolcü ve yük (yerçekimi torku) blokları.</i></p>

`open('sm_arm_model.slx')`

### 6.3 Elektrik tarafı (Simscape, gerilim sürüşü)

<p align="center"><img src="assets/sm_motor_model__top.png" width="900" alt="sm_motor_model: motorun elektrik tarafı eklenmiş Simscape modeli"></p>

<p align="center"><i>Aynı model, motorun elektrik devresiyle: mavi çizgiler elektrik (kaynak → akım ölçer → DC motor: sargı direnci, endüktans, zıt EMK). Sağ altta sürücü (DRV8874 akım sınırıyla gerilim sürüşü) ve gürültülü akım ölçümü (INA228 modeli).</i></p>

`open('sm_motor_model.slx')`

### 6.4 Blok modeli (Simulink)

<p align="center"><img src="assets/arm_model__top.png" width="820" alt="arm_model: Simulink blok modeli"></p>

<p align="center"><i>Tesis (iki kütle + boşluk + yerçekimi), sensör (nicemleme, gecikme, gürültü) ve kontrolcü ayrı bloklar. Betikle aynı denklemleri ve aynı çözücüyü kullanıyor.</i></p>

`open('arm_model.slx')`

### 6.5 Modeller birbirini doğruluyor

<p align="center"><img src="assets/overlay.png" width="900" alt="Betik, Simulink ve Simscape modellerinin üst üste zaman yanıtları"></p>

<p align="center"><i>Aynı iki koşulda betik, Simulink ve Simscape eğrileri üst üste. Alt satır farkı gösteriyor: Simulink − betik tam sıfır, Simscape − betik en çok 0,89° (8 s sonunda, kalıcı salınımda) ve 0,029°.</i></p>

### 6.6 İkizde sanal tanılama deneyi

<p align="center"><img src="assets/D3_Ks.png" width="900" alt="İkizde tanılama deneyi: kol taraması, dişli sapması ve sapma-tork ilişkisi"></p>

<p align="center"><i>Düzenek için tasarlanan bir tanılama deneyi ikizde koşuldu: kol 20–160° arasında yavaşça taranıyor, yerçekimi torku değiştikçe dişli sapması (φ − θ) değişiyor. Eğimden dişli sertliği, kaymadan boşluk çıkıyor; gerçekçi sensörle sertlik ≈ %1 hatayla bulunuyor. Sürtünme, boşluk ve temas sönümü tanılaması da aynı biçimde sınandı.</i></p>

### 6.7 ESP32 gerçeklemesi

Kontrolcü, gözlemci ve yüz kestirici C++'a çevrildi ([`firmware/src/control.cpp`](firmware/src/control.cpp)) ve ESP32'de 1 kHz'te koşuyor (adım başına ≈ 4 µs). PIL kipinde kart, seri protokol üzerinden MATLAB ikiziyle adım adım eşzamanlı koşuyor ([`simulation/6_esp32/`](simulation/6_esp32/)): 84 senaryoda kart ile MATLAB aynı kararları verdi. İkizin kendisi de kartta gerçek zamanlı koşturuldu (42/42, döngü bütçesinin %19'u).

### 6.8 Donanım mimarisi (tasarlandı, kurulmadı)

<p align="center"><img src="assets/architecture_hardware.svg" width="900" alt="Donanım mimarisi: güç ve mekanik yol, ölçüm, kontrol ve kayıt"></p>

<p align="center"><i>Üst sıra güç ve mekanik yol (adaptör → DRV8874 → INA228 → motor → boşluk kaplini → kol mili → kol). Orta sıra ölçüm: motor arka milinde AS5600 (kontrolcünün gördüğü), TMP117 sıcaklık, kol milinde AS5600 (yalnız doğrulama). Alt sıra ESP32 1 kHz kontrol döngüsü ve bilgisayar.</i></p>

## 7. Sınırlar ve açık kalanlar

Proje Kasım 2026 sonunda **benzetim çalışması olarak kapatıldı**. Donanım siparişi verilmedi, gerçek dişlide deney yapılmadı. Bu yüzden aşağıdaki her sonuç bir benzetim sonucu ve fiziksel düzenekte doğrulanmadı.

**Elde edilenler**
- **Problemin tanımı ve ölçüsü:** kol dik yukarıda (ve dik aşağıda) yerçekimi ön yükü kayboluyor; yanlış yüz ≈ 3° kalıcı hata bırakıyor; belirsiz bant 180°'nin ±1°'si.
- **Literatür ve patent taraması:** bu yüzü çevrim içi, yalnız motor sinyalleriyle kestiren bir çalışma bulunamadı. Açık daraldı ama kapanmadı.
- **Yüz kestirici** (olay yakalama + yoklama + yumuşak geçiş): sürtünmeli ikizde 42/42 ve 210/210; en iyi patent kuralı 120/210, literatürdeki en iyi kestirici 186/210.
- **Gömülü gerçekleme:** C++ kodu ESP32'de 1 kHz'te koşuyor, MATLAB ile aynı kararları veriyor.
- **Dijital ikiz:** betik, Simulink ve Simscape modelleri birbirini doğruluyor; tanılama deneyleri ikizde sınandı.
- **Ek yöntem:** boşluğun zamanla büyümesini (aşınma) yalnız motor sinyaliyle izleyen tam geçiş yoklaması (B3).

**İşe yaramadığı ya da sınırlı kaldığı yerler**
- **Sürtünmesiz dişlide katkı yok:** basit tork işareti kuralı da tam başarılı. Katkı yalnız sürtünmeli dişlide.
- **Tam 180° düzeltilemiyor:** yüz bilinse bile kol karşı yüze düşebiliyor; istekler 179,5° / 180,5°'ye kaydırılıyor.
- **Net torku sıfır eklemler:** yatay ya da tam dengelenmiş eklemde kolu bir yüze bastıran tork yok, kestirilecek yüz de yok. Tek motorla kontrol yoluyla ön yük kurulamıyor.
- **Sürtünme bilgisine duyarlı:** sürtünme 1,5 kat fazla tahmin edilirse sonuç 210/210'dan 159/210'a düşüyor.
- **Model dışı etkiler:** güçlü cogging (≥ 0,5 F_c) bütün yöntemleri çökertiyor; birkaç orta düzey hata birlikte olunca sonuç 123/210'a iniyor.
- **Mekanik ön yük de çözüm değil:** makas dişli ancak çok büyük ön yükle (anma torkunun ≥ %73'ü) tutuyor, o zaman da sürtünme bedeli sonucu bozuyor.

**Yapılmayanlar**
- Fiziksel düzenek, tanılama ve 180° deneyleri. Benzetim sonuçlarının gerçek dişlide geçerli olup olmadığı bilinmiyor.
- Makas dişli ön yükünün zamanla gevşemesi senaryosu.
- B3'te temas eşiğinin çevrim içi uyarlanması (sürtünme duyarlılığına önerilen çare).
- Yatay ya da dengelenmiş eklemde hedefe hep aynı yönden yaklaşma. Önerildi, denenmedi.

**Değerlendirme.** Araştırma her zaman temiz bir olumlu sonuçla bitmiyor. Burada yöntem dar ama gerçek bir köşe durumunu (sürtünmeli dişli, kol dik yukarıda) benzetimde çözüyor; aynı benzetimler yöntemin nerede işe yaramadığını da açıkça gösterdi. Fiziksel doğrulama yapılmadığı için sonuçlar bir tasarım çalışması olarak okunmalı.

## 8. Kendin çalıştır

**Gereken:** MATLAB (R2026b ile denendi). `presentation_demo` için ek araç kutusu gerekmez. Modelleri açmak için Simulink ve Simscape (+ Simscape Multibody) gerekir.

**Adım 1: kodu indir**

- **ZIP ile:** yeşil **Code** düğmesi → **Download ZIP** → ZIP'i aç. Klasörün adı `dc-motor-robot-arm-main` olur.
- **Git ile:**
  ```bash
  git clone https://github.com/SafakSahinn/dc-motor-robot-arm.git
  ```

**Adım 2: MATLAB'da gösterimi çalıştır**

```matlab
cd(fullfile(getenv('USERPROFILE'), 'Downloads', 'dc-motor-robot-arm-main', 'simulation', '5_planning'))
presentation_demo
```

Yolu kendi indirdiğin yere göre değiştir ya da MATLAB'ın **Current Folder** panelinde `simulation/5_planning` klasörüne gidip `presentation_demo` yaz.

> **Windows notu:** "Tümünü ayıkla" ZIP'i çoğu zaman iç içe iki klasöre açar (`dc-motor-robot-arm-main\dc-motor-robot-arm-main\...`). `cd` hata verirse klasör adını iki kez yaz.

**Beklenen çıktı** (≈ 10 sn):

```text
=== Yüz kestirici gösterimi: 42 senaryo, AS5600 + 1 kHz + gecikme + gürültü, sürtünmeli ikiz
  Basit yöntem (akımın işareti)    : 20 / 42 senaryo geçti   (en kötü kalıcı hata 3.24°, 3 s)
  Yüz kestirici (olay + yoklama)   : 42 / 42 senaryo geçti   (en kötü kalıcı hata 0.21°, 3 s)
```

ve [Sonuçlar](#4-sonuçlar) bölümündeki gibi 6 grafikli bir şekil açılır.

**Diğer giriş noktaları**

| Ne | Dosya | Nasıl |
|---|---|---|
| Gösterim (yukarıda) | [`simulation/5_planning/presentation_demo.m`](simulation/5_planning/presentation_demo.m) | `presentation_demo` (dosya yazmaz) |
| README animasyonlarını yeniden üret | [`simulation/5_planning/presentation_animation.m`](simulation/5_planning/presentation_animation.m) | `presentation_animation` (≈ 1 dk, `assets/` içindeki dosyaların üstüne yazar) |
| Diğer README şekillerini yeniden üret | [`simulation/readme_figures/`](simulation/readme_figures/) | `model_screenshots`, `overlay_data` + `python overlay_plot.py`, `ident_figure`; `7_comparison/` içinde `b1_figure`, `simulink/` içinde `mb_frames` |
| Dijital ikizin çekirdeği | [`simulation/arm_sim.m`](simulation/arm_sim.m) | `edit ../arm_sim.m` |
| Simulink / Simscape modelleri | [`simulation/simulink/`](simulation/simulink/) | `open('../simulink/sm_arm_model.slx')` |
| Genişletilmiş değerlendirme (B1–B3) | [`simulation/7_comparison/`](simulation/7_comparison/) | betikler ve `*_log.txt` sonuç günlükleri |
| ESP32 yazılımı | [`firmware/`](firmware/) | PlatformIO projesi |

> Araştırma betikleri (`face_estimator`, `mode1_estimator`, B1–B3 taramaları) uzun sürer ve günlük dosyalarının üstüne yazar. Hızlı bakış için `presentation_demo` kullan.

## 9. Dosya yapısı

Dosya ve klasör adları İngilizce; kod yorumları ve konsol çıktıları Türkçe. `notes/` içindeki çalışma notlarının her biri iki dilli: İngilizcesi `<ad>.md`, Türkçesi `<ad>.tr.md`.

```
dc-motor-robot-arm/
├── README.md, BENIOKU.md      # bu sayfa (İngilizce / Türkçe)
├── docs/                      # proje web sitesi (GitHub Pages; görseller docs/img'de kopya)
├── assets/                    # README'deki görseller ve animasyonlar
├── simulation/
│   ├── arm_sim.m              # dijital ikiz: iki kütle + boşluk + yerçekimi + kontrol + sensörler
│   ├── setup_options.m        # düzenek parametre setleri (her yerde 'D' düzeneği kullanılıyor)
│   ├── parameters.m           # temel fiziksel parametreler
│   ├── classify_regime.m      # bir koşuyu sınıflandırır (oturdu, salınıyor, kayıyor)
│   ├── 5_planning/            # yüz kestirici: belirsiz bant, üst sınır, kestirici, dayanıklılık, gösterim
│   ├── 6_esp32/               # seri protokol, PIL, kart üstü ikiz
│   ├── 7_comparison/          # genişletilmiş değerlendirme B1–B3 (patent, literatür, ön yük, aşınma)
│   ├── readme_figures/        # kalan README şekillerinin betikleri
│   └── simulink/              # Simulink / Simscape / Multibody modelleri ve karşılaştırmalar
├── firmware/                  # ESP32 C++ kodu (kontrolcü, gözlemci, yüz kestirici, protokol)
├── notes/                     # çalışma notları (İngilizce + Türkçe *.tr.md): çerçeve, mimari, ESP32, deney protokolü, B1–B3
├── literature/                # sorgular, tarama özetleri, okuma notları, patent taraması
└── matlab/, latex/, figures/  # temel model (ek)
```

---

## Ek: temel model

<details>
<summary>Başlangıç noktası: dişli kutusu olmadan doğrudan DC motorla sürülen tek eklemli kolun doğrusal olmayan durum uzayı modeli</summary>

Motor değerleri CTMS kılavuzundaki örnek motordan alındı [1]. Açı $\theta$ dik aşağıdan ölçülüyor: $\theta = 0$ kol sarkık, $90^\circ$ yatay, $180^\circ$ dik yukarı.

![Fiziksel şema](figures/model_schematic.png)

**Durumlar, giriş, çıkış:** $x_1 = \theta$ (kol açısı), $x_2 = \dot\theta$ (açısal hız), $x_3 = i$ (sargı akımı), $u = V$ (motor gerilimi), $y = \theta$. Üç durum, bir giriş, bir çıkış: SISO, doğrusal olmayan ($\sin\theta$ yüzünden), zamanla değişmeyen.

**Hareket denklemleri** (motor denklemleri [1]'den, yerçekimi terimi Hespanha'nın ters sarkaç örneğindeki gibi [2]):

$$J\ddot\theta = K i - b\dot\theta - mg\ell\sin\theta, \qquad J = J_m + m\ell^2, \qquad L\frac{di}{dt} = V - R i - K\dot\theta$$

**Durum uzayı biçimi:**

$$\dot x_1 = x_2, \qquad \dot x_2 = \frac{K x_3 - b x_2 - mg\ell\sin x_1}{J}, \qquad \dot x_3 = \frac{u - R x_3 - K x_2}{L}, \qquad y = x_1$$

| Parametre | Anlamı | Değer |
|---|---|---|
| $J_m$ | rotor eylemsizliği | 0,01 kg·m² |
| $b$ | sürtünme katsayısı | 0,1 N·m·s |
| $K$ | motor sabiti ($K_t = K_e$) | 0,01 N·m/A |
| $R$, $L$ | sargı direnci, endüktansı | 1 Ω, 0,5 H |
| $m$, $\ell$ | uç kütlesi, kol uzunluğu | 0,05 kg, 0,1 m |
| $J$ | toplam eylemsizlik $J_m + m\ell^2$ | 0,0105 kg·m² |

Sayısal olarak: $\dot x_2 = 0.952\,x_3 - 9.52\,x_2 - 4.67\sin x_1$ ve $\dot x_3 = 2\,u - 2\,x_3 - 0.02\,x_2$. Kolu yatay tutmak $mg\ell/K \approx 4,9$ A, dururken ≈ 4,9 V gerektiriyor; 12 V besleme rahatça yetiyor.

![Blok diyagram](figures/model_block_diagram.png)

**90°'de doğrusallaştırma.** Denge noktası $x^{eq} = (\theta_0, 0, 4.9\sin\theta_0)$, $u^{eq} = 4.9\sin\theta_0$ V. 90°'de Jacobian'daki tek duruma bağlı terim $-4.67\cos x_1$ sıfırlanıyor:

$$A = \begin{bmatrix} 0 & 1 & 0\\ 0 & -9.52 & 0.952\\ 0 & -0.02 & -2\end{bmatrix}, \qquad B = \begin{bmatrix} 0\\ 0\\ 2\end{bmatrix}, \qquad C = \begin{bmatrix} 1 & 0 & 0\end{bmatrix}$$

Özdeğerler $0$, $-9.52$ ve $-2.00$: bu noktada yerçekiminin kolu geri çeken etkisi kayboluyor.

**Açık çevrim benzetimi.** Sabit denge gerilimiyle (4,905 V) 80°'den bırakılan kol 90°'ye doğru çok yavaş yaklaşıyor, 90°'de bırakılan kıpırdamıyor, 100°'den bırakılan uzaklaşıp tam tur atıyor ve 90°'ye (450°) geri geliyor. Masanın kenarındaki bir bilye gibi: sabit gerilim kolu 90°'de tutmaya yetmiyor, geri besleme gerekiyor. Gerçek düzenekte dişli kutusu olacağı için model, ana projede kullanılan boşluklu iki kütleli modele genişletildi.

![Açık çevrim cevabı](figures/model_open_loop.png)

```matlab
cd matlab
open_loop      % ode45 açık çevrim benzetimi + özdeğerler
animation      % 2B kol animasyonu -> figures/model_animation.gif
```
</details>

## Kaynaklar

1. B. Messner, D. Tilbury, R. Hill, *Control Tutorials for MATLAB and Simulink*, "DC Motor Speed: System Modeling", University of Michigan.
2. J. P. Hespanha, *Linear Systems Theory*, Princeton University Press, 2009.
3. Neubauer, Gattringer, Müller, Steinhauser, Höbarth, "A two-stage calibration method for industrial robots with joint and drive flexibilities," *Mechanical Sciences*, 6, 191–201, 2015.
4. M. Ruderman, M. Iwasaki, "Sensorless torsion control of elastic-joint robots with hysteresis and friction," *IEEE Trans. Ind. Electron.*, 63(3), 1889–1899, 2016.
5. M. Ruderman, L. Fridman, "Model-free sliding-mode-based detection and estimation of backlash in drives with single encoder," *IEEE Trans. Control Syst. Technol.*, 28(2), 812–818, 2020.
6. D. Gebler, J. Holtz, "Identification and compensation of gear backlash without output position sensor in high-precision servo systems," *IECON '98*, cilt 2, 662–666, 1998.
7. Giovannitti, Nabavi, Squillero, Tonda, "A virtual sensor for backlash in robotic manipulators," *J. Intelligent Manufacturing*, 33, 1921–1937, 2022.
8. A. Ghaffari, E. Mohammadiasl, "Calculating the frequency of oscillation for servo axes distressed by clearance or preloading," *IEEE/ASME Trans. Mechatronics*, 18(3), 2013.
9. Patentler: Toyoda JPH07200018A (1993), Lenze US12259034B2, Comau US11602838B2, KUKA DE102017211549A1, Panasonic WO2026074901A1.

Tam liste ve okuma notları: [`literature/reading_notes.md`](literature/reading_notes.md).

---

**Şafak Şahin** · 2026
