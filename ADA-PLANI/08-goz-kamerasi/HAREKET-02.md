# Hareket 02 · Göz kamerası, bilekler ve dizler

[Kalıcı liste](../README.md) · [Ölçüm 01](../14-performans/ILK-OLCUM.md) · [Açık kararlar](../MUHENDISLIK.md)

12 Aralık 2026 · Kırılmış Burun · Gözlem dalı `test/ada-otonom-kamp` · Karşılaştırma sürümü [0337931](https://github.com/mehmetdem2005/App-yapan-app-demo/commit/0337931f7bf0da9019bf16facb1dca9b3329d704)

## Deneme

1. Karakter çalışmıyorken bilgisayarda **M**, telefonda **Hareket 01** ile örneği aç. İlk yüklemede eski hareket korunur. Komut satırında `-- --adim02` doğrudan açar.
2. **P / Manuel** ile kontrolü al. **V / Kamera** ile birinci şahsa geç. Sağ tarafta aşağı sürükle. Öne ve sonra çapraz yürü. Yukarı bak ve üçüncü şahsa dön.
3. Karşılaştırmak için aynı düğmeye yeniden bas. Oyun yeniden açılınca seçim sıfırlanır. Çalışma ve kesim sırasında örnek değiştirilmez.

## Kamera neden tuhaf görünüyordu?

True First Person (oyuncunun gövdesini gördüğü birinci şahıs) için tek bir standart açı yok. Başın her hareketini kameraya vermek bakışı sallar. Gövdeyi sürekli kadraja sığdırmak da perspektifi bozar. Bu karakterde denenen ilk kamera çok öne gidiyor ve bakış dümdüz aşağı yönü aşıyordu. 212. fizik adımında gözün karakter merkezinden ileri uzaklığı 41,6 cm idi. Yeni örnekte 27,0 cm. Bu değer kafa kemiğinden uzaklık değildir.

- **FOV (görüş açısı)** 68° dikey, 16:9 ekranda yaklaşık 100,35° yatay. Farklı ekran oranlarında yatay açı değişir. Aşağı bakışın sonu kamera bağlantısıyla birlikte yaklaşık 84,2°. Bakış açısı değişirken mercek sabit kalır.
- **Gaze stabilization (bakış dengeleme)** ile dönme girdisi oyuncuya kalır. Başın konum hareketinin bir bölümü göze taşınır. Aşağı bakarken gövde kademeli eğilir ve eller alçalır. Kameranın ön kesme mesafesi 15 cm’den 5,5 cm’ye iner. Ek ileri mesafe için arazi ve ağaçlara karşı kısa bir ışın sorgusu yapılır.
- İki kamera aynı iskeleti kullanır. Göğüs, bacak ve ayaklar görüş doğrultusuna girdikçe görünür. Kamera ve duruş iki açıda farklıdır. Eski baş küçültme yöntemi korunur. Yakın duvar, farklı başlık ve gölge deneyi açıktır.
- **Üçüncü şahıs** gözlem yürüyüşünde 50° dikey açı, alçaltılmış ve yakınlaştırılmış takip konumu kullanır. İşe yaklaşırken mevcut yakın çekime döner.

## İskelet neden bükülüyordu?

1. Elin yönünü nesne belirlerken ön kol başka yöne uzanabiliyordu. IK (ters kinematik) artık serbest duruşta dirseğin yerini ve elin yönünü aynı tutuş merkezi çevresinde üç kez hesaplıyor. Hedef açı yaklaşık 12°. Bu bir animasyon ayarı. Çalışma pozuna geçince asıl temas eğrisi ağırlık kazanıyor. El ve ön kolun kendi çevresindeki dönüşü önceki kareden sürdürülüyor. Tutuş ve yük destek noktaları yeniden yerleştirildi.
2. Ayak hedefleri ileri yürüyüşe göre kuruluyordu. Çapraz yamaçta sabitlenen ayak orta çizgiyi geçebiliyordu. Yeni adım yönü gerçek yatay hareketten geliyor. Eğimde adım kısalıyor. Basış düzeltmesinin ardından her hedef kendi tarafında tutuluyor. Pole vector (dizin bükülme yönü) daha öne alındı. Diz düzleştirmek için kemik boyu değiştirilmedi.
3. Blender’da 40 adımlı çevrim için kalça, göğüs ve el eğrileri hazırlandı. Sağ ve sol basış, yük alma ve geçiş işaretli. Oyun yürüyüş evresinden örnek alır. Üçüncü şahısta yüksüzken sol kol serbest sallanır. Kalça ile omuzlar karşı yönde döner.

## Kanıt ve sınırlar

Godot 4.7.2, GL Compatibility (uyumluluk çizicisi), 60 Hz fizik, 1280×720. 30 kare/sn videolar sabit zamanlıdır. Telefonun kare hızını ölçmez.

**Aşağı bakarak yürüyüş** · 210–311. fizik adımları. İlk sütun kullanıcının eleştirdiği ara kamera örneğidir. Eski Hareket 01 bu kadar aşağı bakamadığı için bu deneyde kullanılmadı. İki denemede ilgili aralıkta bakış kendi alt sınırında ve hareket girdileri aynı.

| Ölçüm | İlk kamera denemesi | Hareket 02 |
|---|---:|---:|
| Sağ ön kol ile el kemiği yönleri arasındaki en büyük açı | 106,20° | 12,04° |
| Sağ ayak bileğinin kendi tarafında kalan en küçük mesafesi | −2,42 cm | +6,74 cm |
| İki dizde en büyük yanal sapma | 7,06 cm | 2,78 cm |
| İki dizde en büyük bükülme | 104,29° | 94,01° |

Yanal sapma, kalçadan ayak bileğine çizilen parçanın %51,5 noktasına göre iskeletin X ekseninde ölçülür. El açısı ön kol ekseni ile el kemiğinin yerel Y ekseni arasındadır. Bu ölçümler bu modele özgü karşılaştırmalardır. Parmak derisi ile nesne arasındaki açıklığı ölçmezler.

**Aynı rota** · Hareket 01 ve 02. İlk dört satır 36–155. fizik adımlarındaki yüksüz yürüyüşten, son dört satır tam otonom turdan.

| Ölçüm | 01 | 02 |
|---|---:|---:|
| İki bileğin birlikte kamera alanında olduğu örnekler, birinci şahıs | 0/120 | 120/120 |
| Diz bükülmesi ortalaması | 53,42° | 34,98° |
| Kalça dönüş aralığı | 5,34° | 13,75° |
| Omuz dönüş aralığı, üçüncü şahıs | 12,46° | 23,82° |
| Ön kolun bir fizik adımındaki en büyük dünya açısı değişimi | 95,57° | 33,61° |
| El kemiğinin kendi hedefinden en büyük uzaklığı | 72,58 mm | 0,23 mm |
| Tam basış sayısı | 126 | 143 |
| Bir basışta en büyük yatay topuk sapması | 23,98 cm | 17,34 cm |

Manuel ileri yürüyüşte bilek merkezleri 72/72 örnekte birlikte kadrajda. Yükle dönüşün 750–869 aralığında 117/120. Görüntüye izdüşüm, başka geometri tarafından örtülmeyi sınamaz. El hedefleri değişti. Hedef hatası nesnenin üzerindeki bütün parmakların doğru temas ettiğini göstermez. Manuel 180° dönüşün önceki ölçüm penceresine yeni çevrimde tam basış düşmedi. Bu nedenle eski 25,93 cm sonucu ile burada doğrudan kıyas yapılmadı.

**Sonraki iş** · Yamaçta destek ayağının dönüşünü, parmak temasını ve iş geçişlerini yakın planda karşılaştır. Ayrı sağ ve sol dönüş tasarımı için [A/B kararı](../02-mimari/VERI-AKISI.md) açık. Redmi Note 8 Pro Çin sürümünde [cihaz ölçümü](../14-performans/MOBIL.md) ve normal dala geçiş onayı bekliyor.

## Yeniden denetim

Depo kökünden, yeni bir çıktı klasörüyle çalıştır. Karşılaştırma kök konumunu denetler. Eğimle değişen adım evresi iki sürüm arasında farklı olabilir.

```sh
godot --headless --path ada-fethi --import
bash ADA-PLANI/04-hareket/denetle.sh /tmp/hareket02
cd ada-fethi
ADA_TRACE=/tmp/hareket02/kamp.csv godot --headless --fixed-fps 60 -s ../ADA-PLANI/14-performans/olcum/temas.gd -- --adim02
ADA_CAPTURE=/tmp/hareket02/goz godot --fixed-fps 60 --resolution 1280x720 -s ../ADA-PLANI/08-goz-kamerasi/bakis.gd -- --adim02
ADA_CAPTURE=/tmp/hareket02/omuz godot --fixed-fps 60 --resolution 1280x720 -s ../ADA-PLANI/14-performans/olcum/kayit.gd -- --adim02 --third
```

Son iki komut pencere açar. Göz kaydı 7 saniye kesintisiz manuel girdiyi, omuz kaydı dört ayrı 2 saniyelik otonom kesiti gösterir. Aynı anı iki açıdan göstermezler. Test eşikleri yalnız bu karakter, arazi ve girdiler içindir. Girdi zamanı, poz, kamera veya dünya değişirse önce ham örnekleri incele.
