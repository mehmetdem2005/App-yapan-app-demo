# Mühendislik kaydı

[Proje listesi](README.md) · [Harita tasarımı](../ada-fethi/docs/MIMARI-KARARLARI.md) · [Test komutları](../ada-fethi/OTONOM.md)

## Birlikte geliştirme

Agentic Engineering (ajan destekli mühendislik) için her küçük değişiklikte sorunu ölç, iki uygulanabilir seçeneği aynı ölçütlerle karşılaştır, öneriyi ve maliyeti açıkla. Kullanıcı kritik kararı verir. Ardından küçük değişiklik, test, görsel inceleme ve kayıt gelir. Terimleri ilk kullanımda Türkçe açıkla. Kullanıcının sistemi öğrenebilmesi için hangi dosyanın hangi davranışı neden değiştirdiğini örnekle anlat.

### Açık kararlar

| Karar | Seçenekler ve etkisi | Durum |
|---|---|---|
| Hedef cihaz ve bütçe | Redmi Note 8 Pro, Çin sürümü, 8 GB RAM, 128 GB depolama. 1280×720, 60 FPS (saniyede kare), 16,67 ms. | Kullanıcı seçti · 12.12.2026 · [Cihaz ölçümü açık](14-performans/MOBIL.md) |
| Hareket 03 | Kullanıcının istediği koşu, kamera geçişi ve sol bilek düzeltmeleri [denendi](04-hareket/KOSU-03.md). | Denemeyi M açar. Normal dal ve varsayılan değişmedi. |
| Hareket 02 | Kullanıcının istediği göz kamerası, el, diz ve yürüyüş düzeltmesini gözlem sahnesinde karşılaştır. [Deney ve geri alma](08-goz-kamerasi/HAREKET-02.md) | Karşılaştırmada `--adim02` ile açılır. Varsayılanı ve normal dalı değiştirme onayı açık |
| Dönüş mimarisi | [A · Dönüş örneği veya B · Denetleyiciyi önce ayır](02-mimari/VERI-AKISI.md) | A önerildi · Onay bekliyor |
| Kazı kapsamı | Kıyı yüksekliği, ada genelinde yükseklik veya hacimsel arazi. Mağara ve altı oyulan biçimler hacimsel çözümde bellek, ağ ve çarpışma maliyetini büyütür. | Kıyı önceki tasarım, genişletme açık |
| Motor ve çizim | Çalışan sürüm Godot 4.7.2 GL Compatibility (uyumluluk çizicisi). Eski belgede 4.8 Mobile (mobil çizici) hedefi var. Geçiş için eş cihaz karşılaştırması gerekir. | Onay bekliyor |
| Görsellik | Parıltı, yansıma, aydınlatma, gölge, sis, su, son görüntü işlemleri ve pahalı efektler. Maliyet, kapatma yolu ve örnek kare sun. | Her kritik değişiklikten önce sor |
| Veri ve yayın | Ağ sahipliği, sunucu maliyeti, kayıt biçimi, harita geçişi, büyük klasör taşıması, yeni bağımlılık, normal dala birleştirme veya yayın. | Önceden sor |

Karar kaydı alanları — tarih, problem, seçenekler, ölçüm, öneri, risk, geri alma, kullanıcının açık yanıtı, uygulanan sürüm. Sessizlik onay sayılmaz.

## 12.12.2026 · Kuzgun 10

[Kaynak ve ölçümler](11-dunya/README.md). İlk çift dokulu deneme fazla parlak ve farklı taneliydi. Kullanıcı düzeltmesinden sonra tek tarama kullanıldı. Nem rengi değiştirir, tanelerin konumu korunur. Kıyı mesafesi Blender üretiminde hesaplanır. Android testinde son geçerli kaynak ab8761b. Önceki 09 uygulaması ayrı kimlikle yeniden açılabilir.

## 12.12.2026 · Kuzgun Limanı 09

[Ölçüm ve kararlar](11-dunya/README.md). Android test paketinde platforma özel açılış sahnesi Kuzgun Limanı. Masaüstü Kırılmış Burun varsayılanını kullanır. Android özelliği verilen yerel test paketinde açılış yolu doğrulandı. Ayrı uygulama kimliği manuel09. 09 arazi taslağı tek renk malzemeli, boyama haritası olmayan sahnede çim üretimi atlanır. 08'e dönmek için 633cfc7 değişikliğini geri al. Android cihaz ölçümü ve doku seçimleri bekliyor.

## 12.12.2026 · Manuel 08

