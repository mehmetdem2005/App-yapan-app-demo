# Redmi Note 8 Pro · Mobil deney formu

[İlk ölçüm](ILK-OLCUM.md) · [Kalıcı liste](../README.md)

**Kullanıcı kararı · 12.12.2026** Çin sürümü, 8 GB RAM, 128 GB depolama. Yatay 1280×720 iç çizim çözünürlüğü. Hedef 60 FPS (saniyede kare), kare bütçesi 1000 / 60 ≈ 16,67 ms. Donanım testi bekliyor. Sürümden cihaza özgü hız tahmini yapılmayacak.

## Deneyden önce

1. Test paketinin uygulama kimliği, kaynak sürümü, Godot sürümü, çizici, Android ve MIUI sürümü, performans modu, ekran yenileme hızı, pil yüzdesi ve şarj durumunu kaydet. Aynı derleme türlerini karşılaştır.
2. Projedeki 1152×720 mantıksal pencere ölçüsü arayüz referansı. Telefonun ekran ölçüsü veya 720p MP4 etiketi de iç çözünürlüğü kanıtlamaz. Deneme sırasında 3B çizim hedefinin gerçek piksel ölçüsünü kaydet. Hedef dışı koşuyu ayrı sakla. Cihazın ekran ve sistem ayarlarını değiştirme.
3. Yalnız test paketinde 191827 başlangıç değerini sabitle. Aynı kamerayı ve hızı kullan. Serbest zaman akışında ölç. Sabit hızla video kaydı, iskelet örnekleme, ekran kaydı veya hata ayıklayıcı bağlıyken alınmış sayıları ayrı tut.
4. İlk yüklemeyi ve gölgelendirici hazırlığını ayrı kaydet. Cihazı aynı rotayla ısıt. Sıcaklık ve hızın zaman içindeki değişimini yaz. Kararlı durumda dört teslimatı kapsayan aynı rotayı en az üç kez ölç. Her tekrarın süresini, örnek sayısını ve başlangıç sıcaklığını sakla.

## Sonuçlar

| Aynı sürüm ve kamera | Süre ve kare sayısı | Ortanca / p95 / p99 ms | 16,67 ms üstü kare oranı | Bellek zirvesi | Başlangıç / bitiş sıcaklığı ve pil |
|---|---|---|---|---|---|
| 1 | Bekliyor | — | — | — | — |
| 2 | Bekliyor | — | — | — | — |
| 3 | Bekliyor | — | — | — | — |

Yavaş kareleri sahnedeki fizik adımı ve eylemle birlikte kaydet. İşlemci, grafik işlemcisi, çizim çağrıları, fizik, animasyon ve bellek ölçümlerini mümkünse ayrı al. Cihazın vermediği sayaçları “ölçülemedi” olarak işaretle. Yerel deneyde ağ sonucu yok. Kıyı, orman, inşaat ve kalabalık iskele için ayrı yük senaryoları aç. Kullanıcı onayı olmadan kaliteyi düşürme, çözünürlüğü değiştirme veya pahalı efekt ekleme.

**Karşılaştırma kuralı.** Değişiklik başına tek etken. Önce ve sonra aynı telefonda aynı koşullar. Ortalama 60 değerinin yanına yavaş kare oranını ve en uzun kareleri ekle. Cihazda çalışan ölçüm paketi ve veri dışa aktarma yöntemi ayrıca planlanacak. Bu form bir Android derlemesi içermez.
