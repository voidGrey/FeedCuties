# Bölüm atölyesi

Doğrulanan bölümün JSON dosyasında `difficulty` seçilen hazır ayarın sıra numarasıdır. Easy, Normal, Hard ve Extreme sırasıyla 0–3 değerlerini alır. Eski dosyalarda alan yoksa oyun Easy ödülü verir.

Godot 4.7'de `res://tools/map_generator/map_generator.tscn` sahnesini açıp **F6** ile çalıştır. F5 normal oyunu açar. Masaüstünde en az 1120×680 alan kullan. Godot oyunu dar bir alana gömüyorsa ayrı pencerede çalıştır.

## Çalışma düzeni

Sekmeler bir bölümü hazırlama sırasını izler: **Mozaik**, **Üretim**, **Özel kutular**, **Harita nesneleri**. Alt çubuk son işlemin sonucunu bilgi, başarı, uyarı veya hata simgesiyle gösterir.

| Kısayol | İşlem |
|---|---|
| Ctrl+1 … Ctrl+4 | Sekmeler |
| 1 … 9 | Açık sekmenin araçları, soldan sağa |
| Ctrl+O · Ctrl+S · Ctrl+Shift+S | Aç · Kaydet · Farklı kaydet |
| Ctrl+Z · Ctrl+Y | Geri al · Yinele |
| Ctrl+Enter | İlk iki sekmede kutuları üretir, diğerlerinde görünen düzeni doğrular |
| F5 | Oyna |

**Kaydedilmemiş iş** üst çubukta ve pencere başlığında ● ile görünür. Atölye değişen çalışmayı en çok 15 saniyede bir `user://workshop-draft.fcmap` taslağına yazar, senin dosyana dokunmaz. Atölye beklenmedik biçimde kapanırsa sonraki açılışta taslağı geri yüklemeyi önerir. Kaydetmeden kapatırken veya başka bir bölüm açarken önce sorar.

## Bölümler penceresi

Üst çubuktaki **Bölümler** düğmesi Supabase kataloğunu küçük resimlerle listeler.

- **Sıralama:** Satırı sürükle ya da **Yukarı** ve **Aşağı** düğmelerini kullan. Değişen numaralar sarı görünür. **Sırayı kaydet** onaydan sonra hepsini tek işlemde yazar, **Eski sıraya dön** vazgeçer. Araya bölüm eklemek için önce sona yayınla, sonra yerine sürükle. Sıra kaydedilmeden diğer yayın işlemleri kapalıdır.
- **Oyuncuya etkisi:** İlerleme bölüm numarasına bağlıdır. Sıra değişince oyuncu aynı numaradan devam eder. Numarası değişen kayıtların sürümü artar, telefonlar bu bölümleri yeniden indirir.
- **Tümünü doğrula:** Buluttaki dosyaların kayıtlı çözümlerini oyun kurallarıyla oynatır. Kazandıran ilk sıra yeterlidir.
- **Boşluk uyarısı:** Arkasında yayında bölüm olan kaldırılmış veya eksik numarayı gösterir. Oyuncu orada durur.

İndirilen dosyalar `user://level-cache` içinde saklanır ve katalogdan çıkınca silinir.

### Yayınlama

**Yalnızca zorluğu değiştirmek** için yayındaki bölümü seç, **Zorluğu değiştir** düğmesine bas ve yeni değeri **Güncelle** ile onayla. Bu işlem buluttaki JSON’un yalnızca `difficulty` değerini değiştirir. Kutu sırası ve açık çalışma korunur. Aynı değeri onaylamak yeni sürüm oluşturmaz. Eski bölümlerde zorluk belirtilmemişse Easy görünür. Üretim sekmesindeki **Zorluk** seçimi ise yerel kutu üretim ayarlarını değiştirir.

