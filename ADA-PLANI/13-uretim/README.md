# 13 · Blender ve Godot üretimi

[Proje listesine dön](../README.md)

**Kavram** — Animation Pipeline (animasyon üretim süreci)

## Sırayla yapılacaklar

- [ ] Ölçek, eksen, iskelet dinlenme pozu ve adlandırmayı sabitle. Video referansı, ana poz, ara poz, ağırlık aktarımı ve temas temizliği sırasını izle.
- [ ] Graph Editor (eğri düzenleyici) ile hız sürekliliği, NLA (doğrusal olmayan animasyon) ile katmanlar. Godot AnimationTree (animasyon ağacı), BlendSpace2D (iki eksenli karışım) ve SkeletonModifier3D (iskelet düzeltici) ile deneme.

## Kabul deneyi

- [ ] Blender ve Godot’ta aynı karede kök, el ve taban konumlarını karşılaştır. Kaynak dosyayı, lisansı, örnekleme hızını ve çıktı boyutunu kaydet.

Sonucu, sürümü ve ölçümü ana listeye bağla. İlgili kararlar için [mühendislik kaydını](../MUHENDISLIK.md) oku.

## 12.12.2026 · İlk ölçüm

- [x] [Blender denetimi](../14-performans/olcum/agirlik.py) ile gerçek karakterde dört yüzey noktasının kemik ağırlıkları doğrulandı. Kaynak dosya korunuyor.
- [ ] Hareket klipleri üretilince aynı zamanlarda Blender ve Godot konumlarını karşılaştır.

## 12.12.2026 · [Hareket 02](../08-goz-kamerasi/HAREKET-02.md)

- [x] Blender’da 40 karelik yürüyüş çevriminin kalça, göğüs ve el kontrol eğrileri üretildi. [Üretim betiği](../../ada-fethi/moduller/13-uretim/yuruyus.py) · [Oyun verisi](../../ada-fethi/moduller/04-hareket/adim.gd)
- [ ] Tam iskeletli başlangıç, bitiş ve dönüş klipleri ayrı aşama.

Depo kökünden Blender 4.3 ile yeniden üretmek için aşağıdaki komutu çalıştır. Betik oyun örnek tablosunu yeniden yazar. Çıktı dosyası kontrol eğrilerini içerir. Karakter ağı ve iskeleti Godot tarafındadır.

```sh
ADA_CURVES=/tmp/adim.blend blender -b --python-exit-code 1 -P ada-fethi/moduller/13-uretim/yuruyus.py
```

## 12.12.2026 · [Hareket 03](../04-hareket/KOSU-03.md)

Koşu kontrol eğrileri Blender 4.3.2 ile üretildi. Depo kökünde `ADA_RUN_BLEND=/tmp/kosu03.blend blender -b --python-exit-code 1 -P ada-fethi/moduller/13-uretim/kosu.py` denetim eğrilerini kaydeder ve oyun örnek tablosunu yeniden üretir. Model Godot tarafındadır.
