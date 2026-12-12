# 12 · Yapay zekâ ve gözlem

[Proje listesine dön](../README.md)

**Kavram** — Utility AI (faydaya göre seçim) ve GOAP (hedefe yönelik eylem planlama)

## Manuel 07 · Sağ üst düğmeler

- [x] Çizim ve dokunma aynı düğme alanını kullanır. Dokunma koordinatları arayüzün yerel koordinatlarına çevrilir. Mobil düğmeler 150×64 birim ve ekran kenarından 54 birim içeride.
- [x] [Dokunma deneyi](manuel.gd) mobil özellikleri etkin masaüstü paketinde 1280×720, 1560×720 ve 2340×1080 boyutlarında kamera, gözlem, manuel dönüş, hareket seçimi, çubuk ve durmayı doğruladı.
- [ ] Redmi Note 8 Pro üzerinde fiziksel dokunmayı doğrula. Android 07 ayrı uygulama kimliğiyle kurulur.

## Karaçam 06 · Manuel açılış · 12.12.2026

- [x] Android test paketi **Ada Fethi Manuel** adıyla, `com.mehmetdemirel.adafethi.manuel` kimliğiyle açılır. Eski otonom uygulama kurulu kalabilir. Masaüstünde eski başlangıç korunur. Her iki mod da [aynı sahneyi](../../ada-fethi/scripts/island_demo.gd) kullanır.
- [x] Sol çubukla hareket et, sağda sürükleyerek bak, Kamera ile bakış açısını değiştir. Koş düğmesini hareket sırasında basılı tut. Ağaç etkileşimi Vur düğmesinde. Gözlem otomatik çalışmayı başlatır. Manuel kontrolü geri verir. Kesim sürüyorsa önce hareketin bitmesini bekle. Otonom barınak görevi manuel inşaat arayüzüne dönüştürülmedi.
- [x] [Dokunma kodu](../../ada-fethi/scripts/touch_controls.gd) üst düğmelerin çevresindeki boş alanda geçiş yapmaz. Mod veya uygulama odağı değiştiğinde eski hareket girdileri sıfırlanır.
- [x] [Sahne deneyi](manuel.gd) 60 Hz hızında 600 adım bekledi. Yatay kayma 0 m, kendi kendine kesim 0, kamp oluşturulmadı. Çubuk, sağ sürükleme, koşma, durma, kamera geçişi, düğme dışı dokunma, gözlem ve geri dönüş geçti. Bulutta 1280×720 manuel başlatma ile ve 1560×720 çözünürlükte Android ve mobil özellik etiketleri verilen masaüstü paketinde başlangıç parametresi olmadan denendi.
- [ ] Gerçek cihazda ekranın iki tarafında eşzamanlı dokunma, uygulamadan çıkıp geri gelme ve kare süresini ölç.

Godot 4.7.2 ile grafik oturumunda ada-fethi klasöründen yeniden çalıştır.

```sh
godot --fixed-fps 60 --audio-driver Dummy --disable-vsync --resolution 1280x720 -s ../ADA-PLANI/12-yapay-zeka/manuel.gd -- --manual
```

## Sırayla yapılacaklar

- [ ] Mevcut durum makinesi ve A* (maliyet tabanlı yol bulma) ile rota, engel ve malzeme akışını kaydet. Karar nedenlerini görünür yap.
- [ ] Enerji, açlık, susuzluk, hava, saat, kapasite, çevre ve barınak ihtiyacını puanla. Çok adımlı işler için sınırlı planlama dene. Karar değişimine eşik koy.

## Kabul deneyi

- [ ] Yedi başlangıç seçimi, yolu kapanan görev, hedef kaybı ve manuel devralma. Takılma süresi, tekrar sayısı ve karar maliyetini ölç.

Sonucu, sürümü ve ölçümü ana listeye bağla. İlgili kararlar için [mühendislik kaydını](../MUHENDISLIK.md) oku.
