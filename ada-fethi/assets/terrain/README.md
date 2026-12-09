# Arazi dokuları

Dört adet 512 × 512, dikişsiz RGB renk dokusu. Kum, toprak, çimenli zemin ve kaya için birer Godot StandardMaterial3D hazır. Her materyal tek bir renk dokusu okur ve sabit pürüzlülük kullanır. Yüzeyler için normal, yükseklik ve metalik dokusu gerekmez.

Materyaller UV koordinatı kullanır. Uygulama aşaması için başlangıç ölçeği bir tekrar başına 4 metredir. Arazi bölgelerine uygun materyal seçilebilir. Şu anda materyaller bağımsız kaynak olarak durur.

[Dokuları karşılaştır](../../docs/previews/arazi-dokulari.jpg)

Set kuru kıyı kumu, köklü toprak, sararmış ot tutamları ve kırıklı kireçtaşı için hazırlandı. Kaynak görselleri yeniden boyutlandırıp tekrar kenarlarını eşlemek için `bash tools/prepare_terrain_albedo.sh <kaynak-klasörü>` kullanılabilir. Kaynak klasöründe dört PNG aynı dosya adlarıyla yer almalıdır.
