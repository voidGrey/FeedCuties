# Bölüm atölyesi

Godot 4.7'de `res://tools/map_generator/map_generator.tscn` sahnesini açıp **F6** ile çalıştır. F5 normal oyunu açar. Masaüstünde en az 1090×680 alan kullan. Godot oyunu dar bir alana gömüyorsa ayrı pencerede çalıştır.

1. **Görsel aç** ile PNG, WebP veya JPG seç ya da pencereye sürükle. **Arka planı otomatik ayır** opak resimlerde kenarlardaki baskın renge bağlı alanları temizler ve dış boşlukları kırpar. Gölge kalırsa renk toleransını yükselt, şekil kaybolursa azalt. Bu ayarlar özgün görselden yeniden mozaik üretir, elle yapılan değişiklikleri sıfırlar. Zaten saydam görsellerde işlem atlanır. Karmaşık fotoğraflarda önceden ayıklanmış bir görsel kullan.
2. **Uzun kenar** başlangıçta 40 hücre, renk sayısı 10. Kenar boşluğu bu ölçüye dahildir. Kısa kenar görselin oranına göre hesaplanır. Zorluk seçimi bunları değiştirmez. Ayar adının üzerine gelerek açıklamayı, ↺ düğmesinde varsayılanı gör. Mevcut kare kayıtlar açıldığında şekillerini korur. Bir FCMAP dosyasını dönüştürmek için uzun kenarı seçip **Görsel ayarlarını uygula** düğmesine bas. Bu işlem veya görsel ayarını değiştirip üretmek elle yapılan düzenlemeleri sıfırlar. Önce bir kopya kaydet. JSON açıldığında yalnızca kayıtlı mozaik vardır.
3. Renk kutusundan tonu seç veya altına altı haneli HEX kodu yaz. Numaradan fırçayı seç. Sol tuşla boya, sağ tuşla sil. Yarı saydam kenarlarda alfa eşiği %45. Palet numaraları oyun kimliğidir. Aynı tona ayarlanan iki numara farklı kaynak kalır.
4. **Kutuları üret ve doğrula** her renkteki asker sayısını kaynak sayısıyla eşitler. Kutu miktarı kapasitenin yarısı ile tamamı arasında rastgele seçilir. Erişilebilir kaynak sayısı daha azsa kutu küçülür. Yığma yüzdesi önceki sütunu yeniden seçme olasılığıdır. Hazır ayarlar başlangıç değerleridir, zorluk ölçümü değildir.
5. Kutu alanında her satır bir sütun, soldaki ilk kutu öndedir. `2x7 1x3` önce 2. renkten 7, sonra 1. renkten 3 asker demektir. Boş satır boş sütundur. Elle değiştirdikten sonra **Elle düzenlenen sırayı doğrula** seç.
6. **Oyna** bölümü gerçek sahnede açar. **Çözümü izle** seçili sırayı doğrulamadaki gibi tek tek uygular. **Paralel deneme** açıkken boş slotları hemen doldurur. Bu seçenek normal oyunu etkilemez. Her kutunun ayrı çıkış kapasitesi vardır. Dönüşteki askerler ve kaldırılmış kutular bu kapasiteyi tüketmez. Erişilebilir hedefi olmayan kutu bekler. Çözüm araması sırayla seçimleri kontrol eder. Paralel oynatmada hedeflerin alınma sırası değişebileceği için sonuç farklı olabilir. Deneme sınırında sonuç çıkmaması çözümsüzlük kanıtı değildir.
7. **Kaydet** ile kutuları üretmeden bile çalışmayı `.fcmap` olarak sakla. **Farklı kaydet** yeni kopyaya geçer. **Dosya aç** ile geri yüklenen çalışma kaynak görseli, ayarları, elle boyanan hücreleri, renk kilitlerini ve kutu metnini içerir. Otomatik tarama başlamaz.
8. Oynanabilir bölüm için kutuları üret veya **Sırayı doğrula** seç. **JSON aktar** ile `res://levels/` altında oyun verisini kaydet. JSON kaynak görseli içermez.