**Buluttan düzenleme** için **Bölümler** penceresinde bölümü seçip **İndir ve düzenle** düğmesine bas. Onaydan sonra atölye JSON’u açar ve kutu sırasını yeniden doğrular. Kaynak görsel JSON’da bulunmaz. İndirme yerel dosyanın üzerine yazmaz. Değişiklikleri göndermek için paneli tekrar aç, aynı bölüm numarasını ve sürümü kontrol et, **Güncelle** seç. Yeni bölüm açarsan ayrı bir kayıt oluşturursun.

Kutu sırası boş bir FCMAP açtıysan önce **Kutuları üret ve doğrula** seç. Yeni yayın için önerilen ad en fazla 120 karakterdir. Uzun dosya adlarında bu öneriyi düzenleyebilirsin.

1. Üst çubuktan **Bölümler** penceresini aç. İlk kullanımda yetkili e-posta adresini ve bu uygulama için yeni bir parola girip **İlk kayıt** seç. E-postadaki bağlantıyla hesabını doğrula. Yönlendirme sayfası açılmasa bile atölyeye dönüp **Giriş yap** seçeneğini dene. Supabase panelindeki yönetici parolanı kullanma.
2. Paneli kapat ve kutuları doğrula. **Bölümler** penceresinde **Bölüm no.** sayısal sırayı, **Bölüm adı** katalogda ve JSON’da kullanılacak adı belirler. Adı burada değiştirmek yerel çalışma başlığını etkilemez. **Sürüm** yeni kayıtta v1, güncellemede mevcut ve sonraki sürümü gösterir. Sürümü sunucu belirler. **Yayınla** seçip bilgileri kontrol et. Boyut sınırı 5 MB, ad sınırı 120 karakterdir.
3. Düzenlemek için yerel çalışma dosyanı açıp doğrula. Listeden hedef numarayı seçip **Güncelle** ile onayla. Listeden seçim yalnızca hedef numarayı değiştirir. **Yayından kaldır** oyuncu erişimini kapatır. **Yeniden yayınla** atölyede açık olan bölümü gönderir.
4. Panel her açıldığında ve başarılı işlemlerden sonra en büyük numaranın bir sonrası önerilir. **+ Yeni bölüm** liste seçimini temizler. Dolu bir numarayı elle yazmak güncelleme başlatmaz.
5. Windows’ta **Beni hatırla** seçeneği yenileme anahtarını Windows hesabına bağlı DPAPI ile şifreler. Parola saklanmaz. Panel açıldığında oturum yenilenir ve yayın yetkisi tekrar denetlenir. **Çıkış yap** yerel kaydı siler. Paylaşılan Windows hesaplarında bu seçeneği kullanma.
6. Bağlantı kesilirse veya sürüm değişmişse listeyi yenileyip son durumu kontrol et.

### Sunucu

FeedCuties projesinde [kurulum SQL’i](../../supabase/migrations/202612220001_fc_levels.sql) uygulandı. Yeniden çalıştırma. Sıralama için ayrıca [fc_reorder işlevi](../../supabase/migrations/202612230001_fc_reorder.sql) gerekir. Yeni kurulumda yönetici `fc_publishers.email` alanına yetkili adresi küçük harfle ekler. Varsayılan Supabase e-posta hizmeti yalnızca proje ekibine gönderim yapar. Harici yayıncı için özel SMTP gerekir.

Katalogda `n` bölüm numarasıdır. Atölye listeyi 100 satırlık sayfalarla okur, JSON dosyalarını indirmez. Eski sürümler ve katalog güncellemesi başarısız olan yüklemeler özel depoda yer kaplamaya devam eder. Temizlik yaparken güncel katalogdaki yolları koru.

