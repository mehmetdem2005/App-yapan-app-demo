# Kırılmış Burun

İlk sabit ada. Elle belirlenen kıyı çizgisi açığa bakan sert batı yamacını, alçak güney kumsalını ve doğuda iki burun arasına çekilen korunaklı koyu birleştirir. Batıdaki yamaçlar ve kuzeydoğu burnu gelecekte kaya yerleşimine ayrıldı. Koyun iç kıyısı kayık çıkarmak için alçak tutuldu.

- `source/island.blend` Blender’da düzenlenebilir çıplak arazi.
- `island.glb` Godot’a aktarılmış, sadeleştirilmiş arazi.
- `height.png` Kaynak yükseklik ağı, gerçek 16 bit gri tonlu PNG. Her örnek 1 m aralıklı. İlk satır Godot’ta düşük Z tarafında, sütunlar artan X yönünde. Metreye dönüştürmek için `terrain.json` içindeki alt ve üst sınır kullanılır.
- `preview.tscn` Godot’ta adayı su seviyesine göre incelemek için açılabilen bağımsız sahne.

Ada Godot’ta önizlenebilir. Kazılabilir kıyı ve maç sistemi sonraki uygulama aşamalarında bağlanacak.

Arazinin yeniden üretimi için proje klasöründen `blender -b --python-exit-code 1 --python tools/build_first_island.py -- --preview` çalıştırılabilir.
