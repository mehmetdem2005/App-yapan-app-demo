# Ada Fethi • Otonom kamp denemesi

Android 09 Kuzgun Limanı, masaüstü Kırılmış Burun ile açılır. Android uygulama kimliği
`com.mehmetdemirel.adafethi.manuel09`. Üretim dalı `game/ada-fethi` değişmez.

- Android paketi **Ada Fethi Kuzgun 09** doğrudan oyuncu kontrolünde açılır. Gözlem düğmesi yapay zekâyı isteğe bağlı başlatır. Masaüstünde gözlemle açılır.
- P veya Manuel/Gözlem ile kontrolü değiştir. Devam eden hareketin bitmesini bekle.
- V veya Kamera ile göz hizasına geç. Üçüncü şahısta sürükleyerek etrafında dön.
- T veya hız düğmesi ile gözlem sırasında yarı hız ve tam hız arasında geçiş yap.
- Doğrudan manuel başlatmak için `godot -- --manual` kullan.

Karar sistemi yereldir. Yakın ağaçları erişim, eğim ve mesafe üzerinden
değerlendirir. A* ızgarası başlangıcın çevresinde 37,5 metrelik bir alanı kapsar.
Her devrilmeden sonra bir odun paketi alınır. Dört teslimat sırasıyla döşeme,
direkler, duvarlar ve çatıyı kurar. Tamamlandıktan sonra karakter keşfe devam eder.
Bu testte kullanım alanı tek barınakla sınırlıdır. İnşaat parçalar halinde
canlandırılır. Malzeme işleme ve her tahta için bağımsız fizik simülasyonu yoktur.

## Hareket ve doğrulama

Blender 4.3 ile proje dizininde `blender -b -P tools/forest_motion.py` çalıştır.
Dört hareketin Bézier kontrol eğrileri 60 Hz örneklenir.
`assets/characters/forest_motion.json` ve `forester.glb` yeniden üretilir.
Blender kontrol sahnesi /tmp/ada-controls.blend dosyasına yazılır.
İskelet çözümü, iki ayak için arazi örnekleme ve kesim noktasına uyarlama Godot'ta yapılır.
Çim kartları ve bitki dağılımı world/grass-cards-v01 dalındaki 505d2ca sürümünden
uyarlandı. Kaynaklar assets/grass/SOURCE.json içinde.

Godot 4.7.2 ile aşağıdaki komutlar ada-fethi dizininde çalışır.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s tests/chop.gd
godot --headless --fixed-fps 60 -s tests/observer.gd
ADA_SEED=5 godot --headless --fixed-fps 60 -s tests/observer.gd
CHOP_OUT=/tmp/third godot --fixed-fps 60 --resolution 960x540 -s tools/chop_video.gd -- --full --hud
CHOP_OUT=/tmp/first godot --fixed-fps 60 --resolution 960x540 -s tools/chop_video.gd -- --full --first
```

Görüntü aracı gerçek sahnede 191827 tohumunu kullanır. Tam kayıt seçilmiş zaman
aralıklarından saniyede 30 kare çıkarır. Ses ayrıca eklenebilir.
Testler kemik hedeflerini ve olay zamanını ölçer. Deri, giysi ve parmakların
her karede çakışmadığını kanıtlamaz.