1. **Aç** ile PNG, WebP veya JPG seç ya da pencereye sürükle. **Arka planı otomatik ayır** opak resimlerde kenarlardaki baskın renge bağlı alanları temizler ve dış boşlukları kırpar. Gölge kalırsa renk toleransını yükselt, şekil kaybolursa azalt. Bu ayarlar özgün görselden yeniden mozaik üretir, elle yapılan değişiklikleri sıfırlar. Zaten saydam görsellerde işlem atlanır. Karmaşık fotoğraflarda önceden ayıklanmış bir görsel kullan.
2. **Uzun kenar** başlangıçta 40 hücre, renk sayısı 10. Kenar boşluğu bu ölçüye dahildir. Kısa kenar görselin oranına göre hesaplanır. Zorluk seçimi bunları değiştirmez. Ayar adının üzerine gelerek açıklamayı, ↺ düğmesinde varsayılanı gör. Mevcut kare kayıtlar açıldığında şekillerini korur. Bir FCMAP dosyasını dönüştürmek için uzun kenarı seçip **Görsel ayarlarını uygula** düğmesine bas. Bu işlem veya görsel ayarını değiştirip üretmek elle yapılan düzenlemeleri sıfırlar. Önce bir kopya kaydet. JSON açıldığında yalnızca kayıtlı mozaik vardır.
3. Renk kutusundan tonu seç veya altına altı haneli HEX kodu yaz. Numaradan fırçayı seç. Sol tuşla boya, sağ tuşla sil. Yarı saydam kenarlarda alfa eşiği %45. Palet numaraları oyun kimliğidir. Aynı tona ayarlanan iki numara farklı kaynak kalır.
4. **Kutuları üret ve doğrula** her renkteki birim sayısını kaynak sayısıyla eşitler. Kutu miktarı minimum ve azami birim sayıları arasında rastgele seçilir. Erişilebilir kaynak sayısı daha azsa kutu küçülür. Tuzaklı üretimde en uzun ve en kısa sütunun farkı ortalama sütunun dörtte birini geçmez, en az bir kutuya izin verilir. Yığma yüzdesi önceki sütunu yeniden seçme olasılığıdır, bu sınırı gevşetebilir. Hazır ayarlar başlangıç değerleridir, zorluk ölçümü değildir.
5. Kutu alanında her satır bir sütun, soldaki ilk kutu öndedir. `2x7 1x3` önce 2. renkten 7, sonra 1. renkten 3 birim demektir. Boş satır boş sütundur. Elle değiştirdikten sonra **Sırayı doğrula** seç.
6. **Oyna** bölümü gerçek sahnede açar. **Çözümü izle** seçili sırayı doğrulamadaki gibi tek tek uygular. **Paralel deneme** açıkken boş slotları hemen doldurur. Bu seçenek normal oyunu etkilemez. Her kutunun ayrı çıkış kapasitesi vardır. Dönüşteki birimler ve kaldırılmış kutular bu kapasiteyi tüketmez. Erişilebilir hedefi olmayan kutu bekler. Çözüm araması sırayla seçimleri kontrol eder. Paralel denemede boş yuvalar beklemeden doldurulur. Arılar kendi kutularına doğrulama sırasında ayrılan kaynakları toplar. Böylece farklı çıkışlardan yola çıksalar bile anahtar yolu açılır. **Sırayı doğrula** ulaşılabilen durumları dener. “Bölümün çözümü yok” bütün sıraların kilitlendiğini gösterir. “Arama sınırında bulunamadı” kanıt değildir, deneme sayısını artırıp yeniden dene.
7. **Kaydet** ile kutuları üretmeden bile çalışmayı `.fcmap` olarak sakla. **Farklı kaydet** yeni kopyaya geçer. **Aç** ile geri yüklenen çalışma kaynak görseli, ayarları, elle boyanan hücreleri, renk kilitlerini ve kutu metnini içerir. Otomatik tarama başlamaz.
8. Oynanabilir bölüm için kutuları üret veya **Sırayı doğrula** seç. **Diğer → Oyun dosyası aktar (JSON)** ile `res://levels/` altında oyun verisini kaydet. JSON kaynak görseli içermez.

**Çıkış aralığı (ms)** kutu başına iki birim arasındaki en kısa süredir. Oyun ve atölye bu değeri [game_settings.tres](../../config/game_settings.tres) dosyasından okur. Inspector üzerinden Spawn Ms değerini değiştirip kaydet ve atölyeyi yeniden aç. Varsayılan 180 ms. Eski bölümlerdeki çıkış aralığı yok sayılır. Eşzamanlı birim sayısı yalnızca yoldaki birimlerin üst sınırıdır.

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

