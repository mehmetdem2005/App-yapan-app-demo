# Arazi dokuları

Dört adet 512 × 512, dikişsiz RGB renk dokusu. Adaların önizleme sahneleri tek ortak arazi shader’ı kullanır. Dört renk dokusunu adanın boya haritasına göre karıştırır. Pürüzlülük sabit yüzey değerlerinden gelir. Kaya için yakın mesafede devreye giren tek bir normal dokusu bulunur.

Boyama yerel XZ koordinatlarıyla hizalanır. Renk dokuları yüzeye göre 3,8–5,3 metre aralığında tekrar eder. Her adanın paint.png dosyası kum, toprak ve çimen ağırlıklarını saklar. Geri kalan ağırlık kayaya aittir. Boya haritalarını yeniden üretmek için proje klasöründe python3 tools/paint_islands.py çalıştırılır.

[Dokuları karşılaştır](../../docs/previews/arazi-dokulari.jpg)

Set kuru kıyı kumu, köklü toprak, sararmış ot tutamları ve kırıklı kireçtaşı için hazırlandı. Kaynak görselleri yeniden boyutlandırıp tekrar kenarlarını eşlemek için `bash tools/prepare_terrain_albedo.sh <kaynak-klasörü>` kullanılabilir. Kaynak klasöründe dört PNG aynı dosya adlarıyla yer almalıdır.