**Çıkış aralığı (ms)** kutu başına iki asker arasındaki en kısa süredir. Varsayılan 180 ms. Eşzamanlı asker sayısı yalnızca yoldaki askerlerin üst sınırıdır.

### Üretim ipuçları

- Aynı görseli farklı ızgaralarda denerken kenar boşluğunu hücre sayısıyla ayarla. Zemin toleransı ve kenar benzerliği arka planı, opaklık eşiği yarı saydam kısımları, ton birleştirme ise palet çeşitliliğini etkiler.
- Pozitif üretim tohumu aynı ayarlarda kutu dağılımını tekrarlamayı sağlar. 0 rastgele seçimdir.
- Büyük ızgaralarda bellek ve çözüm süresi hızla artar. Çok sayıda sütun küçük ekranlarda dokunmayı zorlaştırabilir.

### Örnekleme ve renk önerisi

**Otomatik öner** kaynağın görünür piksellerinden örnek alır. Doygunluğa ve açık-koyu aralığına göre bir başlangıç ayarı seçer. Öneri tek başına tuvali değiştirmez. Sonucu görmek için **Görsel ayarlarını uygula** düğmesine bas. Ayarları elle de değiştirebilirsin.

| Ön ayar | Örnekleme | Doygunluk | Kontrast |
|---|---|---:|---:|
| Canlı çizim | Baskın renk | %105 | %105 |
| Pastel | Lanczos | %125 | %110 |
| Nötr | Lanczos | %100 | %100 |
| Belirgin kontur | Kontur | %100 | %108 |
| Yumuşak boya | Kutu ortalaması | %118 | %100 |
| Piksel çizim | Point | %112 | %110 |
| Sıcak ışık | Baskın renk | %100 | %100 |
| Buz mavisi | Kontur | %100 | %100 |
| Mat baskı | Trilinear | %90 | %115 |

**Ön ayarlar** örneklemeyi ve altı renk ayarını birlikte değiştirir. **Otomatik öner** ilk üç seçenek arasından seçim yapar. Diğer altı seçeneği elle deneyebilirsin. Parlaklık, sıcaklık, gölgeler ve açık tonlar −100 ile +100 arasında değişir. Sıfır nötrdür. Sıcaklık kırmızı ve maviyi zıt yönlerde değiştirir. Gölgeler ve açık tonlar koyu ve açık bölgeleri ayrı ayrı etkiler.

Kutu ortalaması hücreye düşen pikselleri saydamlıklarına göre ortalar. Trilinear farklı çözünürlüklerden örnekler alır. Kontur, baskın renk hesabında alanın en az beşte birini dolduran koyu tonların ağırlığını artırır. Küçük göz ve çizgileri korurken bazı bölgelerde çizgiyi kalınlaştırabilir.

Lanczos ince çizgileri yumuşatır. Point her hücre için tek piksel seçer. Baskın renk yakın tonların kapladığı alanı karşılaştırır. İnce çizgiler kopuyorsa Lanczos seç veya uzun kenarı artır. Doygunluk ve kontrast %0–200 arasında ayarlanır. Renkler palet oluşturulmadan önce değişir. FCMAP dosyası kullandığın sayısal değerleri ve yöntemi saklar.

## Oyun bağlantısı

`main.tscn` kökünde Inspector'daki **Level File** alanına JSON seç. Boşsa Renkli kavşak açılır. Örnek dosya `res://levels/filiz.json`. JSON sürüm 1 dizinleri sıfırdan başlar. Hücrelerde -1 boştur. Yükleme sırasında resmin altına boş bir geçiş satırı eklenir. Giriş ile çukur bu satırın ortasındadır.

Android profili oyun kaynaklarını ve `levels/*.json` dosyalarını paketler. Yeni bağımsız oyun kaynakları eklendiğinde profilin kaynak seçimini kontrol et. Test bölümlerini dağıtmamak için proje dışında sakla.

### Palet ve çalışma alanı

Panel ayırıcılarını yatay veya dikey sürükleyerek mozaik, palet, ayarlar, kutular ve çözümler için ayrılan alanı değiştir.