## Çözüm araması

Editör yeni bir hamle denerken açık yolları ve renklere göre erişilebilir kaynakları önceki durumdan kopyalar. Bir dalda açılan yol diğer seçenekleri etkilemez. Hamlelerin denenme sırası ve arama sınırı aynı kalır.

Üretim sırasında editör, bulunan sırayı 16 farklı arı varış düzeniyle sınar. Bu denemeler işlemcide en fazla sekiz işçiye dağıtılır. Her deneme kendi oyun oturumunu kullanır. Rastgelelik tohumu deneme numarasından geldiği için çekirdek sayısı sonucu değiştirmez.

## Oyun bağlantısı

`main.tscn` kökünde Inspector'daki **Level File** alanına JSON seç. Boşsa Renkli kavşak açılır. Örnek dosya `res://levels/filiz.json`. JSON sürüm 1 dizinleri sıfırdan başlar. Hücrelerde -1 boştur. Yükleme sırasında resmin altına boş bir geçiş satırı eklenir. Giriş ile çukur bu satırın ortasındadır.

Android profili oyun kaynaklarını ve `levels/*.json` dosyalarını paketler. Yeni bağımsız oyun kaynakları eklendiğinde profilin kaynak seçimini kontrol et. Test bölümlerini dağıtmamak için proje dışında sakla.

### Palet ve çalışma alanı

Panel ayırıcılarını yatay veya dikey sürükleyerek mozaik, palet, ayarlar, kutular ve çözümler için ayrılan alanı değiştir.

- × ile tek bir rengi kaldır. Birkaç tonu tutmak için kilit simgelerini etkinleştirip **Yalnız kilitli renkler** düğmesine bas. Diğer renkler CIELAB uzayında en yakın tona taşınır. Boş hücreler değişmez. Palet panelindeki **Geri al** son palet birleştirmesini geri getirir.
- Mevcut kutuların renk numaraları güncellenir. Kaydetmeden önce sıralamayı tekrar doğrula.
- Renk ayıklama seçenekleri Dengeli, Az renk, İnce tonlar ve Panda. Panda pembe bölgeleri ayırır ve kalan tonları siyah, koyu gri ve beyaza indirger.
- Arka plan için Düz zemin, Hafif gölge, Hassas kenar veya Orijinal kadraj seç. **Görsel ayarlarını uygula** başlangıçtaki görseli yeniden işler. Kapalı kilit simgesi, aynı görsel yeniden işlenirken rengin ve o renkteki hücrelerin korunacağını gösterir. Izgara değişirse hücreler orantılı taşınır. Kilitler renk sınırına göre önceliklidir. Yeni görselde sıfırlanır, JSON ile kaydedilir.

### Mozaik araçları

Ayar başlıkları tıklanınca açılır ve kapanır. Ctrl + tekerlek imlecin çevresine yakınlaştırır. Orta tuşu basılı tutup sürükle. **Sığdır** görünümü ortalar ve %100'e döner.

- Palet numarası fırçayı seçer. Sol tuşla sürükleyerek boya. Sağ tuş her araçta siler.
- **Doldur** dört yönde bitişik aynı renkleri, **Değiştir** aynı renkteki bütün hücreleri boyar. Boş hücrelere de uygulanabilir.
- **Damlalık** hücre rengini alıp fırçaya döner. Ctrl+Z veya araç çubuğundaki **Geri al** son 20 boyama işlemini geri alabilir. Mozaik yeniden kurulduğunda geçmiş temizlenir.
- Görsel işleme ve bölüm üretimi sırasında ilerleme çubuğu geçerli aşamayı gösterir. Günlükte geçen süreyi ve denemeleri izle. **İptal et** devam eden işi bir sonraki kontrol noktasında sonlandırır.

### Zorluk ölçümü

