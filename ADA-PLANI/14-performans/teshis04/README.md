# Hareket 04 · Fizik, poz ve kamera

12.12.2026 · [Kalıcı liste](../../README.md) · [Önceki hareket](../../04-hareket/KOSU-03.md) · [Ölçüm kodu](kayit.gd) · [Deney ayarı](deney.gd)

**Karar** · Önce görsel hareketi düzelt. Testteki ritim ve sol dirsek ayarı yalnız kayıt aracında çalışıyor. 03 oyun kodu, APK, fizik motoru, hızlar, kamera ayarları, varlıklar ve ışıklar aynı kaldı. Gözlem dalında 3b079ac, oyun kodunda 1b5d20f temel alındı. Kalıcı oyun dosyası eklenmedi. Ücretli paket, yeni iskelet ve yeni oyun içi zemin sorgusu yok.

## Sonuç

Kırılmış Burun sahnesi, 191827 başlangıç değeri, Godot 4.7.2, 60 Hz (saniyede 60 fizik adımı). Oyuncunun çarpışma gövdesi hem poz dondurulunca hem deneme açıkken referansla aynı yolu izledi. Başlangıç ve fren dahil 15.940 kontrollü örnek ve 360 ada örneğinde konum, hız, yerde olma ve zemin açıklığı eşleşti. Kararlı kısımlarda 12.000/12.000, ada rotasında 360/360 yerde. Sonuç bu rotalarla sınırlı.

| Düz zeminde istenen hız | 03 adım/dk | 04 adım/dk | Sol dizin bir fizik adımında en büyük değişimi, 03 → 04 |
|---|---:|---:|---:|
| 0,85 m/sn | 85 | 85 | 3,7° → 3,7° |
| 1,4 m/sn | 129 | 111 | 7,3° → 7,2° |
| 2,2 m/sn | 181 | 133 | 11,8° → 9,3° |
| 3,2 m/sn | 233 | 161 | 14,1° → 10,9° |
| 5,7 m/sn | 200 | 194 | 16,2° → 14,2° |

Adım sayısı, iki ayaklı çevrimin zaman içindeki ilerleyişinden hesaplandı. Yere gerçekten basılan anların elle sayımı ayrı bir kontrol. Yokuşta hedef hız ile gerçek hız farklı olabilir. Örneğin 3,2 m/sn girişle 18° çıkıştaki yatay hız iki sürümde de 2,865 m/sn.

| Ada, aynı 6 saniye | 03 | 04 denemesi |
|---|---:|---:|
| Kalçanın en büyük dikey değişimi | 50,48 mm | 36,13 mm |
| Başın en büyük dikey değişimi | 51,18 mm | 34,56 mm |
| Gözün en büyük dikey değişimi | 15,87 mm | 11,57 mm |
| Tek adımda en büyük sol / sağ diz açısı değişimi | 22,63° / 22,00° | 16,24° / 16,31° |
| Topuk yatay sapması, ortanca / en çok | 2,51 / 5,62 cm | 2,21 / 2,69 cm |
| İncelenen tam basış | 13 | 11 |

Kalça ve baş iskelet uzayında, göz oyuncu gövdesine göre ölçüldü. Dikey değişim iki ardışık fizik adımı arasındaki farktır. Vücut salınımı da bu ölçüye girer. Hareketin doğal görünmesi için yalnız bu sayıyı küçültmek yeterli olmaz.

## Hatanın izini sürmek