Kullanıcı karakter fiziğinin ve gölgelerin kapanmasını, yukarı ve aşağı bakışın genişlemesini istedi. [Kapsam ve sonuçlar](11-dunya/README.md). Bağımsız incelemede ayakların eğimde toprağa girebilmesi saptandı. İki ayrı zemin ışını yerine hareket sırasında tek örneğin normalinden ortak taban düzlemi türetildi. Sıfır girdide sorgu atlanır. İskelet animasyonu çalışır. Ağaç, çevre ve kamera için dünya sorguları korunur. Geri dönüşte önce d6d1f86, sonra 1ca04e8 tersine çevrilir. Yeni arazi yüzeyleri Blender önizlemesi aşamasındadır.

## 12.12.2026 · Manuel 07 düğmeleri

Kullanıcı sağ üstteki düğmelere dokunamadığını bildirdi. [Dokunma deneyi](12-yapay-zeka/README.md) büyüyen düğmeleri ve ortak koordinat hesabını doğrular. Android test imzaları her derlemede değiştiği için 07 ayrı uygulama kimliğiyle kurulur. Geri alma için gözlem dalında be417a6 değişikliğini tersine çevir.

## 12.12.2026 · Manuel Android paketi

Kullanıcı doğrudan oynamak istedi. [Deney ve test](12-yapay-zeka/README.md) gözlem dalı içindir. Her Android derlemesinde ayrı test imzası üretildiğinden eski paketin üzerine kurulum reddedilebiliyordu. Ayrı uygulama kimliği eski testi silmeden kurulum sağlar ve iki sürüm ayrı depolama kullanır. Masaüstünde gözlem korunur. Android açılışında yapay zekâ başlatılmaz. Gözlem ve Manuel düğmeleri oturum içinde geçiş sağlar. Önceki paket ayarına dönüş için yalnız 5c41966 değişikliğini geri al. Normal dala aktarım yapılmadı.

## 12.12.2026 · Karaçam 06

Kullanıcı yürüyüşü erteledi, ağaç biçimini geliştirmeyi ve dokuları korumayı istedi. [Modül 05 kaydı](05-agac/KARACAM-06.md) uygulamayı, iki biçimin maliyetini, sınırları ve geri almayı açıklar. Tek biçimli ilk denemede yan yana ağaçlar çok benzer kaldı. İki ortak biçimle üçgen sayısı her uzaklıkta önceki bütçenin altında kaldı, uzak çizim için dört ek grup oluştu. Görsel kabul ve gerçek cihaz ölçümü açık. Normal dal, ışıklandırma ve fizik değişmedi.

## 12.12.2026 · Hareket 03 ve çalışma geçişi

[Sonuçlar ve kod yolları](04-hareket/KOSU-03.md). Seçim, aynı hareket girdileriyle görsel katmanı değiştirmek oldu. Daha geniş denetleyici veya fizik motoru değişikliği gerektiren bir kanıt çıkmadı. 01 seçimi ve uygulamanın yeniden başlatılması geri dönüş yoludur. M veya dokunmatik düğme 01 ile 03 arasında geçer. 02 yalnız komut satırı karşılaştırmasında tutuldu.

- Serbest kol, FK (ileri kinematik) ile üst kol ve ön kolun gerçek boylarını kullanır. İki elin bağlandığı iş pozlarında IK (ters kinematik) ve mevcut temas merkezi devralır. Düşey hareket için Hermite interpolation (uçlardaki hızları koruyan eğri geçişi) yalnız iki klibin 34–45 aralığında etkindir. İlk anahtarın öncesi, 45 ve sonrasıyla olay zamanları korunur.
- Göz kamerasına göre kolların poz etkisi ayrı karışır. Elle yönetilen takip kamerasına arazi ve ağaçlar için tek ışın sorgusu eklenir. Serbest el evresinde önceki üç geçişli el çözücüsü atlanır. Telefon bütçesi için çıkarım yapma.
- Bağımsız inceleme ilk bulguları verdi. Öncelik değişince yeni parmak, dirsek, bacak ve yürüyüş çalışması ertelendi. İleride aynı girdiyle çapraz yamaç, düz zemin, yan görünüm ve yakın plan parmak kıyaslaması gerekli. 03'teki hızlı koşu sayısını yürüme ritmi olarak kullanma. Otonom modda karakter yolculukta 2,17 m/sn, yükle 1,62 m/sn hedefliyor. Koşuyu sınamak için manuel deneme gerekir.
- Android test uygulaması her derlemede yeni imza alıyor. Paketin üstüne kurulabilmesi için kalıcı imza kararı, saklama ve geri dönüş tasarımı ayrıca kullanıcı onayına tabi.

