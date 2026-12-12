# Ada Fethi · Kalıcı proje listesi

**Hedef** — Hazır takımadalarda kaynak topla, toprağı taşı, barınak ve gemi inşa et, takımınla adaları fethet. Yüksek kare hızı, okunaklı çevre, dengeli ses ve doğal hareket birlikte değerlendirilecek.

**Güncelleme 12.12.2026** · Gözlem dalı `test/ada-otonom-kamp` · Normal oyun `game/ada-fethi`. [Teknik kayıt ve onaylar](MUHENDISLIK.md) · [Önceki arazi kararı](../ada-fethi/docs/MIMARI-KARARLARI.md)

## Yapılanlar

- [x] Kırılmış Burun sahnesinde manuel ve otonom kontrol, kamera geçişi, yarı hız, odun taşıma ve dört aşamalı barınak prototipi. [a82e601](https://github.com/mehmetdem2005/App-yapan-app-demo/commit/a82e6013a4cc66caeeddff9f911b50c807a57fba)
- [x] Blender ile dört kesim eğrisi, eğime göre iki ayak çözümü, gerçek gövde yüzeyine temas ve talaş. [Gözlem testi](../ada-fethi/tests/observer.gd)
- [x] Basışta sınırlı ayak sabitleme, hız geçişleri, merkez imleci ve omuz kadrajı. Son kod denetimi 4e694ef. [Başarılı derleme ve testler](https://github.com/mehmetdem2005/App-yapan-app-demo/actions/runs/48980274151)
- [x] 21 modülün kapsamı, onay kararları ve kabul deneyleri yazıldı.

## Sıradaki çalışma

- [ ] **İlk iş** — 14 ve 03. Mevcut sürümde düz yürüyüş, eğim, dönüş ve yük taşımanın ölçümünü al. Aynı rota için iki kamerayı kaydet. Cihaz, çözünürlük ve hedef kare hızını kullanıcıyla belirle.
- [ ] 02 ve 17. Girdi, karakter denetleyicisi ve görsel poz arasındaki veri akışını çiz. İki oyuncu için işlem sahipliğini ve tekrar kurallarını örnekle. Kod taşıma kararını sun.
- [ ] 13, 03 ve 04. Blender’da küçük hareket setini yap. Birlikte incele. Ayak kayması ve geçişler kabul edilince genişlet.
- [ ] 05, 06 ve 07. Ağaç, taş ve yük yerleştirmeyi ortak temas sistemine bağla.
- [ ] 08, 09 ve 10. İki kamera ve imleçte aynı hedefi doğrula.
- [ ] 11 ve 21. Ortam tepkileri ve sesleri ölçerek ekle. Işık ve pahalı efekt kararları için önceden onay al.
- [ ] 16 ve 17. İki istemciyle küçük kıyı kazısı ve dolgu deneyi yap.
- [ ] 19, 18 ve 20. Yapı, gemi, kargo, ekipman ve fetih döngüsünü birleştir.
- [ ] 12 ve 15. Otonom ve manuel uçtan uca deneme, mobil ölçüm ve kullanıcı değerlendirmesi.

## Modül dizini

Numaralar önceki planla eşleşir. Uygulama sırası yukarıdadır. **Kısmi** çalışan bir alt bölüm, **Tasarım** yazılı karar, **Plan** uygulama bekleyen kapsam demektir. Modül dosyalarındaki kutular yeni kabul deneylerini takip eder.

| Klasör ve iş alanı | Durum |
|---|---|
| [01 · Teknik sözlük](01-terimler/README.md) | Plan |
| [02 · Karakter mimarisi](02-mimari/README.md) | Kısmi |
| [03 · Anatomi ve denge](03-anatomi/README.md) | Kısmi |
| [04 · Yürüme ve koşu](04-hareket/README.md) | Kısmi |
| [05 · Ağaç ve kaynak etkileşimi](05-agac/README.md) | Kısmi |
| [06 · Çevre ve engel geçişi](06-cevre/README.md) | Plan |
| [07 · Toplama, yaşam ve üretim](07-yasam/README.md) | Kısmi |
| [08 · Birinci şahıs](08-goz-kamerasi/README.md) | Kısmi |
| [09 · Üçüncü şahıs](09-takip-kamerasi/README.md) | Kısmi |
| [10 · Merkez imleci](10-imlec/README.md) | Kısmi |
| [11 · Yaşayan dünya](11-dunya/README.md) | Kısmi |
| [12 · Yapay zekâ ve gözlem](12-yapay-zeka/README.md) | Kısmi |
| [13 · Blender ve Godot üretimi](13-uretim/README.md) | Kısmi |
| [14 · Performans ve kalite](14-performans/README.md) | Plan |
| [15 · Teslim ve doğrulama](15-yol-haritasi/README.md) | Plan |
| [16 · Parçalı arazi ve kazı](16-arazi/README.md) | Tasarım |
| [17 · Çok oyunculu ve kayıt](17-ag/README.md) | Kısmi |
| [18 · Gemi, su ve yük](18-gemi/README.md) | Kısmi |
| [19 · Barınak ve üretim](19-yapi/README.md) | Kısmi |
| [20 · Takım, ekipman ve fetih](20-fetih/README.md) | Kısmi |
| [21 · Ses ve ambiyans](21-ses/README.md) | Kısmi |

## Her oturumun kapanışı

Tarihi, kanıtı ve açık riski ekle. Bir sonraki işi güncelle. Önceki kararları tarihçede sakla. Kullanıcıya yapılanlar, sıradaki iş, onay bekleyenler ve ana liste bağlantısını ver.