Her doğrulamadan sonra bölümü iki yapay oyuncu 60'ar kez oynar. Sonuç **Üretim** sekmesinin sağında, seçilen zorluğun hedefiyle birlikte görünür.

- **Rastgele oyuncu** seçilebilir kutulardan birini kura ile alır. Oranı yüksekse bölüm düşünmeden geçilir.
- **Dikkatli oyuncu** ön sırada hedefleri en çok açılmış kutuyu seçer ama ilerisini hesaplamaz.
- **Tahmini süre**, boşalan slot bir saniye içinde doldurulursa ve hız paketi kullanılmazsa geçerlidir.

| Zorluk | Slot | Rastgele kazanma hedefi | Dikkatli kazanma hedefi |
| --- | --- | --- | --- |
| Easy | 4 | %15–40 | %90–100 |
| Normal | 4 | %4–18 | %75–100 |
| Hard | 3 | %0–6 | %35–100 |
| Extreme | 3 | %0–2 | %5–90 |

**Kutuları üret ve doğrula** en fazla **Ölçülecek dizilim** kadar dağılımı 30'ar oyunla dener, hedefe en yakın olanı seçer. Seçilen sıra, arılar farklı sırayla varınca da kazandırıyorsa kabul edilir. Hedef tutmazsa slotu azalt veya **Tuzak kutu %** değerini artır. Az renkli görsellerde rastgele oyuncuyu durdurmak zordur.

Kutular 15–50 birim alır. Bir rengin toplamı 15'ten azsa o renk tek ve küçük bir kutu olur. Bu sınırdan önce kaydedilen çalışmalar açılınca değerler aralığa çekilir. Hazır kutu metni değişmez.

İş penceresi bütün işin kalan yüzdesini, bulunan ve gereken çözüm sayısını ve kalan süreyi gösterir. Süre üst sınırdır. Çözüm erken bulunursa iş daha önce biter.

### Özel kutular dahil

**Zorluk** seçiminin altındaki **Özel kutular dahil** açıkken üretim, özel türlerin sayısını, yerini ve ayarlarını seçilen zorluğa göre belirler.

- **Türler · otomatik:** Easy 1, Normal 2, Hard 3, Extreme 4 tür kullanır. Her üretimde yeniden seçilir, pozitif üretim tohumu seçimi sabitler.
- **Türler · elle seç:** Yalnızca işaretlediğin türler kullanılır.
- **Senin ayarların:** Elle yerleştirdiğin veya yüzde verdiğin türler olduğu gibi kalır ve otomatik seçimde sayıya dahildir. Verdiğin toplam sınır aşılmaz.
- **Hedefe yaklaşma:** Ölçüm zorluğun hedefinden uzaksa üretim tuzak payıyla birlikte özel türlerin miktarını da değiştirir. Hedef tutmayabilir, sonucu **Zorluk ölçümü** gösterir.

Kullanılan yüzde ve sınırlar tür ayarlarında görünür. Birini değiştirirsen o türün ayarları senin olur. Dokunmadıkların sonraki üretimde yenilenir, seçenek kapalıyken üretince kalkar. Alt çubuk hangi türden kaç tane konduğunu yazar.

### Renk sırası

**Öncelik** menüsünde renk örneklerine tıklayarak bir veya birkaç renk seç. Seçilen renklerden uygun kutu yoksa otomatik seçim devreye girer. **Tüm renkler** bekleyen kutu tercihine bakmadan tüm uygun kutular arasından rastgele seçer. Her rengin taşınması garanti edilmez. **Otomatik** seçimi temizler. Çalışma dosyası seçimi saklar. Yeni görsel açıldığında seçim sıfırlanır.

**Hazır ayar uygula** yalnızca karıştırma yüzdesini, öne alma mesafesini ve bekleyen kutu tercihini değiştirir. Kapalı (%0, 8, %80), Hafif (%20, 8, %80), Dengeli (%45, 12, %60) veya Yoğun (%75, 16, %80) seçip kutuları yeniden üret. Renk seçimin korunur.

