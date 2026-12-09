# Ada Fethi — Harita ve Arazi Mimarisi

**Durum:** İlk mimari kararı. Prototipteki rastgele ada üretimi geçici kabul edilir. Bu belge sonraki uygulama çalışmalarının karar kaydıdır.

## Oyun yönü

- Maçlar rastgele arazi üretmez. Oyuncular elle hazırlanmış, önceden paketlenmiş küçük haritalardan birini seçer.
- Her haritanın kıyı, tepe, sığ su, kaynak ve iskele yerleşimi tasarımda belirlenir. Harita seçimi ağ odasından eşleştirilir.
- Haritanın azami ada sayısı oda kuralıdır ve en çok 20 olabilir. Bir maçta daha az ada da seçilebilir.
- Görsel hedef stilize gerçekçi low-poly’dir. Yüzey ayrıntısı ortak ve küçük doku setleriyle verilir. Oyun mobilde Godot 4.8 Mobile Renderer için tasarlanır.
- Kazma, adanın her noktasında sınırsız yontma değildir. Oyuncu sığ kıyı toprağını kademeli olarak çıkarır, el arabasında veya çuvalda taşır ve istenen kıyı hücresine bırakarak araziyi genişletir.
- Odun, lif, uzun palmiye dalları, çalı ve benzeri toplanabilir kaynaklar arazi geometrisinden ayrı kaynak düğümleri veya instancelardır. Bir çalıyı toplamak mesh ya da terrain collider’ını yeniden kurmaz.

## Terrain temsili

Her adayı iki katmanla temsil et:

1. **Sabit zemin:** Blender’da tasarlanmış temel arazi mesh’i. Tepeler, kayalık sırtlar ve karakter veren büyük şekiller maç sırasında değişmez.
2. **Hareketli toprak katmanı:** Haritanın kıyı çevresindeki sınırlı bölgelerinde bulunan yükseklik örnekleri. Suya ayrılmış örnekler de önceden tanımlanır. Toprak dökülünce uygun kıyı veya sığ su örnekleri yükselir ve ada dışarı doğru genişler.

Hareketli katman tek mesh değildir. **16×16 yatay örnekli küçük yamalara** bölünür. Her örnek bir metre aralıklı ve yüksekliği sabit noktalı hassasiyetle saklanır. Bir kazma vuruşu merkez hücresini ve küçük çevre fırçasını yumuşak falloff ile az miktarda indirir. Fırça yarıçapı yaklaşık 1.5–2 metre, her vuruştaki düşüş ilk ayar olarak 0.08–0.12 metre olsun. Birkaç vuruş birikince sığ, kenarlara yayılan bir çukur görünür. Keskin dikey duvar oluşturulmaz.

Bir metrelik yatay çözünürlük, hareketli katman ve HeightMapShape3D çarpışmasını aynı veri tabanında tutar. Yükseklik artışı daha küçük hassasiyet adımlarıyla kaydedildiği için yüzey tek hamlede blok blok inmez. Görsel yama aynı örneklerden bir material ile üretilir. Kıyı birleşiminde sabit zeminle dikiş görünmemesi için sabit arazi mesh’i düzenlenebilir halkayla örtüşür ve kenar profili birlikte tasarlanır.

Kazma başına taşınabilir toprak, örneklerin indirdiği yaklaşık hacimden hesaplanır. Kesirli miktar sabit noktalı tutulur, çuvala veya arabaya yalnız belirlenen yük birimine ulaştığında eklenir. Toprağı dökmek aynı hacmi kaynak envanterinden çıkarıp hedef araziye ekler. Böylece tekrarlı kaldırma veya çoğaltma açığı engellenir.

Bir değişiklik yalnız etkilenen yamayı dirty yapar. Komşu yama kenarı değişirse o da dirty olur. Aynı fizik adımında gelen değişiklikler birleştirilir. Bu yamaların render verisi ve collider’ı, çizim/fizik güvenli güncelleme noktasında birlikte değiştirilir. Bütün adanın mesh’i ya da bütün collision sahnesi her kürek vuruşunda üretilmez.

