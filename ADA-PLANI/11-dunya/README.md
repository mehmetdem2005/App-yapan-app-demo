# 11 · Yaşayan dünya

[Proje listesine dön](../README.md)

**Kavram** — Dynamic Environment (dinamik çevre) ve Secondary Motion (ikincil hareket)

## Kuzgun · 11 Fotoğraf atlası ve meyve sapı

- [x] Üç kademeli taçta 4 dik, 7–9 yatay ve 4–5 sarkık yaprak kullanılır.
- [x] [BerlinRussel, Coconut leaf](https://commons.wikimedia.org/wiki/File:Coconut_leaf.jpg) silueti ve [Srichakra Pranav, Coconut Leaves at Madhurawada](https://commons.wikimedia.org/wiki/File:Coconut_Leaves_at_Madhurawada.JPG) renkleri perspektif düzeltmesiyle birleştirildi. Fotoğraflar ve türetilmiş kanat.png [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) kapsamındadır. Blender Cycles ortam kararması iki kıvrımlı yüzeyde hesaplandı. Son görselde saydamlık fotoğraftan eklendi.
- [x] Kıyı eğimi ince kökleri yönlendirir. Ceviz sapının uç merkezi meyve merkezinden 7,6 cm uzakta. Meyve sayısı bağımsız tohum akışına geçti. Godot ilk yüklemede 18 ağaç ve 32 meyve kontrol edildi.
- [ ] Mobilde saydam yaprakların çizim maliyetini ölç.

## Kuzgun · 10 Palmiye dokuları
- [x] Kök uçları arazi yüksekliğine oturtuldu. Gövde 16 kenarlı, tepede üst üste yaprak tabanları ve hacimli meyve sapları var. Yaprakçıklar orta damar boyunca birleşiyor. Beş açıdan kontrol edildi.

- [x] Taçta 16–21 yaprak, farklı yaşlara göre eğim, bağlı meyve sapı ve kabuk halkaları. Kıyı ve taç görüntüleri Godot 4.7.2 üzerinde denetlendi.
- [x] Gövde için Dimitrios Savva ve Rico Cilliers [Palm Tree Bark](https://polyhaven.com/a/palm_tree_bark), CC0, 512 × 1024.
- [x] Yaprak atlası [Adityamadhav83](https://commons.wikimedia.org/wiki/File:A_coconut_palm_leaf_at_Madhurawada.JPG) fotoğrafından dört şerit halinde perspektif düzeltmesiyle üretildi. Meyve atlası [HRajib, Coconut 4](https://commons.wikimedia.org/wiki/File:Coconut_4.jpg) fotoğrafından kırpılmış üç bölgeden oluşuyor. İki atlas ve kaynak fotoğrafları [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) lisanslıdır.
- [ ] Mobil kare süresi ve yakın plan görsel kabul.

## Kuzgun · 09 Kıyı palmiyesi

- [x] *Cocos nucifera* (Hindistan cevizi palmiyesi) kıyıdan 3,7–9,2 m uzaklıkta, su üstünde ve hafif eğimde yerleşir. Dünya tohumu yer, gövde eğimi, boy, yaprak yönü ve sayısını belirler.
- [x] Palmiye başına 0–3 ceviz ve en çok görünen meyve sayısı kadar düşüş. Tohum 38–154 saniye taban gecikmesi üretir. Ek meyvelerin gecikmesi artar. Çarpışma gövdesi yalnız kopunca yaratılır.
- [x] Hafif rüzgâr ve yakın oyuncunun çim tepkisi GPU üzerinde hesaplanır. Kaya tekrarı ve çayırın kuruluk tonu ayarlandı.
- [ ] Telefonda hareket ve doğrudan zemin çarpışması gözlemi.
## Kuzgun · 08 Sürgünler, ölçek ve tohum

- [x] Sahne kökünde `nature_seed` doğal öğelerin görünümünü belirler. Varsayılan 18271. Santimetreye yuvarlanmış konum ve katman ayrı akışlar üretir. Çalı başına beş formdan biri, yön ve eksen ölçekleri seçilir. Taşların şekli, tonu, oranları ve çimenlerin rengi ile yönü değişir. Zemine önceden oturtulmuş noktalar ve çamların konumu korunur.
- [x] Dal boğum aralıkları, uç yaprak büyüklüğü, sürgün yönü ve bükülme Blender üretiminde değişir. Her iki çalıda aynı kök boğazının içinden çıkan sürgünler ve alt dallar var. Bileşik yaprak ile tek yaprak ayrı ölçeklerde. Meyve çapı modelde yaklaşık 2 cm. [Kabuk ve yaprak kaynakları](../../ada-fethi/maps/kuzgun_limani/doga/KAYNAKLAR.md).
- [x] Model üretmek için doga dizininde KUZGUN_VARIANT değerini 0 ile 4 arasında seç. KUZGUN_OUTPUT dizininde `blender -b -P model.py` çıktısını al. Beş GLB dosyasını yeniden içe aktar. Testler `test_seed.gd` ve `test.gd`. Aynı tohumla 88 seçim ve dönüşüm aynı çıktı. 96131 ile 68 form değişti.
- [ ] Redmi Note 8 Pro üzerinde bellek ve kare süresini ölç.

## Kuzgun · 07 Bitki çeşitliliği ve toplama

- [x] 124 çam, 44 Rubus, 44 Ageratina, 2.190 taş ve 6.079 çim kümesi. [Fotoğraf kaynakları ve lisanslar](../../ada-fethi/maps/kuzgun_limani/doga/KAYNAKLAR.md). Sarı ve yeşil iki PNG üç kesişen düzlemde gösterilir. Gölge ve fizik eklenmedi.
- [x] Blender 4.3.2, dört taş formu, yaprak kartları ve köşe renklerine işlenen ortam kararması. Model üreticisi doga/model.py. Önce toprak, sonra otlar ve doga klasörlerindeki bake.gd dosyalarını Godot ile çevrimdışı çalıştır.
- [x] 2,65 m yakınlıkta TOPLA veya E. Her çalıda beş grup. Her 60 oyun saniyesinde bir grup geri döner. Sayaç oturumluk. Godot testi için `godot --headless --script res://maps/kuzgun_limani/doga/test.gd`.
- [ ] Redmi Note 8 Pro ile 720p ölçümü. Yoğun sahnede yaprakların üst üste çizim maliyetini kontrol et.

## Kuzgun · 06 Orman ve kıyı

- [x] Kuzgun sahnesinde 54 batı, 21 orta ve 21 doğu çamı. Başlangıçta 6,5 m açıklık. Diğer sahnelerde varsayılan 34. [Rob Tuytel, Forrest Ground 03](https://polyhaven.com/a/forrest_ground_03), CC0. Çam iğneleri gövdeye doğru artar. Dış sahillerde kum genişliği eğimle azalır.
- [x] 896 × 384 örtü haritasının dört kenarı boş. Çayır 6.390 küme ve 86 hücre. Ağaç yerleşimi değişirse önce toprak sonra otlar üreticisini çalıştır. On dört açı kaydedildi.
- [ ] Redmi Note 8 Pro üzerinde orman içi ve açık kıyıda kare sürelerini karşılaştır.

## Kuzgun · 05 Çayır otları

- [x] 6.205 sabit küme, 91 adet 12 m hücre. MultiMesh (toplu çizim) kullanılır. Küme başına 18 sap ve 54 üçgen. Gölge, fizik, rüzgâr ve kare başına betik güncellemesi yok. 12–23 m arasında küçülür, hücreler 33 m sonrasında çizimden çıkar.
- [x] Arazi veya ağaç değişirse önce örtüyü güncelle. Oyun dizininde `godot --headless --script res://maps/kuzgun_limani/otlar/bake.gd` çalıştır. Yerleşim dosyasını kaydet. Kıyı ve kaya sınırları zemin malzemesine göre denetlenmeli.
- [ ] Redmi Note 8 Pro üzerinde kare süresi ve mesafe geçişi. Ardından küçük taşlar ve çalılar.

## Kuzgun · 04 Kaya ve açık toprak

- [x] [Rock Face 03](https://polyhaven.com/a/rock_face_03), Dario Barresi ve Rico Cilliers, CC0. Kaynak taş türünü belirtmiyor. Kireçtaşı hedefi için görsel deneme. 1024 piksel, 2,7 m ayrıntı ve 11,7 m geniş desen. Uzaktan ayrıntı azaltılır.
- [x] Üç sırtın merkezi terrain.json ile eşleşir. Yerleşim değişirse kiyi.gdshader içindeki merkezleri güncelle. Açık kıyı ve eğim kaya ağırlığını artırır. Boş renk yerine Forest Ground 05 kullanılır.
- [x] Godot 4.7.2 ile 11 açıdan karşılaştırma alındı.
- [ ] Redmi Note 8 Pro üzerinde kaya örnekleme maliyetini ve kare süresini ölç.

## Kuzgun · 03 Açık çayır

- [x] Charlotte Baglioni, [Grass Ground](https://polyhaven.com/a/grass_ground), CC0. 1024 × 1024 renk taraması 2,51 m ve 18 m ölçekte kullanıldı. İlk denemenin elips sınırı ve üst yükseklik sınırı kaldırıldı. Kıyı uzaklığı, eğim ve taramanın kuru bölgeleri geçişi belirler. 0,35 m ve altında çayır yok. Kum ve çam altı toprağı öncelikli.
- [x] Godot 4.7.2 ile yedi açıdan önce ve sonra görüntüleri alındı.
- [ ] Görsel kabul ve Redmi Note 8 Pro ölçümü bekleniyor. Kaya ve üç boyutlu ot eklenmedi.

## Kuzgun · 02 Çam altı toprağı

- [x] Charlotte Baglioni, [Forest Ground 05](https://polyhaven.com/a/forest_ground_05), CC0. 1024 × 1024 renk dokusu iki metrede tekrar eder. 34 çamın yerleşimine göre 400 × 288 piksellik örtü haritası hazırlandı. Ağaç yerleşimi değişirse oyun dizininde `godot --headless --script res://maps/kuzgun_limani/toprak/bake.gd` çalıştırıp içe aktar.
- [x] Godot 4.7.2 ile karşılaştırılan koy karesi aynı kaldı.
- [ ] Görsel onay ve telefon ölçümü bekliyor.

## Kuzgun 10 · 01 Kıyı ve kum

- [x] Kullanıcı karışımın sırıttığını ve kum türlerinin uyuşmadığını bildirdi. İlk Sand 01 kum ve kil karışımı kaldırıldı. Tek kaynak Dimitrios Savva’nın [Damp Beach Sand](https://polyhaven.com/a/damp_beach_sand) plaj taraması. [Poly Haven CC0](https://polyhaven.com/license). Renk haritası 1024 × 1024, temel tekrar 2 m. Kuru görünüm aynı malzemenin açılmış tonudur.
- [x] [Üretici](../../ada-fethi/tools/build_kuzgun.py) sadeleştirilmiş üçgenlerin su düzlemiyle kesişiminden yarım metre aralıklı mesafe haritası üretir. Değerler 16 metreye kadar saklanır. [Kıyı malzemesi](../../ada-fethi/maps/kuzgun_limani/kiyi/kiyi.gdshader) iç koyu, eğimi, yüksekliği ve uzaklığı kullanır. Aynı kumun iki ölçekte örneklenmesi tekrarı yumuşatır. Gölge veya yansıma eklenmedi.
- [x] Koyda X = −32 m doğrultusunda Z = 17, 16, 15 m örnekleri kıyıdan sırasıyla 0, 1, 2 m çıktı. Terasta 2.405 zemin örneğinde en düşük yükseklik 1,45 m. Doku etkisi en geç 1,445 m'de biter.
- [ ] Görsel kabul ve Redmi Note 8 Pro ölçümü bekliyor. İç kesimlerde modelin düz malzemesi var. Ana toprak, çayır ve kaya kararları daha sonra tek tek alınacak.

## Kuzgun Limanı 09 · Arazi biçimi

- [x] [Blender üreticisi](../../ada-fethi/tools/build_kuzgun.py) mevcut ada koleksiyonunun kıyı, arazi, sadeleştirme ve 16 bit yükseklik kodunu kullanır. [Harita](../../ada-fethi/maps/kuzgun_limani/) ayrı kaynaktır. Yenilemek için ada-fethi içinde `blender -b --python-exit-code 1 -P tools/build_kuzgun.py` çalıştır.
- [x] Kullanıcı geri bildiriminden sonra ilk taslağın yüksekliği 36,32 m'den 15,85 m'ye indi. Kıyı açıldı. Kara 252 × 132 m. 5.800 üçgen. Merkezi deniz seviyesinin üstünde kalan arazi üçgenlerinde en büyük eğim 22,03°. Teras merkezinin çevresindeki 32 × 18 m alanda üçgen eğiminin ortancası 2,44°, en yükseği 6,45°. Teras bir yerleşim adayıdır.
- [x] Zemin sorgusu ve 34 çamla başlangıç çalıştı. Oyuncunun hareket işlevi kıyıdan 9,26 m kotuna beş bölümü 3,2 m/sn hızla, her hedefe 18 cm'den yakın geçerek tamamladı. Eğim ölçümleri görsel ağ üzerinden yapıldı. Gerçek cihaz performansı açık.
- [x] İlk kıyı seçenekleri 09 üzerinde karşılaştırıldı. Aynı noktada Poly Haven [Sand 01](https://polyhaven.com/a/sand_01), [Damp Beach Sand](https://polyhaven.com/a/damp_beach_sand), [Coast Sand 03](https://polyhaven.com/a/coast_sand_03) renk haritaları sırasıyla 1,5 / 2 / 3 m tekrar boyunda karşılaştırıldı. [CC0 lisansı](https://polyhaven.com/license). Önizlemeler geçici. Önceki Blender yüzey önerisi reddedildi.
- [ ] Sonraki kararları tek tek toprak, bitki örtüsü ve kaya olarak al. Kıyı dışındaki alanlar bekliyor.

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