## 12.12.2026 · Hareket 02 denemesi

Kullanıcı göz kamerasının aşırı bakışını, el ve bacak duruşunu önceliklendirdi. [Ölçümler ve komutlar](08-goz-kamerasi/HAREKET-02.md). Önceki A/B kararı yerinde dönüş için açık. Alt iskeletin dünya konumu ve oyun kurallarının sahibi değişmedi. Deneme ayrı bir ayar kaydetmez. Çalışmıyorken M ile çıkılır.

- Görsel akış, gerçek yatay yer değiştirme ve eğim → yürüyüş örneği → gövde ve ayak hedefleri → dirsek ve avuç → göz veya omuz kadrajı. Yüklemede iki elin desteği ayrı tutulur. Çalışma eğrisi kullandığı ağırlıkla serbest hareketi bastırır.
- Kod yolları `ada-fethi/moduller/` altında 03 anatomi, 04 hareket, 08 göz, 09 omuz, 13 Blender üretimi. Testler ve ölçüm eşikleri oyun paketinin dışında. Kamera konumu, arazi ve ağaçlara ek bir kısa ışın sorgusu yapabilir. Ön kol çözücüsü her iki el için en fazla üçer ek dirsek tahmini yapar. Hareket 01 bu hesaplamaları çalıştırmaz.
- Kamera için ayrı kol modeli seçilseydi bağımsız kadraj elde edilirdi. Ek model, çift poz ve el eşleştirme gerektirirdi. Aynı iskelet yaklaşımında gövdeye yakın kesilme ve açıya göre parmak teması görsel inceleme gerektirir. Telefon maliyetini ölçmeden varsayılan yapma.
- Sürekli denetim için temiz çıktı yolu ile `bash ADA-PLANI/04-hareket/denetle.sh /tmp/hareket02` çalıştır. Önceki 180° ölçüm penceresi eksik çevrim verdiğinde sıfır kayma raporlama. Pencereyi ve destek yönünü ayrı doğrula. Yeni bir eşik seçmeden önce aynı girdilerle iki sürümü kaydet.

## Çalışan kod ve önerilen sınırlar

- 02–05 · `scripts/island_demo.gd` hareket ve kamerayı yönetiyor. `scripts/woodcutter.gd` iskeleti çözüyor. `tools/forest_motion.py` Blender eğrilerini üretiyor. Eksik alanlar gerçek yürüyüş klipleri, dönüş geçişleri, bilek sınırları, kayma düzeltmesi ve temas dışı vücut çakışması.
- 06–10 · `scripts/touch_controls.gd` arayüzü çiziyor. Yeni ortak hedef sorgusu nesne kimliği, nokta, yüzey normali, erişim ve eylem döndürmeli. İmleç, kamera ve animasyon aynı sonucu okumalı.
- 11–12 · `scripts/pine_forest.gd`, `scripts/grass_field.gd`, `scripts/observer_brain.gd`. Gözlem zekâsı hareket isteği üretir. Oyun kurallarını tek başına değiştirmemeli.
- 16–20 · `scripts/camp.gd` gözlem prototipi. `scripts/game.gd`, `scripts/match.gd`, `scripts/world_view.gd` ayrı maç akışı. Gözlem sahnesindeki kazı, gemi ve çok oyunculu bütünleşmesi açık iş.

Dosya yolları ada-fethi dizinine göredir. Uygulama önerisi, onaydan sonra oyun modüllerini `ada-fethi/moduller/<numara>-<ad>/` altında planla aynı adla açmak. Gerektikçe sahne, kod, veri ve test alt klasörü ekle. 01 ve 15 belge olarak kalır. Önce mevcut girişleri testle koru, tek sorumluluğu çıkar, sahne yollarını ve dışa aktarımı doğrula. Eski çağrıları ancak kullanan bütün sahneler taşınınca kaldır.

## Hareket ve fizik deneyi