**Kutuları üret ve doğrula** sırasında en az iki aktif slot varsa ilerideki kutular kendi sütunlarında öne taşınabilir. Böylece henüz erişilemeyen bir renk slotta beklerken diğer kutular yolu açabilir.

- **Renk karıştırma %** uygun bir hamlede öne alma denemesi olasılığıdır. 0 kapatır. Taşınacak kutu sayısını garanti etmez.
- **Öne alma (hamle)** çözüm sırasında kaç seçim ileri bakılacağını belirler. Aynı kutu grubunda ikinci bir taşıma yapılmaz.
- **Bekleyen kutu tercihi %** erişilebilir kaynak sayısına göre seçim yapma olasılığıdır. Önce hiç hedefi olmayan, ardından kısmen çalışabilen kutular tercih edilir. 0 tüm uygun renkler arasından rastgele seçer. Görsel veya palet değişince bu hesap yeniden yapılır.
- Easy, Normal, Hard ve Extreme sırasıyla %0, %20, %30 ve %60 ile başlar. Eski çalışmalarda karıştırma kapalı açılır. Karışık sıra doğrulanamazsa üretici ilk geçerli sırayı kullanır. Elle düzenlenmiş kutuları doğrulamak sıralamayı değiştirmez.

### Oynatma hızı

**Oyna** ve **Çözümü izle** pencerelerinde sağ üst düğme etkin hızı gösterir. Her tıklamada 1× → 2× → 3× → 5× → 8× → 10× → 1× sırasıyla ilerler. Hız yalnızca açık oyun sahnesine uygulanır.

## Özel Bloklar

**Özel kutular** sekmesi sütunlardaki kutuları ve çekiçleri, **Harita nesneleri** sekmesi tahta ve generatörleri düzenler. Her türün yüzdesi ve toplam sınırı kendi bölümündedir. Sabit kutular sınıra dahildir. Konum, renk veya birim sayısı uyuşmazsa üretim durur.

Çözülmemiş taslağı .fcmap olarak saklayabilirsin. Çalışma dosyası yalnızca sabit yerleşimleri ve ayarları tutar, otomatikler yeniden üretilir. Yeniden üretimde önce sabit konumlar ayrılır. JSON içe aktarımında kesinleşmiş türler sabit sayılır. Düzeni değiştirdikten sonra **Sırayı doğrula** seçeneğini kullan. Dışa aktarım ve yayın öncesinde kayıtlı sıralar jokersiz oynatılarak kontrol edilir.

### Harita nesneleri sekmesi

- **Seçim:** Nesneye haritada veya sağdaki listede tıkla. **Seç** aracı belgeyi değiştirmez. Esc aracı, sonra seçimi bırakır. Delete seçili nesneyi siler.
- **Anahtarlar:** Kilitlerin anahtarları haritada mavi simge ve numarayla görünür, sağdaki listede kutusuyla yazar. **Anahtar** aracı seçili anahtarı taşır. **Kutusuna git** kilitli kutuyu açar. Tahtanın altındaki anahtara ikinci kez tıklamak tahtayı seçer.
- **Bilgi şeridi:** Etkin aracı ve haritadaki ilk sorunu gösterir.
- **Otomatik üretim:** Ayarlar **Kutuları üret ve doğrula** ile uygulanır. **Otomatikleri sabitle** nesneleri sonraki üretimde korur.
- **Geri alma:** Ctrl+Z ve Ctrl+Y, mozaik boyamasıyla ortak geçmişi kullanır.

### Özel kutular sekmesi

Önce üretim sekmesinde kutuları üret veya kutu metnini yaz.

