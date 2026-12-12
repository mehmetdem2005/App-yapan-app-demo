# 04 · Yürüme ve koşu

[Proje listesine dön](../README.md)

**Kavram** — Locomotion (yer değiştirme) ve Stride Warping (adım uzunluğu uyarlaması)

## Sırayla yapılacaklar

- [ ] Blender’da önce bekleme, iki ayakla başlangıç, yürüyüş, duruş ve 90° dönüş hazırla. Basış anlarını işaretle. Hız ve yönü iki boyutlu karıştır.
- [ ] Orientation Warping (yön uyarlaması), yerinde dönüş, geri ve yan adım, koşu, eğim, çömelme, sıçrama, iniş, yük ve sendeleme ekle.

## Kabul deneyi

- [ ] Düz zemin, sekiz çizme, ani duruş, 180° dönüş, çapraz yamaç ve yükle dönüşte adım mesafesini gerçek hızla karşılaştır.

Sonucu, sürümü ve ölçümü ana listeye bağla. İlgili kararlar için [mühendislik kaydını](../MUHENDISLIK.md) oku.

## 12.12.2026 · İlk ölçüm

- [x] [Başlangıç verisi](../14-performans/ILK-OLCUM.md) alındı. Ada dönüşü 25,93 cm, düz kontrol 25,79 cm. Bunlar birer sol basış.
- [ ] [Karardan sonra](../02-mimari/VERI-AKISI.md) sağ ve sol destekle ayrı deneme. Girdileri ve ölçüm tanımını koru.

## 12.12.2026 · [Hareket 02](../08-goz-kamerasi/HAREKET-02.md)

- [x] Yürüyüşte kalça ve omuz karşı dönüşü, serbest kol, eğimde kısalan adım ve orta çizgi denetimi eklendi. [Denetim betiği](denetle.sh)
- [ ] Otonom turda sağ topuk 1286–1300 aralığında 17,34 cm kaydı. Dönüş kararı açık.

## 12.12.2026 · [Hareket 03](../04-hareket/KOSU-03.md)

Koşu için 36 karelik ayrı çevrim, bağımsız sol kol, hız ve adım geçişleri eklendi. Yürüme ritmi ve dirsek esnekliği açık.

## 12.12.2026 · [Hareket 04 teşhisi](../14-performans/teshis04/README.md)

- [x] 03 hızlı yürüyüşte 233, koşuda 200 adım/dk ölçüldü. Oyun dışındaki ritim denemesinde 161 ve 194 adım/dk. Sol dirsek koşuda daha çok açılıyor.
- [ ] Yürüyüşte destek süresini ve frenlemede havada kalmayı düzelt. Düz koşuda tipik topuk sapmasını azalt. Deneme oyuna alınmadı.

## 12.12.2026 · [Hareket 05](../14-performans/yuruyus05/README.md)

- [x] Adım mesafesi, topuktan parmağa geçiş, ağırlık aktarımı, iki aşamalı duruş, diz açılması ve dirsek salınımı gözlem dalına eklendi. M veya Hareket 01 ile 05 açılır.
- [ ] Özellikle 2,2 m/sn yük alma titremesi, 0,85 m/sn sert kare ve yamaçta parmak batması açık.
