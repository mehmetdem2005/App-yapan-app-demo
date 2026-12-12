# 01 · Teknik sözlük

[Proje listesine dön](../README.md)

**Kavram** — Ortak dil ve yöntem seçimi

## Sırayla yapılacaklar

- [ ] Motion Capture (hareket yakalama) veya elle anahtar poz üretimini aynı yürüyüşte karşılaştır. Root Motion (kök hareketi) ile klipten gelen mesafeyi ölç.
- [ ] Motion Matching (hareket eşleme) için klip kapsamı, arama süresi ve bellek maliyetini ölç. Inertialization (ataletle geçiş) ile ani poz değişimini sönümle.

## Kabul deneyi

- [ ] Aynı dönüşün iki kaydı, ayak kayması, bellek ve kare süresi karşılaştırması.

Sonucu, sürümü ve ölçümü ana listeye bağla. İlgili kararlar için [mühendislik kaydını](../MUHENDISLIK.md) oku.

## 12.12.2026 · İlk ölçüm

- **Frame time (kare süresi)** bir karenin tamamlanmasına kadar geçen süre. 60 kare/sn hedefinde bütçe yaklaşık 16,67 ms.
- **Foot planting (ayağı zemine sabitleme)** destek anında ayağın zemin üzerindeki konumunu koruma. **Foot sliding (ayak kayması)** beklenen destek süresince istenmeyen yer değiştirme.
- **Skinning (deri deformasyonu)** model yüzeyinin kemik ağırlıklarına göre hareket etmesi. Bir topuk noktasını hem ayak hem alt bacak etkileyebilir.
- **Turn in place (yerinde dönüş)** ileri ilerleme olmadan ağırlığı bir ayaktan diğerine aktararak yön değiştirme.
- **Local space (yerel uzay)** üst kemiğe göre, **world space (dünya uzayı)** sahnenin sabit eksenlerine göre ölçüm. [Ön kol örneği](../14-performans/ILK-OLCUM.md)