- **Araçlar:** Kutuyu seçip **Gizli**, **Bağlı**, **Yığın**, **Kilit**, **Çekiç** veya **Silgi** düğmesine bas ya da önce aracı seçip kutuya tıkla. **Fırça** açıkken araç art arda uygulanır. Esc önce bekleyen çifti, sonra fırçayı bırakır.
- **Bağlama:** İlk uca tıkla. Uygun eşler yeşil çerçeve alır, engelli bir kutunun üzerine gelince nedeni bilgi şeridinde görünür. İkinci tıklama çifti kurar. Çift tıklama veya **Eşine git** diğer uca götürür. Sarı ok, ekran dışındaki eşin yönünü gösterir.
- **Görünüm:** Düz çerçeve ve ELLE sabit, kesik çerçeve ve OTO otomatik yerleşimdir. Ctrl + tekerlek yakınlaştırır. **Oyundaki görünüm** gizli kutuları paket olarak gösterir. Bağ çizgileri seçili çift, tümü veya kapalı olabilir.
- **Ayarlar:** Her türün olasılığı ve sınırı ayrıdır. **Otomatikleri yenile** yalnızca o türün otomatiklerini yeniden dağıtır. Kaydedilmesini istediğin otomatikleri **Otomatikleri sabitle** ile sabitle. **Tümünü temizle…** onay ister.
- **Liste:** Uçlara tıklayarak git, × ile yalnızca niteliği sil. Aramaya `3,5` (sütun, kutu) veya `çift 2` yaz.
- **Geri alma:** Ctrl+Z ve Ctrl+Y çiftleri ve toplu işlemleri bütün olarak geri alır ve yineler. Yeni belge açılınca geçmiş temizlenir.

- **Otomatiği sabitleme:** Otomatik bir yerleşime kendi aracıyla tıklamak onu elle konmuş sayar.

Her değişiklik eski çözümü geçersiz kılar. **Yeniden çözüm ara ve doğrula** düzeni değiştirmeden çözüm arar ve sonucu düğmenin yanında gösterir. Arama durum sınırına takılırsa düğmeye yeniden basmak sınırı 4, 16 ve en çok 64 katına çıkarır. Düzen değişince sınır başa döner.

**İlk karşılaşmayı göster** o türün anlatımını açar. Önizlemede anlatım açıkken oyun ve otomatik seçimler durur. Onaylar oyuncu kaydını değiştirmez.

### Bağlı kutular

**Özel kutular** sekmesinde **Bağlı** aracını seçin. İlk kutuya ve komşu sütundaki eşine tıklayın. Bir ucu kaldırınca iki kutu da normal hale gelir. Yüzde otomatik seçim olasılığını, sınır sabit çiftler dahil toplam çift sayısını belirler. Azami sıra farkı (`max_gap`) sıfırken iki kutu aynı sırada olmalıdır.

Çalışma dosyası sabit uçların konumlarını ve ayarlarını saklar. Oyun JSON’unda iki komşu sütundaki uçlar aynı boş olmayan `pair_id` metnini ve `special_type: "linked_box"` değerini taşır. İki uç da öndeyken iki boş yuva gerekir. Çözüm sırasında uçlardan birinin sütun numarası tek hamleyi temsil eder. Kutular farklı renk ve sayıda arı taşıyabilir. İkisinin de sayacı sıfırlanınca iki yuva birlikte açılır.

### Gizli kutu yığını

**Özel kutular** sekmesinde **Yığın** aracıyla ön sıranın arkasındaki normal bir kutuya tıklayın. Tıklanan kutudan itibaren ardışık normal kutular **Gizli yığın** ayarındaki üst sınıra kadar alınır. Alt sınır sağlanmazsa yerleşim reddedilir. Seçili yığının boyutu ve sayacı sağ panelden değişir. “Kalan sayıyı göster” açıksa paket ×N gösterir.

Çalışma dosyası üretim ayarlarını ve sabitleri saklar. Oyun JSON’unda ilk içerik kutusunun `stack_size` alanı kendisi dahil kaç kutunun pakette olduğunu, `show_count` sayacın görünürlüğünü belirtir.

### Kilit ve anahtar

**Özel kutular** sekmesinde **Kilit** aracıyla kutuya tıklayın. Anahtar rastgele bir kaynak hücresine konur. Yerini sağ paneldeki küçük haritaya tıklayarak ya da sütun ve satır yazarak değiştirin. Çift numarası 1–999 arasında ve benzersizdir. Hücreler sol üstten 1 ile başlar. Bir hücrede tek anahtar bulunur.

