# Karaçam 06 · Kırılmış Burun

[Kalıcı liste](../README.md) · [Modül 05](README.md) · [Oyun kodu 7334f1d](https://github.com/mehmetdem2005/App-yapan-app-demo/commit/7334f1d25ca5377078fb7d5559493c6061612799) · [Android denemesi](https://github.com/mehmetdem2005/App-yapan-app-demo/actions/runs/48998148398)

12.12.2026 · Yalnız gözlem dalı. İstek, mevcut dokuları koruyup ağacın biçimini geliştirmek. Hareket 05 kullanıcı tarafından beğenilmedi ve sonraya bırakıldı.

## Yapılanlar

- [x] Aynı kameradan eski ve yeni ağaçları karşılaştır. Yakın görünümde düz uzanan ana dallar, uzak görünümde gövdenin iki yanında kopuk görünen iğne kümeleri saptandı.
- [x] [Geometri üretimi](../../ada-fethi/moduller/05-agac/karacam.gd) gövdenin birleşik yüzlerini korur. Dal çıkışlarını LIMBS tablosundaki yükseklik, yön, yatay erişim ve yükseliş belirler. Dal dışa doğru incelir, aşağı kıvrılır, ucunda yükselir. İki yan sürgün ve kuru dal kalıntıları yakın görünümde seçilir. İğneler aynı dokunun dört bölümünü kullanan yüzlere yerleşir.
- [x] 34 ağacın 22’si daha alçaktan dallanan sık biçimi, 12’si daha yukarıdan başlayan geniş biçimi kullanıyor. Ölçeği 0,88'i geçenlere geniş biçim atanır. [Orman kodu](../../ada-fethi/scripts/pine_forest.gd) aynı kuralı yakında ve toplu çizimde kullanır. Yerleşim, ölçek ve yönler korunur.
- [x] [Gövde kodu](../../ada-fethi/assets/karacam/devrilebilir_cam.gd) iki modeli ilk kullanımda üretip paylaşır. Orijinal kütük, gövde boyu, kesim çevresi, devrilme örnekleri, malzemeler ve dokular korunur. Yeni dallar görseldir. Dalların tek tek yere temas etmesi hesaplanmaz. Işık, fizik ve karakter değişmedi.

## Maliyet ve sınır

LOD (uzaklığa göre ayrıntı düzeyi) başına gövde ve tepe üçgenleri. Ortak kütük hariç.

| Düzey | Eski | Sık | Geniş |
|---|---:|---:|---:|
| Yakın | 5.434 | 4.800 | 4.250 |
| Orta | 1.878 | 1.856 | 1.616 |
| Uzak | 554 | 542 | 478 |

Tek biçim, ormanın tamamında beş MultiMesh (aynı modeli toplu çizme) grubuyla çalışıyordu. İki biçim dokuz grup kullanıyor. İkinci biçim, aynı siluetin tekrarını azaltıyor. Her karede bütün grupların görünmesi gerekmiyor. Uzakta daha geniş iğne yüzlerinin kapladığı piksel alanı da maliyeti etkiler. Üçgen sayısı tek başına kare hızını göstermez. Model hazırlığı bulutta iki çalıştırmada 43 ve 85 ms sürdü. İkinci ölçümle eşzamanlı video üretildi. Bu süreler yalnızca modellerin ilk hazırlığını kapsar.

## Yeniden deneme

Godot 4.7.2 ile ada-fethi klasöründen çalıştır. Görüntüler için grafik oturumu gerekir.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s ../ADA-PLANI/05-agac/denetim.gd
godot --headless --fixed-fps 60 -s tests/chop.gd -- --adim05
godot --headless --fixed-fps 60 -s tests/observer.gd -- --adim05
godot --headless --fixed-fps 60 -s tests/smoke.gd
ADA_CAPTURE=/tmp/agac-kare godot --fixed-fps 60 --audio-driver Dummy --disable-vsync --resolution 1280x720 -s ../ADA-PLANI/05-agac/gorunum.gd
ADA_CAPTURE=/tmp/agac-film godot --fixed-fps 24 --audio-driver Dummy --disable-vsync --resolution 1280x720 -s ../ADA-PLANI/05-agac/gorunum.gd -- --film
ffmpeg -framerate 24 -i /tmp/agac-film/%03d.jpg -c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 16 -movflags +faststart Karacam-06.mp4
```

- [x] [Denetim](denetim.gd) her ağacı 50, 25, 8, 22, 50 metre sırasıyla örnekledi. 170 kontrolde 0 hata. Kütük ve tepe sayıları, yakın biçim, uzaklık grubu, iki modelin malzemeleri ve kesim çevresi kontrol edildi.
- [x] Kesimden sonra 75 sağlık ve 49 takip karesi. Gözlemde 16 temas, dört teslimat ve tamamlanan barınak. Temel oyun testi geçti.
- [x] [Görünüm aracı](gorunum.gd) ile dokuz sabit açı. Karşılaştırma tabanı 26e4e45. Başlangıç noktası, yamaç, ağacın altı ve uzak plan aynı kameralarla incelendi. Kamera turu için 24 kare/sn video ayarı kullanılır.
- [ ] Redmi Note 8 Pro üzerinde 1280×720 hedefinde yaklaşma, uzaklaşma ve dalların altından bakış sırasında kare süresini ve uzak model değişiminde görülebilen sıçramayı kontrol et. İki biçim hâlâ tekrarlanabilir. Yeni biçimler eklemeden önce maliyeti ölç.
- [ ] Kesilen ağaçta görünen dal uçları ile zemin arasındaki farkı farklı eğimlerde incele. Fizik değişikliği ayrı onay gerektirir.

Geri alma için gözlem dalında yalnız 7334f1d değişikliğini tersine çevir. Orijinal GLB (üç boyutlu model dosyası) ve doku kaynakları depoda aynen duruyor.
