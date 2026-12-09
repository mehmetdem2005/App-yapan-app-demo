# Ada Fethi

Ada Fethi, küçük hazır takımada haritalarında geçen 3B hızlı fetih oyunudur. Harita rastgele üretilmez. Oda harita listesinden birini seçer. Seçilen harita sürümü maçtan önce indirilip cihazda saklanır. Maçta en fazla 20 ada bulunabilir. Tasarlanan arazi mimarisinde kıyı toprağı azar azar kazılır, el arabası veya çuvalla taşınır ve başka kıyıya dökülerek adalar büyütülür. Bu arazi mimarisi planı henüz prototipe uygulanmış değildir.

Harita, kazma, el arabası, gemi kargosu, kaynak toplama ve çevrimiçi eşitleme kararları için [mimari karar kaydına](docs/MIMARI-KARARLARI.md) bak.

İlk sabit ada **Kırılmış Burun** işlenmemiş, dokusuz bir arazi olarak incelemeye hazır. [Ada dosyaları ve Godot önizleme sahnesi](maps/kirilmis_burun/README.md).

## Açılış

Godot 4.7.2 ile bu klasörü içe aktar ve F6 yerine F5 ile çalıştır. GitHub Actions masaüstü paketleri ve Android 64 bit test APK’sı üretir. LAN için oda sahibinin ekrandaki IPv4 adresini diğer oyuncuların **Odaya katıl** alanına yaz. Varsayılan bağlantı UDP 24680 kullanır.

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

Karakter yer tutucuları Godot içinde oluşturuluyor. Blender betiği palmiye ve gemi GLB dosyalarını yeniden üretiyor. Kara ve su dokuları shader üzerinden çalışıyor.

## Yerel doğrulama

```sh
blender -b --python-exit-code 1 --python tools/build_assets.py
godot --headless --path . --import
godot --headless --path . --script res://tests/smoke.gd
```
