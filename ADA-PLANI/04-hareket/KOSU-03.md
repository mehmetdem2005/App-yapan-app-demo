# Hareket 03 · Koşarken tutuş ve sol bilek

[Kalıcı liste](../README.md) · [Mühendislik kaydı](../MUHENDISLIK.md) · [Önceki deney](../08-goz-kamerasi/HAREKET-02.md) · [Son oyun kodu 1b5d20f](https://github.com/mehmetdem2005/App-yapan-app-demo/commit/1b5d20f4c762056e6bb1d16ceb5ac9936ee3395c)

12 Aralık 2026 · Kırılmış Burun gözlem dalı · Godot 4.7.2 · 60 Hz fizik · Blender 4.3.2

## Telefonda dene

1. **Ada Fethi Test** açılınca karakterin çalışmadığı bir anda **Hareket 01** düğmesine dokun. Düğmede **Hareket 03** yazdığını doğrula. Bilgisayarda **M** aynı geçişi yapar.
2. **P / Manuel** ile kontrolü al. İleri git, **KOŞ** düğmesini basılı tut, bırak ve dur. Bilgisayarda yön tuşları veya WASD ile hareket et, Shift ile koş.
3. **V / Kamera** ile yürürken ve koşarken açı değiştir. Birinci şahısta aşağı bakarken sol kolun salınımını, üçüncü şahısta dirseği ve ayağın yerden ayrılışını izle. Sabit durup erişim içindeki ağaca bakınca iki elin hazırlanmasını kontrol et.
4. Yeniden M veya hareket düğmesi ile 01'e dön. Ayar kaydedilmez. Karşılaştırma için bilgisayarda `-- --adim02` önceki sürümü, `-- --adim03` yeni hareketi doğrudan açar. Normal oyun dalı değişmedi.

Android iş akışı aynı uygulama kimliğiyle her seferinde yeni geçici imza oluşturur. Önceden kurulu test sürümünün üzerine yükleme reddedilebilir. Mevcut kurulumun kaldırılması yerel veriyi silebilir. İmza ve paket kimliği kararı ayrıca ele alınmalı.

## Sorun nasıl ayrıştırıldı?

Oyuncunun hızını ve arazi çarpışmasını CharacterBody3D (oyuncu fizik gövdesi) hesaplıyor. Koşarken elin hangi nesneyi izleyeceğini, dizin bükülmesini ve sol bileğin yönünü hareket kodu belirliyor. Aynı girdiyle iki sürümün konumu, yönü, hızı, kamera modu, çalışma saati ve olay sayısı eşleşti. Bu bulgu incelenen örnekteki tutuş ve tempo sorununu animasyon katmanına bağlıyor. Diğer fizik davranışlarının doğruluğu için ayrı test gerekir.

**Bilek** · Önceki kontrol ön kol hattı ile elin ileri ekseni arasındaki açıyı ölçüyordu. Bu iki eksen paralelken de avuç kendi çevresinde dönebilir. Modelin sağ ve sol el kemikleri ön kola göre ters yönlerde yaklaşık çeyrek tur farklı başlıyor. Yeni çözücü her elin Bind Pose (iskeletin başlangıç pozu) dönüşünü hesaba katıyor. Referans el eksenini yeni doğrultuya taşıyıp avuca kalan dönüşü ön kola veriyor. Hız sınırlaması korunuyor. Sayılar iskelet üzerindeki farkı gösterir. Deri kıvrımı ve parmak yüzeyi ayrı değerlendirilir.

**Koşu** · Yürüyüş çevrimi yamaçta fazla kısalıyordu. 03, iki adımlık çevrimi alınan mesafeyle ilerletiyor. İvme değişirken kol tepkisi gövdeye göre biraz gecikiyor. Tam koşuda her ayağın destek süresi çevrimin yaklaşık %22'si. Adımlar arasında iki ayağın da yukarıda olabildiği kısa bir evre var. Kalça yüksekliği bacak erişim sınırına yaklaşırken yumuşatılıyor. Kemik uzunlukları ve hareket hızı korunuyor.

| Durum | Görülecek hareket |
|---|---|
| Bekleme | Sol el serbest, parmaklar gevşek. Sağ kolda küçük nefes hareketi. |
| Yürüme | Sol kol karşı bacakla birlikte ilerler. Sağ kol daha kısa bir yay izler. |
| Hızlanma ve koşu | Dirsekler kademeli bükülür. Omuz ve kalça zıt yöne döner. Ayak daha erken ayrılır, diz toparlanır. |
| Yön değiştirme | Gövde hafifçe içeri eğilir. Kolların açısı dönüş hızına göre değişir. |
| Aşağı bakış | Gövde öne eğilir, eldeki nesne yana alçalır. Aynı iskelet korunur. |
| Kamera geçişi | Tutuş ve adım evresi korunur. Birinci şahısta elin konumu kadraja göre kademeli ayarlanır. Üçüncü şahısta engel varsa kamera yaklaşır. |
| Ağaca yaklaşma ve çalışma | Manuel modda oyuncu yavaşlayıp hedefte durunca iki el hazırlanır. Çalışma sırasında tutuş merkezi nesneye bağlı kalır. |
| Taşıma ve yerleştirme | İki el yeniden yük destek noktalarını izler. Ulaşma hesabı çalışma boyunca sürer. |

## Ölçümler

Aşağıdaki sayılar belirli girişlere ait. 02, [d70799d](https://github.com/mehmetdem2005/App-yapan-app-demo/commit/d70799dd07dc8f009ba5e1acc882d052939ff261) sürümünün hareketi. 03, aynı sahnede isteğe bağlı yeni örnek.

| Deney | Hareket 02 | Hareket 03 |
|---|---:|---:|
| Düz ileri koşu, 130–174, 5,7 m/sn civarı, çevrimden hesaplanan ritim | 311,0 adım/dk | 202,8 adım/dk |
| Aynı aralıkta birinci şahısta serbest sol el | 0/45 | 45/45 |
| Yamaçlı koşu, 130–261, art arda iki fizik adımı arasındaki en büyük kalça yükseklik farkı | 12,70 cm | 4,62 cm |
| Birinci şahıs yürüyüş, koşu, aşağı bakış ve duruşta en büyük sol bilek burulması | 121,63° | 0,07° |
| Dört kamera değişimi içeren dizide sol elin tek adımda en büyük yön değişimi | 113,80° | 12,43° |
| İlk kamp kesitinde sol bileğin en büyük bükülmesi | 83,40° | 12,03° |
| Aynı kesitte sol elin tek fizik adımındaki en büyük yön değişimi | 15,03° | 14,12° |

İlk 03 denemesinde üçüncü klipte 464. fizik adımında 20,86° ölçüldü. [Düşey geçiş](../../ada-fethi/moduller/03-anatomi/gecis.gd) başlangıç ve bitiş hızıyla birlikte düzenlenince üçüncü klibin tepe değeri 12,24° oldu. Tüm kesitte 14,12° ile en büyük fark ikinci klipte kaldı. İlk dört temas 282, 376, 472 ve 571. adımlarda gerçekleşti. Sağ elin serbest hareketinde ölçülen en yüksek bükülme yaklaşık 16,2°. Üç boyutlu tutuş merkezi parmak yüzeyinin temasını kanıtlamaz.

### İki geçişin ayrı kontrolü

![Çalışma sırasında tepe değer 20,86 dereceden 12,24 dereceye ve son ağaca hazırlık sırasında 21,40 dereceden 15,88 dereceye düştü.](gecis-03.svg)

Soldaki kayıt ilk 03 ile düzeltilmiş 03'ü karşılaştırır. Sağdaki kayıt son ağaca dönen gözlemcinin mevcut 0,38 saniyelik hazırlık süresini kullanmasından önceki ve sonraki dünya dönüşünü gösterir. Ellerin toplanması yaklaşık 0,20 saniyeden 0,31 saniyeye çıktı. Manuel modun süresi korunuyor.

Tam kamp turunda Hareket 02 ve son 03 için 6.163 fizik adımında konum, hız, yön, davranış durumu, yük ve temas sayısı eşleşti. 03'te tüm tur için ön kolun dünya dönüşü en fazla 16,49°, elin dünya dönüşü en fazla 16,76° oldu. Topuk sapması 135 tam basışta ortanca 2,92 cm, en çok 12,89 cm. Önceki 126 basışta 1,41 cm ve 17,34 cm idi. En büyük sapma azalsa da tipik sapma arttı. Yürüme ve dönüşler ayrı incelenecek.

## Yeniden çalıştırma

```sh
godot --headless --path ada-fethi --import
bash ADA-PLANI/04-hareket/kosu_dene.sh /tmp/ada-kosu-03
bash ADA-PLANI/04-hareket/denetle.sh /tmp/ada-onceki-modlar
cd ada-fethi
ADA_TRACE=/tmp/ada-kosu-03/temas.csv godot --headless --fixed-fps 60 -s ../ADA-PLANI/14-performans/olcum/temas.gd -- --adim03
godot --headless --fixed-fps 60 -s tests/chop.gd -- --adim03
godot --headless --fixed-fps 60 -s tests/observer.gd -- --adim03
godot --headless --fixed-fps 60 -s tests/smoke.gd -- --adim03
ADA_CAPTURE=/tmp/kosu-goz godot --resolution 1280x720 --fixed-fps 60 -s ../ADA-PLANI/04-hareket/kosu_olcum.gd -- --adim03 --first
```

Son komutta `--third` omuz kamerasını seçer. Kayıtlar aynı hareket girdilerini kullanır, yalnız göz kamerasında ayrıca aşağı bakılır. 180 kare 30 kare/sn hızında 6 saniyedir. Bunlar oyun içi görüntü kayıtlarıdır. Redmi Note 8 Pro üzerindeki 60 FPS (saniyede 60 kare) hedefi henüz ölçülmedi.

- [Örnekleme](kosu_olcum.gd) ve [kontrol](kosu_kontrol.py) 02 ve 03'te üç adet 360 adımlık manuel dizi ve 800 adımlık ilk kamp kesitini karşılaştırır. Ayrı tam kamp testi 16 temas ve dört teslimatla tamamlandı.
- CSV (virgülle ayrılmış veri) alanları içinde `roll` dinlenme pozuna göre burulma, `flex` el ve ön kol eksenleri arasındaki açı, `turn` elin iskelet içinde önceki fizik adımından açı farkı. Açı birimi derece. `gap` tutuş merkezinden mesafe, `hip_y` iskelet koordinatında yükseklik, ikisi de metre. `loose` serbest taşıma ağırlığı, `inside` bilek merkezinin geometrik izdüşümüdür.
- [Koşu kodu](../../ada-fethi/moduller/04-hareket/kosu.gd) · [Bilek](../../ada-fethi/moduller/03-anatomi/bilek.gd) · [Omuz kamerası](../../ada-fethi/moduller/09-takip-kamerasi/omuz.gd) · [Blender üretimi](../../ada-fethi/moduller/13-uretim/kosu.py)

## Sonraki aşama

Kullanıcı önce çalışma geçişinin bitmesini, parmak ve yürüyüş işlerinin sonra yapılmasını istedi. Ayrı inceleme ajanı şu noktaları belirledi. Bunlar 03'te açık kalıyor.

1. Başparmağın son kemiğine sabit yön verilmesi serbest elde işaret parmağıyla halka oluşturabiliyor. Dinlenme yönü, her parmağın yerel ekseni ve yapılacak işe göre açılma sırası ayrı denenecek.
2. Birinci şahısta 130–174 aralığında sol dirsek yaklaşık 90–97° içinde kaldı. Üst kol salınımı ile dirsek açısı arasındaki ilişkinin değişmesi ve bacakların yan planda incelenmesi gerekiyor.
3. İlk hızlı yürüyüş kesitindeki kısa çevrim tahmini 3,19 m/sn hızda 256 adım/dk, koşu tahmini 5,70 m/sn hızda 203 adım/dk. Yavaş ve hızlı yürüme aynı hız eğrisinde doğrulanmalı. Bu kısa ölçümler tek tek ayak temas sayımı değildir. Düz zeminde uzun örnekle hız, taban teması ve adım boyu birlikte karşılaştırılacak.
4. Eğimde duruşta iki dizin belirgin farklı bükülmesi, yerinde dönüşte destek ayağı ve parmak yüzeylerinin teması ayrı açık deneyler. Dönüş mimarisi kararı kullanıcıda.
