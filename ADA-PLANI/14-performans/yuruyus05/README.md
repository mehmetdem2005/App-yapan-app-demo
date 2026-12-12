# Hareket 05 · Yürüyüş, diz ve dirsek

12.12.2026 · [Kalıcı liste](../../README.md) · [İlk yürüyüş](https://github.com/mehmetdem2005/App-yapan-app-demo/commit/6a266da551200a6360aa8b5e54f356cd970f3cab) · [Son eklem ayarı](https://github.com/mehmetdem2005/App-yapan-app-demo/commit/6780af04ee545ff592363517c9d09c3ce34243da) · [Başarılı Android derlemesi](https://github.com/mehmetdem2005/App-yapan-app-demo/actions/runs/48996181574)

## Nasıl denenir

Yalnız gözlem dalı. Telefonda **Hareket 01** düğmesine bir defa dokununca **Hareket 05** yazar. Tekrar dokununca 01’e döner. Masaüstünde M, manuel geçişte P, kamera için V kullanılır. Başlangıç seçimi kaydedilmez. Komut satırında `--adim03` ve `--adim05` ile sürümler ayrıca açılır.

Android test paketinin imza sertifikası 03 Son ile farklı. Android aynı paket adına sahip eski kurulumu güncellemeyi reddedebilir. Kayıt ve ayarlar yedeklenmeden uygulamayı kaldırma. Redmi Note 8 Pro üzerinde 720p ve saniyede 60 kare halen hedef. Kayıtlar Linux üzerinde sabit 60 Hz simülasyon ve saniyede 30 video karesiyle alındı.

## Uygulama

- [Blender üretimi](../../../ada-fethi/moduller/13-uretim/basis05.py) ile destek ve salınım ayrı zamanlarda örneklendi. [Taban eğrisi](../../../ada-fethi/moduller/04-hareket/taban05.gd) yön ve açıklık için 31 satır taşır. Blender dosyasında iki eğri denetimi var. Karakterin gerçek iskeletini Godot hareket ettirir. Depo kökünde `ADA_FOOT_BLEND=/tmp/basis05.blend blender -b --python-exit-code 1 -P ada-fethi/moduller/13-uretim/basis05.py` ile yeniden üret.
- [05 animasyon modülü](../../../ada-fethi/moduller/04-hareket/yuruyus05.gd) hızdan adım uzaklığı ve destek süresi seçer. Ağırlık topuktan ön tabana aktarılır. Parmak eklemi, topuk yükselirken ters yönde döner. Ölçülen üst ve alt bacak uzunlukları 433,87 ve 407,98 mm. Kalça kemiğinden uyluk başlangıcına doğru düşey fark 60,31 mm. 03 sınırı 52 mm kullanıyordu.
- Bacak iki eklemli IK (ters kinematik) ile çözülür. Önceki karedeki bacak uzunluğu kalçanın dikey düzeltmesini sınırlar. Basan ayağın dünya konumu korunur. Dururken önce serbest ayak, sonra diğer ayak yaklaşık 0,205’er saniyede yerleşir. Gerçek oyuncu hızı ve hareket girdisi değişmez.
- Dirsekten ön kol ve avuç birlikte döner. Sağ kolun gevşeme etkisi dış görünüşte daha belirgin. Birinci şahısta eldeki nesnenin kadrajı korunuyor. Manuel kontrolde ağaca yaklaşırken hazır duruşa geçiş yumuşatıldı. Gerçek iş zamanlaması korundu. Tam koşuda önceki eğriler kullanılıyor.
- Normal oyun dalı, fizik motoru, oyuncu kapsülü, çarpışma ve oyun içi yüzey sorguları aynı. Yeni sorgular yalnız çevrimdışı ölçümde. Büyük ölçekte performans veya gerçek cihaz testi yapılmadı.

## Ölçüm ve değerlendirme

Düz zeminde her hızda 600 kararlı örnek. Açı 0° iken bacak düzdür. Destek ortası, her ayağın destek evresinin %35–65 aralığıdır. İki ayağın ortalaması verilir. Adım sayısı iki adımlık çevrimin ilerleme hızından hesaplanır.

| Hız | 03 → 05 adım/dk | 03 → 05 destek ortası diz | 03 → 05 en büyük tek adımlık açı değişimi |
|---|---|---|---|
| 0,85 m/sn | 85 → 86 | 24,7° → 18,8° | 3,7° → 5,4° |
| 1,4 m/sn | 129 → 113 | 31,4° → 18,5° | 8,0° → 6,3° |
| 2,2 m/sn | 181 → 147 | 31,1° → 17,6° | 11,8° → 12,9° |
| 3,2 m/sn | 233 → 169 | 32,1° → 24,1° | 14,3° → 14,2° |

Kırılmış Burun, 191827 başlangıç değeri. Adada 2,2 m/sn girişte iki yöndeki en büyük diz değişimi 20,84° → 11,65°. Duruştaki sol/sağ diz ortalaması 52,1° / 20,1° → 22,5° / 16,3°. Ağaca yakın hazır duruşa geçerken en büyük sol/sağ dirsek değişimi 12,29° / 13,32° → 6,13° / 6,82°. Her değer 60 Hz simülasyonda ardışık iki örnek içindir.

Adanın 48–435 adımları arasındaki 194 video karesinde gerçek modelin dinlenme halinde alttaki 12 mm içinde yer alan noktaları, kemik ağırlıklarıyla yeniden hesaplandı. En az bir ayakta 1 cm üzeri gömülme 85 → 19 kare, en derin gömülme 41,04 → 16,14 mm. Son duruş ayrı değerlendirildi ve sol parmakta yaklaşık 21,9 mm batma kaldı. Yürüyüş boyunca düz yüzeyde 1,4 m/sn hızda seçili taban noktaları 29,05 → 0,56 mm gömüldü. Bu sonuç bütün adaya genellenemez.

[Özetleyici](karsilastir.py) iki sürümdeki konum, hız, yüzey ve temas kaydını denetler. Dört yüzey × beş hızdaki 15.940 kayıt, 32 ayrı fren denemesinde 2.336 kayıt ve her kamera rotasında 480 kayıt eşleşti. Yan ve ön çekimlerin tüm poz verisi aynı. Aşağı bakış girişli göz rotası kendi 03 kaydıyla karşılaştırıldı. Göz ve dış çekimler arasında konum farkı 1,87 mm altında. Denenen frenlerde destek topuğu en fazla 9,57 mm yer değiştirdi. Bu hesap her kapanış adımındaki destek ayağını ayrı izler. 16 temas, dört teslimat, 6.163 simülasyon adımı, elle mod değişimi ve kamera geçişleri ayrıca geçti.

## Kalan işler ve kararlar

- [ ] Bağımsız incelemede 2,2 m/sn hızda basış başında kısa bükülme ve geri açılma bulundu. Düz 708–712 ve ada 277–281 aralığını yeniden örnekle. İki bacak çelişen kalça sınırları istediğinde ayağın yüküne göre ağırlıklandırmayı dene. Çok yavaş adımda en sert kare de kötüleşti.
- [ ] Yamaçta ön parmak temasını ve hızlı adımda gövde eğimini incele. Birinci şahıs sol parmakları sert. Tam koşu ve dönüşteki ayrı kusurları yürüyüşle birlikte kapanmış sayma.
- [ ] Isınmış Redmi üzerinde üç tekrarlı kare süresi deneyi. Fizik, ek arazi sorgusu, ışık veya normal dala geçiş için yeni onay gerekir.

## Yeniden çalıştırma

Godot 4.7.2 ile oyun varlıklarını içe aktardıktan sonra bu dizinden `bash calistir.sh /tmp/ada05-yeni` komutunu yeni bir klasör adıyla çalıştır. Görüntü kaydı için grafik ekranı, FFmpeg ve DejaVu Sans Bold gerekir. Komutun sonuna `--film` ekle. 640×360 kaynak çekimler karşılaştırma ekranında ortadan kırpılır. Yarı hızda her kare iki defa gösterilir. 03 sol, 05 yan ve ön çekimler orta ve sağ panellerdedir. Birinci şahıs kaydında arayüz ölçüm için gizli. Ölçüm araçları APK dışında tutulur.
