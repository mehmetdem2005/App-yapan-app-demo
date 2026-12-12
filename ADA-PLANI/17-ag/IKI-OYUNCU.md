# İki oyuncu aynı kaynağa yönelirse

[Hareket veri akışı](../02-mimari/VERI-AKISI.md) · [Proje listesi](../README.md)

12.12.2026 · Tasarım örneği. Gerçek bağlantı deneyi henüz yapılmadı. Otonom sahne yerel çalışıyor. Ayrı maç kodundaki `game.gd` hareket ve eylemi alıp `match.gd` kurallarına aktarıyor. Aşağıdaki sürümleme ve tekrar mantığı bir öneri.

Server Authority (sunucunun ortak duruma karar vermesi) ile Idempotency (aynı isteğin tekrarında ikinci işlem oluşmaması) ayrı sorumluluklardır. İstemci yürüyüşü ve yaklaşma pozunu hemen gösterebilir. Malzeme ve arazi sonucu yetkili durumdan gelir.

### Kıyı örneği

A ve B aynı dünyadaki K4 parçasını sürüm 12'de görüyor. Hücrede taşınabilir bir birim toprak kaldı. İki oyuncunun yükü sıfır.

| Sıra | Gelen olay | Yetkili sonuç | K4 sürümü | A / B yükü |
|---|---|---|---:|---:|
| 1 | A, işlem 41, beklenen sürüm 12 | Sunucu sahiplik, erişim ve kapasiteyi doğrular. Toprağı hücreden A'ya bir kez aktarır. | 13 | 1 / 0 |
| 2 | B, işlem 41, beklenen sürüm 12 | Farklı oyuncunun isteği. Sürüm eski. Yeniden eşitleme ve ret. | 13 | 1 / 0 |
| 3 | A, işlem 41'i yeniden yollar | Kimlikten ilk onay bulunur. Önceki cevap döner. | 13 | 1 / 0 |
| 4 | B, yeni işlem 42, beklenen sürüm 13 | Hücre boş. Sunucu reddeder. | 13 | 1 / 0 |
| 5 | A, işlem 43 ile geçerli dolgu yapar | Birim yükten düşülür. Hedef de K4 içindeyse tek parça güncellenir. | 14 | 0 / 0 |
| 6 | B yeniden bağlanır | 12'den 14'e sıralı farklar veya güncel parça görüntüsü alınır. | 14 | 0 / 0 |

Örnek geliş sırası değişirse ilk geçerli işlem kazanır. Hücrede, taşınan yükte ve dolguda bulunan miktarın toplamı her adımda bir olmalı. Harita kimliği ve sürümü, maç kimliği, sabit oyuncu kimliği ve işlem numarası birlikte yorumlanır. Sunucu oyuncuyu bağlantıdan tanır. Bir işlem tekrarında önce kayıtlı sonuç aranır. Aynı kimlikle farklı içerik reddedilir. Yeni işlemde doğrulama ile arazi, envanter, işlem cevabı ve sürüm güncellemesi bölünmez bir değişiklik olmalı. Saklama süresi ve kalıcı kayıt biçimi açık karar.

### Gözlem sahnesine uygulama

İki oyuncu aynı odun paketini almak istediğinde ilk geçerli istek nesnenin sahibini değiştirir. İkinci karakterin eğilme hareketi toparlanmaya geçer. Aynı teslim onayı tekrar geldiğinde barınak ikinci kez ilerlemez. Kamera açısı, kare hızı veya animasyonun tekrar oynatılması sahiplik vermez.

### Uygulamadan sonraki kabul deneyi

- [ ] Farklı sırada ulaşan iki istek, kaybolan onay, tekrar ve bağlantı kesilmesi. Aynı işlem ikinci kez uygulanmamalı.
- [ ] Geç katılım, parça sınırında iki parçalı dolgu ve gemiye yükleme. Eksik sürümde tam durumu yeniden al. Envanter, arazi ve taşıma toplamını karşılaştır.
- [ ] İki gerçek istemcide gönderilen bayt, gecikme, yerel düzeltme mesafesi ve kare süresini ölç. Ağ maliyetini yerel gözlem verisinden türetme.