1. Kırılmış Burun, 191827 başlangıç değeri, aynı giriş kaydı ve aynı kamera rotası. Gözlem ve manuel sürüşte düz, eğimli, çapraz ve hareketli zemin. Yavaş çekimde topuk, ayak ucu, diz ve bileği izle.
2. Fizik güncellemesinde hız, eğim, ivme, destek ve platform hızını hesapla. Görsel kareler arasında tek ara değerleme uygula. Fizik gövdesi, animasyon kökü ve kamera aynı dönüşümü iki kez uygulamasın. Işın zemini bir kare kaybettiğinde temas eşikleri ve kısa geçiş kullan. Işın zeminin içinden başlıyorsa örnek konumunu düzelt.
3. Yürüme mesafesi ve adım fazını eşleştir. Basan tabanı desteğin yerel uzayında sakla. Kalçayı iki bacağın erişimi içinde tut. Açı sınırı aşılırsa adımı yenile. Zıplamada taban kilidini bırak. Hareketli güverteye geçişte yerel referansı değiştir.
4. Her iş klibinde hazırlık, ağırlık aktarımı, ana eylem, temas, sönüm ve toparlanma işaretleri kullan. İki kol meşgulken bakış, omurga, kalça, diz ve ayaklar da rol alır. Zorunlu temasta rastgele sapmayı sıfırla. Çeşitlilik için yorgunluk, zemin, yük ve önceki klibi dikkate al.
5. Kare başına tabanın desteğe göre kayması, hareketsizken dikey salınım, bilek açısı değişimi, el hedef hatası ve ilk görünür temas zamanı kaydedilir. Önceki testte hedef matematiksel olarak aynı noktaya kilitleniyor. Bağımsız kontrol için gerçek yüzey ve görünen el geometrisini de örnekle. Fiziksel animasyon ve Jolt (fizik motoru) ayarları karşılaştırma ve onaya tabidir.

### Blender hareket kapsamı

Önce altı kısa örnekle dene. Bekleme, kalkış, yürüyüş, duruş, dönüş ve yük taşıma. Daha önce konuşulan **106 klip** bir tahmin. Bekleme 12, yürüme 16, koşu 12, başlangıç ve duruş 12, dönüş 8, çömelme 8, eğim 8, sıçrama ve iniş 10, taşıma 12, denge 8. Sağ ve sol ayağı, yükü, temas penceresini ve kök mesafesini her klipte etiketle. Kopyalanan ritimleri, döngü dikişini ve sıkıştırma sonrası ayrışmayı denetle.

## Dünya, ağ ve performans

- Önceki tasarımda en çok 20 adalı, önceden hazırlanan haritalar var. Harita sürümü ve bütünlüğü girişte eşleşir. Alan yükleme ve boşaltma uzaklıklarını farklı tut. Sınırda ileri geri geçişte yeniden yükleme sayısını izle. Yakın çarpışmayı oyuncudan önce hazırla. Kaydedilmemiş değişiklikleri boşaltmadan önce güvenceye al.
- Bölgesel MultiMesh (toplu çizim), paylaşılan doku ve uzak temsil kullan. Fizik ve çizim ağını aynı arazi revizyonundan üret. Yalnız değişen parça ve etkilenen komşuları kuyruğa al. Hazırlık işini ölç, sahneye eklemeyi kare bütçesine yay. Yama güncellenirken oyuncunun eski ve yeni yüzey arasında düşmesini test et.
- Sunucuda kazı miktarı, envanter, kargo ve dolgu tek işlem zinciridir. İstemcide geçici görsel geri bildirim üret. Tekrarlanan işlem kimliği ikinci kez kaynak kazandırmamalı. Aynı sürümden yeniden bağlanan oyuncuya yalnız eksik değişiklikleri gönder. Kalıcı veri biçimini seçmeden kullanıcıya sor.
- Önerilen deneme hızları ana karakterde 60 Hz, uzaktaki görsel pozlarda 10–20 Hz, yüksek kalite denemesinde 30 Hz. Oyun kuralı ve sunucu sıklığını bu değerlerden bağımsız ölç. Gerçek cihazda ısınmış üç tekrar için ortanca, yüzde 95 ve 99 kare süresi, bellek zirvesi, ağ trafiği ve pil eğilimini yaz. Gündüz kıyısı, orman, inşaat ve kalabalık iskele rotalarını karşılaştır.
- Her değişikliğin kaydına giriş verisi, cihaz, çalışma süresi, önceki ve yeni sonuç, görsel dosya, kalan kusur ve geri dönüş sürümünü ekle. Hedefler ölçüm yapılana kadar öneridir.

## Deney günlüğü · 12.12.2026 · Hareket 01