**İlk sürümde mağara, tünel, overhang ve dikey toprak duvarı yoktur.** Heightmap bu biçimleri taşıyamaz. Gerekirse mağara daha sonra ayrı düşük poligonlu mesh ve kendi basit collider’ı olarak eklenir. Kazma çukurunu da HeightMapShape3D sınırında tutarız. HeightMapShape3D sabit ızgarada zemin çarpışmasına uygundur, ancak mağara ve overhang geometrisi değildir. (Godot belgeleri: https://docs.godotengine.org/en/stable/classes/class_heightmapshape3d.html)

## Kazınmış toprağı taşıma

- El arabası bir tam fizik simülasyonu değildir. Karaktere bağlı kinematik bir gameplay objesidir. İtme, dönüş ve eğim görsel animasyonla desteklenir.
- Arabanın taşıdığı miktar sunucunun oyuncu envanterindeki tek bir sayı olarak tutulur. Torbalar görsel olarak düşük poligonlu mesh veya MultiMesh olabilir.
- Gemide her torba ayrı fizik nesnesi olmaz. Gemi kargo hacmi aynı toprak miktarını taşır. Görsel torba yığınları miktardan türetilir.
- Taşıma sınırları el arabası, çuval ve gemi kargosunda ayrı tanımlanır. Bu, toprağı elden ele ya da kıyıdan gemiye aktarmaya izin verir.
- Tüm etkileşimlerde yük miktarı ve toprak değişimi aynı sunucu işlemi içinde doğrulanır.

## Çizim/GPU

- Sabit zemin statik bölge mesh’idir. Değişebilir kıyı yamaları ayrı küçük render mesh’leri olarak durur.
- Her materyal grubu mümkün oldukça atlas ve vertex color ile paylaşılır. Kazılabilir arazi mesh’i her işlemde ayrı materyal yaratmaz.
- Çim, küçük çalı, taş gibi tekrar eden dekorlar yakındaki bölgelere bölünmüş MultiMesh kümeleriyle çizilir. Çok uzak bitkiler basitleştirilir veya çizilmez. MultiMesh tek başına örnek başına görünürlük elemesi yapmadığından bir adanın tüm bitkileri tek dev kümeye birleştirilmez. (Godot belgeleri: https://docs.godotengine.org/en/stable/tutorials/3d/using_multi_mesh_instance.html)
- Yalnız gerekli büyük nesneler ve yakın karakterler gölge üretir. Gölge mesafesi, su malzemesi, ekran çözünürlüğü ve efektler gerçek hedef telefonda ölçülerek ayarlanır.
- Uzak adalar basit sabit mesh ile gösterilir. Yakın oyuncu bölgesinde detaylı kıyı ve collider tutulur.

## CPU ve fizik

- Tek doğruluk kaynağı yükseklik örnekleridir. Görsel mesh ile fizik collider aynı örneklerden oluşturulur.
- Bir kazma vuruşu yalnız kendi ve sınırı etkilenen komşu yamaları günceller. Güncellemeler tek karede birleştirilir.
- Grass, palm frond ve küçük çakıl tek tek rigid body veya collider değildir. Etkileşime giren ağaç, kaynak düğümü, karakter, el arabası ve tekne için gereken sade collider’lar kullanılır.
- Ağ bağlantı kodu terrain mesh üretmez. Sunucu geçerli bir kazma/dökme eylemini doğrulayıp kompakt olay gönderir. İstemciler aynı harita sürümünde aynı yerel yamayı günceller.
- Tüm oynanış mantığını baştan C++/GDExtension’a taşımak ilk adım değildir. Önce veri modeli ve yamalı güncelleme doğru çalışır. Profil açık bir CPU darboğazı gösterirse yalnız sıcak döngü native koda taşınır.

## Haritayı bellekte tutma ve çevrimiçi oyun

Küçük, sabit haritalarda temel yükseklikler ve harita verisi oyun paketinden CPU RAM’ine yüklenebilir. Bu, her kare tüm arazinin GPU belleğine aktarılması demek değildir.

- Maç başında seçilen haritanın CPU tarafındaki sabit yükseklik/malzeme-kaynak verisi yüklenir.
- GPU’ya başlangıçta yalnız görünür ana mesh’ler ve aktif oyuncu çevresinin ayrıntıları gönderilir. Uzak adalar basit LOD ile gösterilir.
- Yalnız kazılabilir yama verisi değiştiğinde küçük yamanın vertex verisi güncellenir. Bütün heightmap her kare GPU’ya yüklenmez.
- Oda sahibi sunucu rolündeyse, seçilen map_id ve map_version bağlantı başında paylaşılır. Harita verisi her kare ağ üzerinden taşınmaz.
- Kazma, toprak dökme, bitki toplama, yük taşıma ve bayrak eylemleri sunucu otoritesinde doğrulanır. Ağ mesajı bir eylem ve koordinat/yük miktarı taşır, mesh verisi değil. Aynı harita paketi kullanan istemciler olayı yerel uygular.
- Geç katılan oyuncuya harita kimliği ve sınırlı güncel terrain fark kayıtları verilir. Fark kayıtları büyürse sunucu yamalı bir snapshot gönderir.
- Harita paketi sürümü eşleşmiyorsa maç başlatılmaz; yanlış geometrinin aynı odada doğmasının önüne geçilir. Uzak harita indirme ve cache sistemi ilk sürümde gerekmez.

## Uygulama sırası ve ölçüm

1. Bir sabit harita ve bir örnek ada tasarla. Blender’dan görsel mesh, kıyı sınırı, yükseklik verisi ve kaynak işaretlerini aktar.
2. Bir kıyı parçasında kademeli kazma, hacim hesabı ve göze doğal gelen çukur yap.
3. Aynı toprağı el arabasına yükle, yürüterek taşı ve başka kıyıya dök. Toplam toprak miktarının korunduğunu doğrula.
4. Sunucunun kazma/dökme olaylarını doğrulayarak iki istemciye eş zamanlı yolladığını dene.
5. Çalı ve palmiyeden malzeme toplamayı aynı kaynak/olay düzenine ekle.
6. Redmi Note 8 Pro’da Godot 4.8 Mobile Renderer ile ölç. Ortalama ve p95 kare süresi, en kötü kare, draw call, CPU/GPU süresi, bellek, collider güncelleme ve terrain güncelleme süresi kaydedilir.
7. Harita, bitki ve ışık yükü ölçümden sonra ayarlanır. 60 FPS hedeftir, cihaz ölçümü tamamlanmadan performans garantisi değildir.

Terrain3D, heightmap, LOD, foliage instancing, delik ve sculpting özellikleri olan bir karşılaştırma adayıdır. Bu karar setinde bağımlılık olarak seçilmemiştir. Özel kıyı yamalı prototiple aynı telefonda karşılaştırılıp daha iyi sonuç verirse yeniden değerlendirilir. (Proje: https://github.com/TokisanGames/Terrain3D)