- × ile tek bir rengi kaldır. Birkaç tonu tutmak için kilit simgelerini etkinleştirip **Yalnız kilitli renkler** düğmesine bas. Diğer renkler CIELAB uzayında en yakın tona taşınır. Boş hücreler değişmez. **Geri al** son palet birleştirmesini geri getirir.
- Mevcut kutuların renk numaraları güncellenir. Kaydetmeden önce sıralamayı tekrar doğrula.
- Renk ayıklama seçenekleri Dengeli, Az renk, İnce tonlar ve Panda. Panda pembe bölgeleri ayırır ve kalan tonları siyah, koyu gri ve beyaza indirger.
- Arka plan için Düz zemin, Hafif gölge, Hassas kenar veya Orijinal kadraj seç. **Görsel ayarlarını uygula** başlangıçtaki görseli yeniden işler. Kapalı kilit simgesi, aynı görsel yeniden işlenirken rengin ve o renkteki hücrelerin korunacağını gösterir. Izgara değişirse hücreler orantılı taşınır. Kilitler renk sınırına göre önceliklidir. Yeni görselde sıfırlanır, JSON ile kaydedilir.

### Mozaik araçları

Ayar başlıkları tıklanınca açılır ve kapanır. Ctrl + tekerlek imlecin çevresine yakınlaştırır. Orta tuşu basılı tutup sürükle. **Sığdır** görünümü ortalar ve %100'e döner.

- Palet numarası fırçayı seçer. Sol tuşla sürükleyerek boya. Sağ tuş her araçta siler.
- **Doldur** dört yönde bitişik aynı renkleri, **Değiştir** aynı renkteki bütün hücreleri boyar. Boş hücrelere de uygulanabilir.
- **Damlalık** hücre rengini alıp fırçaya döner. Ctrl+Z veya araç çubuğundaki **Geri al** son 20 boyama işlemini geri alabilir. Mozaik yeniden kurulduğunda geçmiş temizlenir.
- Görsel işleme ve bölüm üretimi sırasında ilerleme çubuğu geçerli aşamayı gösterir. Günlükte geçen süreyi ve denemeleri izle. **İptal et** devam eden işi bir sonraki kontrol noktasında sonlandırır.

### Renk sırası

**Öncelikli renk no.** varsayılan olarak 0'dır ve otomatik seçim yapar. Paletten bir numara girersen uygun adaylar arasında bu renk önce değerlendirilir. Aday yoksa otomatik seçim devreye girer. Renk silinirse veya yeni görsel açılırsa seçim sıfırlanır.

**Kutuları üret ve doğrula** sırasında en az iki aktif slot varsa ilerideki kutular kendi sütunlarında öne taşınabilir. Böylece henüz erişilemeyen bir renk slotta beklerken diğer kutular yolu açabilir.

- **Renk karıştırma %** uygun bir hamlede öne alma denemesi olasılığıdır. 0 kapatır. Taşınacak kutu sayısını garanti etmez.
- **Öne alma (hamle)** çözüm sırasında kaç seçim ileri bakılacağını belirler. Aynı kutu grubunda ikinci bir taşıma yapılmaz.
- **Bekleyen kutu tercihi %** erişilebilir kaynak sayısına göre seçim yapma olasılığıdır. Önce hiç hedefi olmayan, ardından kısmen çalışabilen kutular tercih edilir. 0 tüm uygun renkler arasından rastgele seçer. Görsel veya palet değişince bu hesap yeniden yapılır.
- Easy, Normal, Hard ve Extreme sırasıyla %0, %20, %45 ve %75 ile başlar. Eski çalışmalarda karıştırma kapalı açılır. Karışık sıra doğrulanamazsa üretici ilk geçerli sırayı kullanır. Elle düzenlenmiş kutuları doğrulamak sıralamayı değiştirmez.

### Oynatma hızı

**Oyna** ve **Çözümü izle** pencerelerinde sağ üst düğme etkin hızı gösterir. Her tıklamada 1× → 2× → 3× → 5× → 8× → 10× → 1× sırasıyla ilerler. Hız yalnızca açık oyun sahnesine uygulanır.
