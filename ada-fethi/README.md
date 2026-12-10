# Ada Fethi

Ada Fethi, küçük hazır takımada haritalarında geçen 3B hızlı fetih oyunudur. Harita rastgele üretilmez. Oda harita listesinden birini seçer. Seçilen harita sürümü maçtan önce indirilip cihazda saklanır. Maçta en fazla 20 ada bulunabilir. Tasarlanan arazi mimarisinde kıyı toprağı azar azar kazılır, el arabası veya çuvalla taşınır ve başka kıyıya dökülerek adalar büyütülür. Bu arazi mimarisi planı henüz prototipe uygulanmış değildir.

Harita, kazma, el arabası, gemi kargosu, kaynak toplama ve çevrimiçi eşitleme kararları için [mimari karar kaydına](docs/MIMARI-KARARLARI.md) bak.

İlk sabit ada **Kırılmış Burun** ve dokuz yeni arazi ayrı ayrı incelemeye hazır. [Ada kataloğu ve Godot önizleme sahneleri](maps/README.md).

## Açılış

Godot 4.7.2 ile bu klasörü içe aktar ve F5 ile çalıştır. Şimdilik açılış, Kırılmış Burun üzerinde oyuncu ve mobil kontrolleri gösteren test sahnesidir. GitHub Actions masaüstü paketleri, Android 64 bit test APK’sı ve oyun içi önizleme görüntüsü üretir. LAN için oda sahibinin ekrandaki IPv4 adresini diğer oyuncuların **Odaya katıl** alanına yaz. Varsayılan bağlantı UDP 24680 kullanır.

Test sahnesinde ekrandaki sol çubuk hareket, **KOŞ** düğmesi hızlanma, sağ tarafı sürüklemek kamera kontrolüdür. Bilgisayarda **WASD** veya yön tuşlarıyla yürü, **Shift** ile koş. Sol tıklama fareyi kameraya bağlar. Karaçama yaklaş ve nişanı gövdeye getir. **Space** veya **VUR** ile dört vuruşta ağacı devir. Uzak çamlar mesafeye göre sadeleşir ve toplu çizilir. Devirdiğin ağaç ile kütüğü sahnede kalır.

| Kontrol | İşlev |
|---|---|
| WASD / yön tuşları / ekran okları | Yürü, yüz veya gemiyi sür |
| Space / Vur | Palmiye kes, demir çıkar, rakibe vur veya toplu geminin topunu ateşle |
| F / Dal | Palmiyeden uzun dalı topla |
| E / Etkileş | Gemiye bin, kıyıda in veya rakip doğma noktasına bayrak dik |
| Q / Kaz | Kıyıdan toprak çıkar veya eski dolguyu sök |
| R / Doldur | Baktığın sığ suya toprak ekle |
| 1 | İskelede tomruğu keresteye, lifi ipe, cevheri çiviye işle |
| 2 / 3 / 4 | Kayık, yelkenli veya toplu geminin sıradaki parçasını ekle |
| Minimap altındaki ada düğmeleri | İttifak teklif et, kabul et veya ittifakı tek taraflı boz |

İlk kayık için bir uzun palmiye dalı topla ve bir ağacı kes. Malzemeyi tahta iskelede işle, omurgayı ve kürekleri sırayla tak. Sonraki gemiler demir cevherinden üretilen çivileri de ister. İşlenen malzemeler tezgâhta ortaktır. Açıkta yüzmek dayanıklılığı tüketir.

Bayrak doğma noktasında dikilir ve minimap anında sahibini gösterir. Eski takımın hayatta kalan üyeleri bayrağı geri alabilir. Ana adası başka takımın elindeyken ölen oyuncu elenir. Tüm adaları kontrol eden ve diğer takımları eleyen takım kazanır.

Test oyuncusu Kay Lousberg’in KayKit Adventurers paketinden alınan CC0 Rogue GLB modelidir ve `Idle`, `Walking_A` ve `Running_A` kliplerini kullanır. Lisans bilgisi `assets/third_party/` altındadır. Kara boyama katmanları ortak arazi shader'ında.

Devrilebilir karaçamın Blender kaynağı `assets/source/devrilebilir_karacam.blend` dosyasındadır. **Scripting → Run Script** ile aracı aç. 3B görünümde **N → Ada Fethi** panelinden seed'i değiştirip ağacı yeniden üretebilirsin. Dışa aktarılan model `assets/karacam/karacam.glb` yolunda kullanılır. Kabuk dokusu Dimitrios Savva'nın CC0 taramasıdır. [Pine Bark · Poly Haven](https://polyhaven.com/a/pine_bark)

## Yerel doğrulama

```sh
blender -b --python-exit-code 1 --python tools/build_assets.py
godot --headless --path . --import
godot --headless --path . --script res://tests/smoke.gd
```
