# Kırılmış Burun · Hareket ve performans ölçümü 01

[Kalıcı liste](../README.md) · [Yeniden çalıştırma](olcum/README.md) · [Sonraki karar](../02-mimari/VERI-AKISI.md)

12 Aralık 2026 · Gözlem dalı `test/ada-otonom-kamp` · [Ölçülen sürüm bbff897](https://github.com/mehmetdem2005/App-yapan-app-demo/commit/bbff897727e88cfecadd43911326b485a418ef5e) · Son oyun değişikliği `4e694ef` · Godot 4.7.2, GL Compatibility (uyumluluk çizicisi), 60 Hz fizik.

**İlk öncelik yerinde dönüş.** Karakterin konumu sabitken sol topuk tek basışta başlangıcından 25,93 cm uzaklaştı. Düz kontrol yüzeyinde de 25,79 cm ölçüldü. Ardından ön kolun ani dönüşü ve inşaatta elin hedeften uzaklaşması ele alınmalı. Bunlar düzeltme öncesi değerler. Oyun kodu, karakter dosyası ve çizim ayarları korunuyor.

![Solda yerinde dönüşte sol topuk ve ön taban, sağda kesimde el ve ön kol](olcum-01.svg)

## 1 · Kayda nasıl bakmalı?

İki kamera aynı dört aralığı gösterir. Birinci şahıs görüntüsünde elde taşınan yük çoğunlukla kadrajın altında. Üçüncü şahısta yük ve ayaklar birlikte görülüyor. Görüntüler Kırılmış Burun sahnesinin gerçek kameralarından alındı. İki kayıtta 240 örneğin konum, yön, davranış ve adım evresi eşleşti. Geçişler kesme. Çekim 1280×720, sessiz, 30 kare/sn, 8 saniye. Videonun oynatma hızı cihaz performansı göstermez.

| Videoda | Fizik adımları | Durum | Zemin eğimi | Diz bükülmesi | Tek basışta en büyük topuk sapması |
|---|---|---|---|---|---|
| 0–2 sn | 36–155 | Yüksüz ilerleme | 2,98–12,29° | 9,57–80,63° | 1,66 cm |
| 2–4 sn | 750–869 | Odunla dönüşe başlama | 7,24–12,29° | 22,33–80,70° | 19,04 cm |
| 4–6 sn | 912–1031 | Yükle kampa yaklaşma ve durma | 2,98–17,41° | 32,98–81,55° | 1,58 cm |
| 6–8 sn | 1248–1367 | Yamaçta yön değiştirme | 12,42–24,65° | 9,86–81,92° | 23,98 cm |

**Ayrı yakın çekim** manuel 180° dönüşün 147–218. fizik adımlarını sabit kamerayla dörtte bir hızda gösterir. Beyaz nokta sol topuğun basış başlangıcı, yeşil nokta o anki konumu. Çizgi izlenen yolu gösterir. Sayaç başlangıca en uzak yatay mesafeyi verir. 166–204 arası ölçülür. İşaretler yalnız inceleme videosunda görünür.

## 2 · Ayak ve iskelet

Foot sliding (ayak kayması) incelemesinde her ayak için topuk ve ön tabanda birer yüzey noktası izledik. Ayrıca aynı topuk noktasının yalnız ayak kemiğine bağlı olduğu varsayımıyla bir kontrol hesapladık. En yüksek sapmalar ayrı ayrı bulunur, aynı ana denk gelmeyebilir.

| Deney | Basış | Topuk ortanca | Topuk en çok | Ön taban en çok | Yalnız ayak kemiği en çok | Zeminden düşey fark p95 |
|---|---:|---:|---:|---:|---:|---:|
| Düz kontrol, yürüyüş | 10 | 1,83 | 2,12 | <0,01 | <0,01 | 0,90 |
| Ada, manuel yürüyüş | 10 | 1,75 | 2,15 | <0,01 | <0,01 | 1,39 |
| Düz kontrol, yerinde dönüş | 1 | 25,79 | 25,79 | 39,86 | 25,68 | 0,52 |
| Ada, yerinde dönüş | 1 | 25,93 | 25,93 | 40,71 | 25,72 | 0,69 |
| Otonom rota, tümü | 126 | 1,61 | 23,98 | 42,00 | 24,17 | 1,00 |
| ↳ Ağaca gidiş | 48 | 1,99 | 23,98 | 42,00 | 24,17 | 0,94 |
| ↳ Yükle dönüş | 69 | 1,16 | 19,04 | 36,50 | 19,15 | 1,00 |

Bütün uzaklıklar cm. Alt satırlar tüm rotanın iki alt kümesi. Her dönüş sonucu **tek bir tam basış** içindir. Yatay sapma ayağın dönmesini de içerir. Topuk veya parmak etrafındaki doğal dönüşü tek başına kusur saymıyoruz. İki noktanın da zemine yakınken ileri taşınması, oyun gövdesinin sabit kalması ve düz kontrolle benzer sonuç alınması birlikte değerlendirildi.

**Ölçüm yöntemi.** `woodcutter.gd → _foot` içindeki basış aralığını temel aldık. Karakter yerde, çalışma duruşu ağırlığı 0,1 altında, ayak evresi 0–0,43. Yürüyüş karışım ağırlığı en az 0,85. Yerinde dönüşte en çok 0,644 olduğu için bu deneyde kilidin devreye girdiği 0,30 üzeri kullanıldı. Aynı ayakta en az altı ardışık örnek, ilk evre en çok 0,05, son evre en az 0,38. Kısmi basışlar çıkarıldı. Noktaların konumu modelin gerçek kemik ağırlıklarıyla hesaplandı. Her birinin tam altındaki araziye ayrı bir ışın gönderildi. Düşey fark iki noktanın mutlak yükseklik farklarından hesaplandı. Bunlar tüm tabanın basınç haritası veya bağımsız kuvvet ölçümü değildir.

**Blender doğrulaması.** Kullanıcının `Ada-Fethi-Notr-Dokulu.glb` dosyası ile oyundaki `woodcutter.glb` için SHA-256 (dosya özeti) aynı. `eb2f051949691d4ef294798e54d4309f8fadcb4eb67780d0410d744aef9ecd66`. Blender 4.3.2'de 55 kemik ve 15.945 köşe doğrulandı. Sol topukta alt bacak etkisi %18,168, sağda %18,266. Düz yürüyüşte kemiğe göre sabit kalan bir noktanın görünen yüzeyi bu nedenle oynayabiliyor. Dönüşte kemik kontrolü de 25 cm'yi aştı. Yalnız ağırlıkları değiştirerek bunu düzeltmeyi beklemiyoruz.

**Sınanacak açıklama.** Şu an `pose` dönüş hızını ileri adım hesabına katıyor. `_foot` düzeltmeyi 14 cm ile sınırlıyor. Yerinde dönüş, kilidin tamamlandığı 0,85 ağırlığına ulaşamıyor. Bir sonraki örnekte destek ayağı, gövde yönü ve diğer ayağın yeniden basma zamanı birlikte seçilmeli. Dizi zorlayabilecek daha sert bir kilit kullanmadan önce kalça erişimi ölçülmeli.

## 3 · Üst gövde ve olaylar

- Kesimde 5193 → 5194 geçişinde sağ ön kol dünya uzayında **95,57°**, el **6,06°** döndü. Elin ön kola göre yerel dönüşü **95,16°**. Aralık 1/60 saniye. Bu an sekiz saniyelik yürüyüş seçkisinin dışında. Yalnızca elin hedefe uzaklığına bakan bir test bu sıçramayı kaçırıyor.
- Ön kol dönüşü için `_arm` içindeki açı yönünün ve dirsek düzleminin ardışık karelerde nasıl değiştiği ayrıca kaydedilmeli. Kesin neden henüz ayrıştırılmadı. Yeni denemede avuç konumu ve dirsek sürekliliği birlikte denetlenmeli.
- İnşaat sırasında 1088. adımda sol el kemiği hedefinden **7,26 cm** uzaklaştı. Bu değer parmakların yüzeyle arasındaki mesafeyi ölçmüyor. Keşifte 4684. adımda sol ayak bileğinin yerel açısı **24,09°** değişti.
- Mevcut `smoke.gd`, `chop.gd`, `observer.gd` testleri geçti. Dört kesim çeşidi, 16 temas ve dört teslimat kontrol edildi. Çalışan testin kapsamı kesim sırasındaki hedef hatasıyla sınırlı olduğundan inşa sırasındaki hata açık kaldı.

## 4 · Tekrar ve kare süreleri

Fizik 60 Hz kalırken 30, 60 ve 120 kare/sn zamanlamasını görüntü çizmeden canlandırdık. Aynı programlı manuel girdilerde 359 örnek ve 8,888 m, 191827 başlangıç değerli otonom rotada 6.163 örnek ve 89,287 m yatay yol ölçüldü. İki deneyin her birinde üç kayıt altı ondalık hassasiyette birebir eşleşti. Bu deney, farklı zamanlamalarda oyun sonucunu denetler. Ekrandaki akıcılığı veya ağ eşleşmesini ölçmez.

**Bulut karşılaştırması.** Linux, iki çekirdek işlem süresi kotası, Mesa 25.0.7 llvmpipe (işlemcide yazılımsal çizim), ses kapalı. Ölçüm sırasında video ve iskelet kaydı kapalı. Süreler gerçek saat ile ölçüldü. p95 ve p99 örneklerin sırasıyla %95 ve %99'unu kapsayan üst sürelerdir. En yakın üst sıra kullanıldı. Bütün değerler ms.

| Deney | Tekrar | Örnek | Ortanca | p95 | p99 | En uzun |
|---|---:|---:|---:|---:|---:|---:|
| Fizik başlangıcından görüntü güncellemesine | 1 | 6.044 | 0,453 | 0,840 | 1,437 | 5,323 |
| Aynı aralık | 2 | 6.044 | 0,462 | 0,827 | 1,409 | 5,455 |
| Aynı aralık | 3 | 6.044 | 0,448 | 0,799 | 1,158 | 6,768 |
| Yazılımsal çizim, 1280×720 | 1 | 120 | 437,642 | 616,898 | 665,120 | 714,633 |
| Aynı çizim | 2 | 120 | 419,620 | 536,333 | 588,265 | 604,846 |
| Aynı çizim | 3 | 120 | 416,111 | 576,191 | 599,211 | 722,447 |

İlk grupta `physics_frame` ve `process_frame` sinyalleri arasındaki süre kaydedildi. Bu aralık sahne kodunu da içerir, animasyonu tek başına ayırmaz. İlk 120 örnek çıkarıldı. İkinci grupta ilk 36 çizimden sonra peş peşe `frame_post_draw` sinyalleri arası süre toplandı. Bu kısa örnek yalnız ilk yürüyüşü kapsıyor. İki grup farklı süreçlerde ölçüldü, değerleri toplanmaz. Hiçbirinden Redmi'nin kare süresi tahmin edilmedi.

### Tam çalışma tekrarı

Ayrı bir sonuç klasöründe bütün komut dizisi baştan sona geçti. Hareket örnekleri ve kamera rotaları aynı kaldı. Süreler farklılaştı. İkinci serideki üç işlemci ölçümünün ortancaları 0,483 / 0,431 / 0,379 ms, p99 değerleri 1,549 / 1,501 / 1,063 ms. Yazılımsal çizimde ortancalar 408,875 / 409,797 / 420,221 ms, p99 değerleri 501,328 / 618,301 / 905,740 ms.

**Açık performans bulgusu.** İkinci serinin ilk işlemci koşusunda 2268. örnek 96,577 ms sürdü. Aynı örnek diğer beş koşuda 0,469–0,576 ms arasındaydı. Bu tekil gecikmenin kaynağı belirlenmedi. Veriden çıkarılmadı. Bir sonraki karşılaştırmada işletim sistemi beklemeleri ve sahne maliyetleri ayrı incelenmeli. Bu gözlem mobil cihaz için hız sonucu vermez.

## 5 · Açık mobil doğrulama

Hedef **Redmi Note 8 Pro Çin sürümü · 8 GB RAM · 128 GB depolama · 1280×720 · 60 FPS (saniyede kare) · kare başına 16,67 ms**. Fiziksel cihaz bağlı değildi. Gerçek telefonda kare süresi, grafik işlemcisi, bellek, ısınma ve pil ölçümü bekliyor. [Cihaz deneyi ve boş ölçüm formu](MOBIL.md).

Önce dönüş ve üst gövde için ayrı karşılaştırmalar yapılacak. Hareketli güverte, yan adım, uzun süreli yük ve iki oyuncu bu kaydın kapsamı dışında. Yeni dosyalar `ADA-PLANI` altında, oyun dışa aktarımına girmiyor. Işık, yansıma, parıltı, fizik motoru ve normal oyun dalı aynı kaldı.