- **Ritim** · 03 tam yürüyüşte 3,2 m/sn için kısa adım çevrimi kullanıyor. Koşuya geçiş 3,32 m/sn üstünde başlıyor. Yokuşta çevrim daha da kısalıyor. Hızlanırken adım sayısının düşmesi bu iki etkenle açıklanıyor. Deneme, hıza göre adım oranını seçer. Destek süresini bacağın erişimine göre sınırlar. Kalçanın dikey eğrisini hafifletir. İlk prototipte yalnız çevrimi uzatmak 2,2 m/sn hızda kalçanın dikey aralığını 74 mm’den 141 mm’ye çıkardı. O ayar elendi.
- **Dirsek** · Serbest kolu iki doğrultu eğrisi yönetiyor. Koşarken üst ve alt kol çok benzer açılarla salınıyor. Düz koşuda sol dirsek 90,7–98,6° arasında kalıyor. Göz kadrajı düzeltmesi kapanınca hâlâ 87,7–98,2°. Aynı koşuda ön kolu geriye salınımda biraz açan 04 denemesi 66,6–102,1° veriyor. Bilek ve avuç aynı dönüşü izliyor. Bu aralık anatomik kabul standardı olarak kullanılmamalı.
- **Diz ve taban** · Ayrı bir temel yürüyüş klibi yok. IK (ters kinematik) kapatılınca bacaklar dinlenme pozuna dönüyor. Bu nedenle çözücüyü koruyup eğim ve ayak sabitlemeyi ayrı çıkarıyoruz. 18° çapraz eğimde 3,2 m/sn sonrasındaki duruşta dizler 20,4° / 54,7°. Sabitleme kapanınca sonuç aynı. Ayak hedeflerindeki eğim etkisi de kaldırılınca 21,4° / 20,9°. Farkın kaynağı eğimli hedeflere verilen poz tepkisi. Tabanı havaya kaldıran düz referans oynanış için kullanılmamalı. Düzde 0,85 m/sn hızda sabitlemeyi kapatmak tipik topuk sapmasını 0,86 cm’den 11,06 cm’ye yükseltiyor.
- **Kapsül** · Kontrollü doğruda yüzeye dik açıklık −1,78 ile +2,04 mm. Adada üç örnekli yaklaşık açıklık −1,10 ile +7,44 mm. Kökün yüzeyden yüksekliğini sıfıra eşitleme. Merkez ve alt yarıküre yarıçapı hesaba katılır. Bağımsız kontrol çok uzun iki üçgenli yapay inişte anlık çökme buldu. 2 m hücreli yüzeyde bu büyüklükte tekrarlanmadı. Büyük arazi yüzeyleri ayrıca stres testine girmeli.

## Kalan kusurlar

- Düzde 5,7 m/sn tipik topuk sapması 2,26 → 2,42 cm. En yüksek göz değişimi 5,31 → 5,76 mm. 3,2 m/sn hızda en büyük topuk sapması 2,86 → 3,05 cm. Adadaki iyileşme her zemine taşınmadı.
- Eğik beklemede iki diz arasındaki fark kaldı. İnişteki son pozda yaklaşık 61° / 20° görülüyor. Destek ayağı, kalça ve gevşek diz birlikte ayarlanmalı.
- Başparmak ile işaret parmağının halka görünümü, sağ kolun taşıma pozu ve parmak teması hâlâ açık. Bu ölçümde parmak yüzeyleri arası mesafe ölçülmedi.
- Bu karşılaştırma tek başına uzun otonom turu, yüklü hareketleri, cihazda kare hızını veya bütün haritayı doğrulamıyor. Redmi Note 8 Pro Çin sürümü, 8 GB RAM, 1280×720, 60 FPS (saniyede kare) için sıcak cihazda üç tekrar bekliyor.

## Yeniden çalıştırma

Oyun varlıklarını Godot ile içe aktardıktan sonra bu klasörden aşağıdaki komutu çalıştır. Çıktı dizini yeni olmalı. Python 3 standart kitaplığı yeterli.

```sh
bash calistir.sh /tmp/ada-04-yeni
```

Düz, 18° çıkış, iniş ve çapraz eğimde beş hız var. Her hızda 35. adımda kayda başla, 36’da hareket ver, 130–729 arasında 600 sabit örnek al, 730’da bırak, 831’e kadar kaydet. Hücreler 2×2 m. Gerçek adada 30–389 aralığı kaydedilir. 48’de yürü, 160’ta koş, 192–329 arasında aşağı bakıp geri dön, 284’te yavaşla, 300’de bırak.

| Kayıt | Ayrıştırılan etki |
|---|---|
| base | 03 referansı |
| frozen | Görsel poz sabit, fizik ve bakış girdisi çalışır |
| unlock | Basan ayağın dünya konumuna sabitlenmesi kapalı |
| plane | Aynı sabitlemesiz durum ve kökün altından geçen yatay ayak referansı, yalnız yapay yüzeyde |
| unframe | Yalnız ilk şahıs kol kadrajı etkisi kapalı |
| tempo | Mevcut Blender eğrileriyle ritim, destek, uçuş ve kalça denemesi |
| trial | Aynı ritim denemesine sol dirsek hareketi eklenmiş |

[Özetleyici](ozet.py) her kayıt için sonlu değerleri, uzunluğu, örnek sırasını ve fizik eşitliğini sınar. Sol dirsek karşılaştırmasında faz, dizler, baş, kalça ve göz de eşleşmelidir. Topuk ve ön taban, [mevcut ölçüm kodunun](../olcum/temas.gd) gerçek model yüzeyi noktalarıdır. Tam basışta ilk örnekten destek süresinin %80’ine kadar en az üç örnek alıp en büyük yatay uzaklığı hesaplıyoruz. Adada 75–289 aralığı kullanılır. Topuğun yuvarlanması da bu uzaklığa girer. Değişken destek süresi yüzünden eski sabit fazlı otonom ölçümlerle birleştirme.

### Kamera kaydı

