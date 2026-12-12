# Ölçüm araçları

[Sonuçlar ve tanımlar](../ILK-OLCUM.md) · [Cihaz formu](../MOBIL.md)

Godot 4.7.2, Python 3, Bash, FFmpeg ve 1280×720 pencere açabilen bir Linux görüntü oturumu kullanıldı. Betikler `ada-fethi` dışında durur. Oyunun giriş sahnesi ve mobil paket ayarları değişmez. Komutları depo kökünde çalıştır. Sonuç klasörü yeni olmalı. Çekimlerde geçici görüntüler için yaklaşık 300 MB boş yer bırak.

```sh
godot --headless --path ada-fethi --import
bash ADA-PLANI/14-performans/olcum/calistir.sh /tmp/ada-olcum-01
```

Görüntü sunucusu olmayan Linux bilgisayarda ikinci komutun başına `xvfb-run -a` eklenebilir. Çiziciyi üretilen `ada-screen-1.log` içinde kontrol et. Yazılımsal çizim telefona genellenemez. Kayıt sırasında oyun penceresine girdi gönderme.

## Tek tek denetlemek için

| Betik | Sorumluluk |
|---|---|
| `giris.gd` | Manuel denemede 60–143 ve 212–295 adımlarında ileri, 158–205 arasında 48 eşit kamera girdisiyle 180° dönüş. |
| `temas.gd` | Gerçek ağırlıklı model noktaları, kemik kontrolü, zemin, açılar ve hedef hatası. `--manual --flat` için yalnız deney ömründe 24×24 m düz çarpışma yüzeyi oluşturur. |
| `tekrar.gd` | Manuel ve otonom koşuları fizik sınırlarında okur. Bir görüntü aralığındaki iki fizik adımını ayrı kaydeder. |
| `sure.gd` | İskelet izlemesi ve video kapalıyken mikrosaniye süreleri biriktirir. Sonda diske yazar. |
| `kayit.gd` | Seçili dört aralığı iki gerçek oyun kamerasından aynı zamanlarda örnekler. |
| `donus.gd` | Manuel kaydın konum, adım evresi ve yönü yeniden eşleşirse sol topuğun ölçülen izini yalnız yakın çekimde çizer. 166–204 işaretleri bu sürüme ait. Yeni klipte aralık değişirse tekrar belirle. |
| `ozet.py` | Örnek sayısını, düz kontrolü, 30/60/120 zamanlamalarını ve kamera rotalarını sınar. Kayma ve süre dağılımlarını yazar. |
| `agirlik.py` | Blender'da çalışma modelini yalnız bellekte açar. İki uygulamanın farklı köşe numaralarını dinlenme konumuyla eşler. |

Ham kayıt arşivinde görüntüler gerekmeden sonuç çıkarmak için klasör yolunu ver. Blender doğrulaması için ikinci komut isteğe bağlıdır.

```sh
python3 ADA-PLANI/14-performans/olcum/ozet.py /tmp/ada-olcum-01
blender -b --python-use-system-env --python-exit-code 1 -P ADA-PLANI/14-performans/olcum/agirlik.py
```

## Veri sözlüğü

- `ada-auto.csv`, `ada-manual.csv`, `ada-flat.csv` her fizik adımında sol ve sağ birer satır içerir. Mesafe metre, süre fizik adımı, hız m/sn, yön `yaw` radyan, eklem açıları derece. `slope=-1` zemin temasının bulunmadığını belirtir. `mode` değerleri `observer_brain.gd` içindeki sıra, manuel için −1.
- `heel`, `fore` topuk ve ön taban. `gap` yerden imzalı yükseklik. `rigid` sadece ayak kemiğine göre topuk. `gait` yürüyüş, `plant` çalışma duruşu, `load` yük karışım ağırlığı. `phase` ayak evresi. `stride` iki ayağı süren evre.
- `wrist_delta`, `ankle_delta` yerel açı farkı. `hand_world_delta`, `forearm_world_delta` dünya uzayında açı farkı. `hand_target_error` her el için son konum hatası. `wrist_error` ve `ankle_error` çözücünün iki taraftaki en yüksek değeri, iki satırda yinelenir. `head_y`, `hip_y` iskelet uzayında yükseklik.
- `ada-player-*.csv` ve `ada-replay-*.csv` manuel ve otonom kök hareketi. Buradaki `yaw` oyuncu gövdesi, temas dosyasında ise görsel karakter yönü. `ada-first/route.csv` ve `ada-third/route.csv` kare eşlemesi.
- `ada-cpu-*.csv` ve `ada-screen-*.csv` için `us` mikrosaniye. Her tekrarı ayrı değerlendir. Ölçüm süreci, cihaz ve başlangıç verisi değişirse yeni bir kayıt aç.

Zamanlama kontrolleri aynı sürümün tekrarlarını karşılaştırır. Sonraki animasyonun daha iyi olduğunu kendiliğinden onaylamaz. Eksik basışlarda ve yeni modelde önce eşik ve kemik eşlemesini gözden geçir.