- **Başlangıç** · `bbff897`, son oyun kodu `4e694ef`, Kırılmış Burun, başlangıç değeri 191827, 60 Hz fizik. Karakter `woodcutter.glb`. [Ölçüm raporu](14-performans/ILK-OLCUM.md) ve [yeniden çalıştırma](14-performans/olcum/README.md).
- **Kanıt** · 30/60/120 zamanlamaları, manuel 359 ve otonom 6.163 adımda ayrı ayrı eşleşti. 16 temas, 4 teslimat, kamera başına 240 kare. Dönüşte topuk 25,93 cm, yalnız ayak kemiğiyle hesaplanan kontrol noktası 25,72 cm yer değiştirdi. Bu iki en yüksek değer aynı örnekten çıkarılarak hata paylaştırılamaz.
- **Öncelik** · Yerinde dönüşte 166–204, yükle dönüşte 781–800, eğimde 1288–1306. İkinci deneyde kesim 5191–5196 arası ön kol yönü ve inşa 1088. adımda sol el hedefi. Bunlar yeni sürümde olay zamanıyla tekrar eşleştirilmeli.
- **Öneri** · [A seçeneği](02-mimari/VERI-AKISI.md) ile tek bir düzeltmeyi karşılaştır. Büyük dosya taşıması, denetleyicinin değiştirilmesi, ağ ve kayıt biçimi onaysız uygulanmayacak. [İki oyuncu örneği](17-ag/IKI-OYUNCU.md) tasarım düzeyinde.
- **Geri dönüş** · Araçlar oyun dizini dışında. Oyunda çalışmıyor. Önceki dosyalar Git geçmişinde. Başlangıç ham verisini ayrı sakla. Yeni ölçümü farklı klasöre yaz. Donanım ölçümü, hareketli platformlar ve gerçek iki istemci açık iş.

## Deney günlüğü · 12.12.2026 · Hareket 04

- [Teşhis ve yeniden çalıştırma](14-performans/teshis04/README.md) · Gözlem dalı 3b079ac, 03 oyun kodu 1b5d20f. Kırılmış Burun, 191827, Godot 4.7.2, Linux işlemci çizimi, 60 Hz sabit simülasyon. Beş hız, dört yüzey, yedi kontrollü varyant ve adada altı varyant. İki bağımsız çalıştırmanın sayısal özeti eşleşti. Bunlar telefon performansı verisi değildir.
- Kapsül 15.940 kontrollü ve 360 ada örneğinde aynı rotada. 18° çapraz zeminde ayak eğimi hedefini çıkarınca diz asimetrisi büyük ölçüde kayboldu. Öncelik animasyon katmanı. Hız, fizik motoru, ışıklar, model ve yayın için karar alınmadı.
- 04 yalnız harici kayıt aracında. Adada topuk ortanca 2,51 → 2,21 cm ve en yüksek 5,62 → 2,69 cm. 13 ve 11 basış. Düz koşu ortancası 2,26 → 2,42 cm. 284–299 arası frende dört taban noktası da 2 cm üzerinde kalan örnek sayısı 3 → 12. Bu nedenle oyun entegrasyonu bekliyor. 03 otonom testi 16 temas, 4 teslimat ile yeniden geçti.
- Ayrı ajan sol el halkası, yokuşta bekleme, kısa destek ve fren risklerini bildirdi. Sonraki denemede önce destek süresi ve farklı fren evreleri, sonra kalça ve serbest el. Kayıt dizinleri oyun dışındadır. Dış betiği çalıştırmadan 03 davranışına dönülür.

## Deney günlüğü · 12.12.2026 · Hareket 05

- [Ölçüm, kod, kabul sınırları ve tekrar](14-performans/yuruyus05/README.md). Oyun değişiklikleri 6a266da ve 6780af0. Android test derlemesi 48996181574. Kırılmış Burun, 191827, 60 Hz fizik adımı, dört hızda ada yürüyüşü ve 32 farklı fren. Kullanıcının isteğiyle çözüm animasyon katmanında kaldı. Fizik ve ışıklar korunuyor.
- 03 ve 05 aynı girdilerle aynı oyuncu rotasını üretti. Bağımsız ajan diz, dirsek, parmak, el, ayak yüzeyi ve görüntüleri inceledi. En derin batma gerçek yürüyüşte 41,04 → 16,14 mm. Yüzey incelemesi ayrı araçta, oyun maliyetine dahil edilmez. Duruşta 21,9 mm açık. 2,2 m/sn düz basışta tepe açı farkı 11,8 → 12,9° geriledi. Gelecek denemede arka diz uzama sınırını yük taşıyan ayağa göre ayarla.
- Geri dönüş için M veya Hareket 05 ile 01’e dön. 03 komut satırında duruyor. Dış görünümde ve aşağı bakışta ayrı kayıt yapıldı. Android test imzası önceki 03 Son paketinden farklı. Telefonda gerçek kare hızı ölçülmedi.
