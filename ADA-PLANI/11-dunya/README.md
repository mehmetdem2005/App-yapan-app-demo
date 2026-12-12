# 11 · Yaşayan dünya

[Proje listesine dön](../README.md)

**Kavram** — Dynamic Environment (dinamik çevre) ve Secondary Motion (ikincil hareket)

## Manuel 08 · 12.12.2026

- [x] [Doğrudan hareket](../../ada-fethi/moduller/04-hareket/dogrudan.gd) oyuncunun konumunu girdiyle değiştirir. Kapsül, yerçekimi ve çarpışma kuvveti kaldırıldı. Arazi yüksekliği ve eğimi hareket sırasında bir kez okunur. Ağaç diplerinde yatay mesafe sınırı var. Yere düşmüş kütüğün uzun kısmından geçilebilir. Tek düzlem sırt ve çukurda iki tabanı ayrı ayrı takip edemez.
- [x] Kırılmış Burun güneş gölgeleri kapalı. 1280×720 bulut görüntülerinde iki manuel kamerada da −89° ve +89° ölçüldü. İlk sürümdeki yaka içi ve alttan bakışta bacak engeli kamera konumuyla azaltıldı. Düz bakarken eller kadraj dışında kalabilir.
- [x] 10 saniye hareketsiz beklemede yatay kayma sıfır. Kamera, çubuk, koşma, durma ve kontrol değişimi geçti. Kesim deneyi 75 sağlık, 49 takip karesi. Otonom rota dört teslimatı tamamladı. Fiziksel cihazda 60 kare/sn ölçümü açık.

### Blender yüzey önerisi

| Yüzey | Yerleşim kuralı |
|---|---|
| Kıyı kumu | Denize bağlı alçak ve yatık sahil şeridi |
| Toprak | Çam altları, bitkisiz patikalar ve aşınmış geçişler |
| Çayır | Kıyının üstündeki açık, az eğimli ve bitki örtülü alanlar |
| Kireçtaşı | Sarp yamaçlar ve haritada işaretlenen kaya çıkıntıları |

Sarp kayalık kıyıda kaya öncelikli. Orman tabanı sınırını gövde yerleşimi belirler. Yüzey geçişlerini alan sınırlarında dar tut. Kullanıcı seçimi sonrası taş ve ot ayrıntılarını mobil için dokulara aktar. Blender örneğindeki geometri önizleme içindir.

## Sırayla yapılacaklar

- [ ] Rüzgâr alanını çim ve yapraklarda paylaş. Yakında ot eğilmesi, ayak izi ve su halkasını sınırlı havuzla dene.
- [ ] Dal esnemesi, kıyafet ve saç gecikmesi, ıslaklık, çamur ve kıyı tepkisi için mesafeye göre ayrıntı seç. Yüzdürmeyi gemi modülünden al.

## Kabul deneyi

- [ ] Kamera dışında güncelleme maliyetini ve kalabalık kıyıda bellek artışını ölç. Görsel efekt kapalıyken oyun kuralları aynı olmalı.

Sonucu, sürümü ve ölçümü ana listeye bağla. İlgili kararlar için [mühendislik kaydını](../MUHENDISLIK.md) oku.