Grafik ekranı olan bir ortamda oyun dizininden aşağıdaki örneği çalıştır. Yan ve ön kamera aynı birinci şahıs pozunu dışarıdan çeker. Kafa yalnız dış çekimde görünür. Normal üçüncü şahıs takip kamerası ayrı bir deneydir.

```bash
out=$(mktemp -d)
tool=../ADA-PLANI/14-performans/teshis04
for mode in base trial; do
    id=03
    if [[ $mode == trial ]]; then id=04; fi
    for view in eye side; do
        size=960x540
        args=()
        if [[ $view == side ]]; then size=768x432; args+=(--side); fi
        ADA_CAPTURE="$out/$view$id" godot --disable-vsync --audio-driver Dummy --resolution "$size" \
            --fixed-fps 60 -s "$tool/kayit.gd" -- "$mode" --adim03 --island --film "${args[@]}"
    done
    cmp "$out/eye$id/run.csv" "$out/side$id/run.csv"
done
bash "$tool/film.sh" "$out"
```

Kare numarası i için fizik adımı 30 + 2i. Ön çekim için `--side` yerine `--front`, seçili 20 kare için `--film` yerine `--quick` kullanılır. Deneysel dikey görüş açısı için `--62` veya `--74` eklenebilir. Varsayılan 68°. [Video betiği](film.sh) FFmpeg ve DejaVu Sans Bold kullanır. Kayda yapay ara poz eklenmez. Yarı hızda aynı kareler tekrarlanır.

## Bağımsız inceleme ve sonraki sıra

Ayrı ajan dört çekimdeki ardışık karelerle kemik kayıtlarını kontrol etti. Ana uygulayıcı da aynı bulguları kayıttan denetledi. İkinci tam çalıştırmanın özet dosyası ilkiyle eşleşti. Her açı için 180 kare ve 360 ölçüm var. Yan ve göz çekimlerinin ölçümleri kendi sürümlerinin görüntüsüz kaydıyla birebir aynı. 62°, 68° ve 74° göz çekimlerinde aynı pozlar karşılaştırıldı. 62° görüntüyü sıkıştırıyor, 74° çevreyi daha çok gösteriyor. Sol elin halka biçimi kalıyor. Oyunda 68° korundu. Önden çekimler seçili karelerle sınırlı.

| Açık risk | 03 | 04 denemesi |
|---|---:|---:|
| Düz 1,4 m/sn, dört taban noktası da 1 cm üzerinde | %3,3 | %17,8 |
| Düz 2,2 m/sn, aynı ölçü | %3,7 | %30,3 |
| Fren başlangıcında dört taban noktası da 2 cm üzerinde, 284–299 | 3/16 | 12/16 |
| Fren başlangıcında sol elin dünya yönündeki en büyük değişim | 4,76° | 9,94° |

İşaretler bütün tabanı temsil etmiyor. Parmak ucu teması ayrıca denetlenmeli. Koşuda iki ayak da bir süre havada kalabilir. Aynı anda fren komutu verilse bile adımın evresi değişti. Sonucun tekrarlanıp tekrarlanmadığını farklı basışlarda ölç. Elin dünyaya göre dönüşü tek başına bilek burulması göstermez.

1. [x] Kapsül, zemin, kalça, baş, kamera, iki taban, dizler ve dirsekler için eşzamanlı karşılaştırma.
2. [x] Pozu dondurma, ayak kilidi, eğim katkısı ve kol kadrajını ayrı inceleme. Ritim ve dirsek için yalnız kayıt aracında iki deney.
3. [ ] İlk sırada yürüme ve koşu destek sürelerini ayır. 1,4 ve 2,2 m/sn hızda ayak ucu işareti ekle. Sağ ve sol destekten farklı zamanlarda frenle. Hız, fizik veya kamera değişmesin. Kritik ölçüler kötüleşirse denemeyi oyuna alma.
4. [ ] Eğimli duruşu kalçadan başlayarak çöz. Serbest elin başparmak ve parmaklarını Blender’da yakından denetle. Gerekirse dirsek yüzeyi ve kemik ağırlıklarını kontrol et. Sağ kolun taşıma pozunu ayrı karşılaştır.
5. [ ] Aynı uzun otonom turda tipik ve en kötü sapmayı, kol geçişini ve kameraları denetle. Yeni aday için bağımsız incelemeyi tekrarla. Sonra cihaz deneyi ve kullanıcı değerlendirmesi.

03’te mevcut temas testi ve 6.163 adımlık gözlem testi tekrar geçti. 16 temas ve dört teslimat görüldü. 04 kayıt aracı yalnız elle sürüş denemesidir. Bu testlerin sonucu 04’e aktarılmadı. Geri dönüş için dış kayıt betiği olmadan oyunu aç. Ayrı deney dosyaları yalnız `ADA-PLANI` altında tutulur.
