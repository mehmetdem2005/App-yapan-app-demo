# Mühendislik kaydı

[Proje listesi](README.md) · [Harita tasarımı](../ada-fethi/docs/MIMARI-KARARLARI.md) · [Test komutları](../ada-fethi/OTONOM.md)

## Birlikte geliştirme

Agentic Engineering (ajan destekli mühendislik) için her küçük değişiklikte sorunu ölç, iki uygulanabilir seçeneği aynı ölçütlerle karşılaştır, öneriyi ve maliyeti açıkla. Kullanıcı kritik kararı verir. Ardından küçük değişiklik, test, görsel inceleme ve kayıt gelir. Terimleri ilk kullanımda Türkçe açıkla. Kullanıcının sistemi öğrenebilmesi için hangi dosyanın hangi davranışı neden değiştirdiğini örnekle anlat.

### Açık kararlar

| Karar | Seçenekler ve etkisi | Durum |
|---|---|---|
| Hedef cihaz ve bütçe | 60 FPS (saniyede kare) için 16,67 ms, 30 için 33,33 ms. Cihaz, çözünürlük, pil ve oyuncu sayısı birlikte seçilir. | Onay bekliyor |
| Kazı kapsamı | Kıyı yüksekliği, ada genelinde yükseklik veya hacimsel arazi. Mağara ve altı oyulan biçimler hacimsel çözümde bellek, ağ ve çarpışma maliyetini büyütür. | Kıyı önceki tasarım, genişletme açık |
| Motor ve çizim | Çalışan sürüm Godot 4.7.2 GL Compatibility (uyumluluk çizicisi). Eski belgede 4.8 Mobile (mobil çizici) hedefi var. Geçiş için eş cihaz karşılaştırması gerekir. | Onay bekliyor |
| Görsellik | Parıltı, yansıma, aydınlatma, gölge, sis, su, son görüntü işlemleri ve pahalı efektler. Maliyet, kapatma yolu ve örnek kare sun. | Her kritik değişiklikten önce sor |
| Veri ve yayın | Ağ sahipliği, sunucu maliyeti, kayıt biçimi, harita geçişi, büyük klasör taşıması, yeni bağımlılık, normal dala birleştirme veya yayın. | Önceden sor |

Karar kaydı alanları — tarih, problem, seçenekler, ölçüm, öneri, risk, geri alma, kullanıcının açık yanıtı, uygulanan sürüm. Sessizlik onay sayılmaz.

## Çalışan kod ve önerilen sınırlar

- 02–05 · `scripts/island_demo.gd` hareket ve kamerayı yönetiyor. `scripts/woodcutter.gd` iskeleti çözüyor. `tools/forest_motion.py` Blender eğrilerini üretiyor. Eksik alanlar gerçek yürüyüş klipleri, dönüş geçişleri, bilek sınırları, kayma ölçümü ve temas dışı vücut çakışması.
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
