# Kırılmış Burun

İlk sabit ada, yaklaşık 244 × 131 m kara boyutunda. Güneye açılan geniş kumsal alçak batı burnunun arkasında kalır. Kuzey sırtından inen bir vadi koya açılır. Doğu burnunda ve kuzeybatı yamacında gelecekteki kayalıklar için daha sert eğimler hazırlandı.

- `source/island.blend` Blender’da düzenlenebilir çıplak arazi.
- `island.glb` Godot’a aktarılmış, sadeleştirilmiş arazi.
- `height.png` Kaynak yükseklik ağı, gerçek 16 bit gri tonlu PNG. Her örnek 1 m aralıklı. İlk satır Godot’ta düşük Z tarafında, sütunlar artan X yönünde. Metreye dönüştürmek için `terrain.json` içindeki alt ve üst sınır kullanılır.
- `preview.tscn` Godot’ta adayı su seviyesine göre incelemek için açılabilen bağımsız sahne.

Orman sınırı, domuz açıklığı ve sincap koruluğu terrain.json içinde gelecek yerleşim için işaretlendi. Ada Godot’ta önizlenebilir. Kazılabilir kıyı ve maç sistemi sonraki uygulama aşamalarında bağlanacak.

Arazinin yeniden üretimi için proje klasöründen `blender -b --python-exit-code 1 --python tools/build_first_island.py -- --preview` çalıştırılabilir.
