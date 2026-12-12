# Hareketi kim yönetiyor?

[Kalıcı liste](../README.md) · [İlk ölçüm](../14-performans/ILK-OLCUM.md) · [İki oyuncu](../17-ag/IKI-OYUNCU.md)

12.12.2026 · Tasarım önerisi. Kod taşıması, ağ uygulaması ve fizik motoru değişikliği yapılmadı.

## Bugünkü durum

`island_demo.gd` içindeki `_physics_process` oyuncu veya `observer_brain.gd` girdisini alıyor. Karakteri `move_and_slide()` ile hareket ettiriyor. Gerçek yatay mesafeden hız hesaplıyor. `woodcutter.gd → pose()` bu hız ve yön değişiminden adım evresini üretiyor. Kamera son pozu okuyor. Bugün ileri adım ve yerinde dönüş aynı evreyi paylaşıyor. Karakter yerinde dönünce destek ayağı 25,93 cm yer değiştirebiliyor.

## Önerilen sorumluluklar

```mermaid
flowchart TD
    A["Manuel girdi"] --> C["02 · Hareket isteği"]
    B["12 · Gözlem zekâsı"] --> C
    C --> D["02 · Sabit zamanlı denetleyici"]
    D --> E["Hareket sonucu · kök, hız, dönüş, destek"]
    E --> F["04 · Temel poz ve ağırlık aktarımı"]
    C --> G["05–07 · Ortak etkileşim sorgusu"]
    E --> G
    G --> H["03 · Temas, erişim ve eklem düzeltmesi"]
    F --> H
    H --> I["08–09 · Kamera"]
    G --> J["10 · İmleç"]
    G --> K["17 · Yetkili eylem doğrulaması"]
    K --> L["21 · Onaylanmış olay sesi"]
    M["17 · Uzak oyuncu durum örnekleri"] --> N["Görsel ara değerleme"]
    N --> F
```

Aynı karakter, bir fizik adımında bir kontrol kaynağı alır. Uzak oyuncunun örnekleri o oyuncunun görsel kopyasını besler. Yerel oyuncunun hareketini yeniden sürmez. Kamera girdisi bir sonraki isteğe yön verir. Görsel kamera sarsıntısı hedef seçimini ve fizik kökünü değiştirmez.

| Veri | Kim üretir? | İçerik ve sınır |
|---|---|---|
| Input Intent (girdi isteği) | Oyuncu ya da gözlem zekâsı | Fizik sıra numarası, hareket yönü ve büyüklüğü, bakış, koşma, tek seferlik eylem kimliği. Aynı tuşun basılı tutulması birden çok teslim üretmez. |
| Motion State (hareket durumu) | Karakter denetleyicisi | Gerçek kök dönüşümü, gerçekleşen yatay hız, ivme, açısal hız, destek kimliği, normal ve desteğin hızı. Konum yazımı tek yerde. |
| Contextual Interaction (bağlama bağlı etkileşim) | Erişim ve hedef sorgusu | Hedef kimliği, yüzeyde nokta, normal, engel, erişim, izinli eylem. Kamera ile imleç bu sonucu paylaşır. |
| Animation State (animasyon durumu) | Görsel katman | Klip, evre, destek ayağı, kalça ofseti, kilit ve çözme zamanları. Çarpışma gövdesini veya envanteri değiştirmez. |
| Action Result (eylem sonucu) | Tek oyuncuda oyun kuralı, ağda sunucu | Kimlik, ret veya onay, yeni durum sürümü, kaynak farkı. Tek onay tek kalıcı etki üretir. |

### Örnek · Durup 180° dönmek

1. Gövde hızı sıfıra yaklaşır. Dönüş ihtiyacı bakış ile gövde yönü arasındaki açıdan hesaplanır.
2. Desteğin üzerinde kalan ayak seçilir. Ayak konumu destek nesnesine göre saklanır. Ağırlık o kalçaya aktarılır. Sabit zemin ve güverte aynı kuralı kullanabilir.
3. Diğer ayak kalkar ve yeni yönüne basar. Kalça ve diz erişimi dolmadan destek değişir. Ayağın çevresinde dönmeye izin verilen bölüm ile tabanın sabit kalacağı bölüm farklı etiketlenir.
4. IK (ters kinematik) son küçük zemin farklarını düzeltir. Yük omuzları, gövde eğimini ve adım süresini etkiler. Baş ve kamera tek bir çarpışma sonucunu izler.
5. Yeni ölçümde ayakların doğal yuvarlanması, aynı anda iki ayağın kayması, kalçanın ani düşüşü ve kamera sıçraması ayrı incelenir. Sırf daha düşük kayma ölçmek için kilit evresini kısaltma. Aynı pencerenin ve dışarıda kalan örneklerin kaydını tut.

## Onay bekleyen ilk karar

| Seçenek | İlk değişiklik | Beklenen maliyet ve risk | Geri alma |
|---|---|---|---|
| **A · Önerim** | Önce yalnız dönüş için destek seçimi ve ağırlık aktarımı. Testte ayrı bir 04 modülü, mevcut çağrı noktasına küçük bağlantı. 02 ve 17 sınırları şimdilik belge. | Her fizik adımında iki ayak için sınırlı durum ve açı hesabı. Ek ışın ya da efekt planlanmıyor. Kilit fazla sürerse diz gerilebilir. Süre farkı henüz ölçülmedi. | Deneme bağlantısını kapat ve eski `pose` yolunu kullan. Modülü ayrı değişiklikte geri al. |
| **B** | Önce girdi, hareket sonucu ve görsel pozu 02 altında ayrı modüllere taşı. Aynı dönüşü bundan sonra dene. | Daha fazla dosya ve sahne bağlantısı etkilenir. Geçici uyarlayıcı maliyeti ve aynı hareketi iki kez uygulama riski var. Uzun vadede farklı oyuncu kaynaklarını karşılaştırmak kolaylaşır. | Eski giriş noktalarını koru. Her taşıma için tek değişiklik ve önceki test kaydıyla geri dön. |

Her iki yolda sıralama aynı. Önce sol ve sağ destekle küçük dönüş deneyi, sonra Blender'da bekleme, kalkış, yürüme, duruş, dönüş ve taşıma örnekleri. Ön kol sürekliliği ile inşa erişimi ayrı inceleme. Örnekler birlikte değerlendirilmeden klip sayısı artırılmayacak. Ağ, kayıt biçimi, kalıcı fizik kuralları ve ağır efektler ayrıca onaya tabi.

**Değerlendirme.** Aynı 180° girişle düz yüzey ve adadaki topuk, ön taban ve kemik kontrolü birlikte düşmeli. İzlenen basış sayısını ve süresini koru. Diz yönü, gövde, sağ ve sol el ile göz kamerasını yavaş çekimde incele. 30/60/120 zamanlamalarında konum, son duruş ve işlem sayısı tutarlı kalmalı. Yeni kare maliyetini aynı ayarlarda ve gerçek cihazda ölç. Sayısal kabul eşikleri ilk örnek görüldüğünde birlikte belirlenecek.