Elle yerleşimler .fcmap dosyasında saklanır. Yüzde ve üst sınır otomatik çiftleri belirler. Her turda uygun sütunlardan rastgele sırayla birer kutu seçilir. Üretim tohumu 0 ise dağılım yeniden seçilir. Aynı pozitif tohum ve aynı ayarlar sonucu tekrarlamanızı sağlar. Üretici anahtarı kaynak hücresine koyar. Boş ve erişilebilir bir hücreye elle koyarsanız kilit başlangıçta açılır. Çözümü doğruladıktan sonra dışa aktarın. JSON içinde kutunun `key` alanı çift numarasını (id) ve sıfırdan başlayan x, y koordinatlarını taşır.

### Çekiç ve tahta

**Harita nesneleri** sekmesinde **+ Tahta** düğmesine basıp hücreleri sürükleyerek kapatın. Numara kendiliğinden verilir. Canı sağ panelden ayarlayın. Sağ tuş hücreyi tahtadan çıkarır. Bir hücrede tek tahta bulunur. Altındaki kaynak ve anahtar, tahta kalkana kadar görünmez ve toplanamaz.

Çekiç için **Özel kutular** sekmesinde **Çekiç** aracını ve vuracağı tahtayı seçip bir kutuya tıklayın. Çekiç o kutunun önüne konur ve kutu ön sıraya gelince çalışır. Sütun sonuna da konabilir. Konmuş çekicin tahtasını değiştirmek için kutusunu seçip sağ paneldeki tahta listesini kullanın. Bir tahtanın çekiçleri tamamlanınca araç, çekici eksik sonraki tahtaya geçer. Her çekiç bir hasar verir ve slot kullanmaz. Çekici listedeki × ile veya niteliksiz kutuda **Silgi** ile kaldırın. Tahta silinince çekiçleri de silinir. **Harita nesneleri** listesinde sarı yazılan tahtanın çekici eksiktir.

Yüzde, uygun hücrelerin tahta başlatma olasılığıdır. Üst sınır sabit tahtaları da sayar. Otomatik tahtalar için can aralığını ve en çok hücre sayısını belirleyin. **Kutuları üret ve doğrula** sabit tahtaları korur ve eksik çekiçlerini tamamlar. **Sırayı doğrula** mevcut tahtaları değiştirmez, çekiç eksikse kaç tane gerektiğini bildirir.

Oyun JSON’unda `boards` listesi `id`, `hp` ve `cells` ([x, y] çiftleri), `hammers` listesi `column`, `row` ve `target` alanlarını taşır. Koordinatlar ve sıralar sıfırdan başlar.

### Kaynak generatörü

**Harita nesneleri** sekmesinde **+ Generatör** düğmesine basıp mozaikte bir hücreye tıklayın. O hücredeki kaynak kalkar ve **Besleme alanı** aracı açılır. Yenilenecek hücreleri boyayın, sağ tuş çıkarır. Renk ve kapasite sağ paneldedir. Seçili generatörü taşımak için **Generatör** aracıyla başka hücreye tıklayın.

Makine yalnızca alanındaki kendi rengini yeniler. Her yenileme kapasiteyi bir azaltır ve bir arı daha ister. 100 kırmızı kaynak ve 20 kapasite için kutularda toplam 120 kırmızı arı gerekir.

Yüzde, kaynağa komşu boş hücrelerin makine alma olasılığıdır. Üst sınır sabit makineleri de sayar. Otomatik makineler için kapasite aralığını ve alan uzaklığını belirleyin. **Kutuları üret ve doğrula** sabit makineleri korur. **Sırayı doğrula** makineleri değiştirmez.

Oyun JSON’unda `machines` listesi `id`, `x`, `y`, `color`, `capacity` ve `area` ([x, y] çiftleri) alanlarını taşır. Koordinatlar ve renk sıfırdan başlar.
