# FeedCuties — Mobil bulmaca oyunu

Oyuncu sütunların tepesindeki kutuları sınırlı sayıdaki aktif slota yerleştirir. Kutulardan çıkan taşıyıcılar kendi renklerindeki kaynakları ortak çukura götürür. Bulmaca, yeni yollar açacak kutuları slotlar kilitlenmeden seçmektir.

Android için Godot ile geliştirilir. Ekran dikeydir, temel kontrol dokunmadır. Hedef kitle gündelik mobil oyun oyuncularıdır. Görsel dil sıcak ve rahatlatıcıdır. Sevimli karakterler için stil referansı 1980’lerin Şirinler çizgi filmidir. Ses efektleri, müzik ve titreşim ayarlardan kapatılabilir.

## 1. Kutu seçimi ve bölüm sonucu

- **Sütun** seçilmeyi bekleyen kutu listesidir. Sütun sayısı ve görünür derinlik bölüme göre değişir. Biten sütun boş kalır.
- **Slot** aktif bir kutunun yeridir. Bölümün temel slot sayısına oyuncunun kalıcı bonusu eklenir. Örneğin 4 temel slot ve +1 kalıcı bonusla oyuncu 5 slotla başlar.
- Oyuncu yalnızca bir sütunun en üstündeki kutuya dokunabilir. Kutu ilk boş slota gider. Boş slot kaldıkça önceki işlemleri beklemeden seçim yapılabilir. Normal oyunda geri alma, iade ve takas yoktur.
- Kutular tek renklidir. Her kutunun başlangıçtaki karakter sayısı bölüm tasarlanırken belirlenir. Aynı renkten birden fazla kutu aktif olabilir.
- Hedef bulamayan kutu slotta bekler. Yeni yol açılınca bekleyen tüm kutular tekrar hedef arar. Normal akışta kutu **son karakteri teslimatı tamamladığında** kalkar.
- Süre ve hamle sınırı yoktur. Oyunu bitiren her seçim sırası geçerlidir. Yanlış seçim anında ceza vermez. Sonucu daha sonra bir kilitlenmeyle ortaya çıkabilir. Extreme bölümlerde yalnızca 2–3 çözüm kalması hedeflenebilir.

### Sonuç kontrolü

1. **Kazanma** — Sahada kaynak kalmadığında son yükün çukura teslim edilmesini bekle. Joker veya devam işlemi son kaynağı silerse ve taşınan yük yoksa hemen kazanılır. Artan kutular galibiyeti engellemez.
2. **Devam** — Toplama veya teslimat sürüyorsa ya da yeni hedef atanabiliyorsa kayıp oluşmaz. Aktif karakter sınırına takılan kutu erişimsiz sayılmaz. Boş slot ve seçilebilir kutu varsa tüm aktif kutular durmuş olsa bile oyuncu seçim yapabilir.
3. **Kayıp** — Kaynak kaldığı hâlde tüm işlemler bitmişse ve yeniden değerlendirme sonucunda hiçbir aktif kutuya hedef atanamıyorsa oyuncunun yeni kutu ekleyip ekleyemediğine bakılır. Tüm slotlar doluysa veya sütunlarda seçilebilir kutu kalmadıysa oyuncu kaybeder. İkinci durumda boş slot bulunması sonucu değiştirmez.
4. **Kilitlenmeden çıkış** — Sütunlarda seçilebilir kutu ve ekranda yer varsa SLOT kullanılabilir. Gold veya ödüllü reklamla devam edildiğinde aktif kutular kaldırılır. Her kutunun kalan miktarı kadar aynı renkteki en yakın kaynak silinir. Ardından sonuç yeniden değerlendirilir.

**Önerilen mesafe hesabı** — Devam işleminde kutunun çıkış hücresinden yatay ve dikey uzaklıkların toplamını kullan. Engelleri yok say, böylece erişilemeyen kaynaklar için yol aramak gerekmez. Kutuları slot sırasıyla işle. Eşit uzaklıkta önce üstteki, sonra soldaki kaynağı sil.

## 2. Taşıyıcılar ve yol bulma

- Her taşıyıcı kendi renginden tek bir kaynağı alır, ortak çukura girer ve yüküyle birlikte yok olur. Çukur yalnızca teslimat noktasıdır. Kapasitesi ve eşzamanlı kabul sınırı yoktur. Normalde sabit konumdadır, istisnai bölümlerde taşınabilir.
- Hareket kutudan başlar. Boş hücrelerde yukarı, aşağı, sağa ve sola ilerlenebilir, dönüş yapılabilir. Çapraz geçiş yoktur. Kendi rengindekiler dahil tüm kaynaklar engeldir.
- Hem toplama noktasına gidiş hem teslimat yolu mümkün olmalıdır. **Prototipte sınanacak kural** — Kaynağın dört komşusundan birine gelmek toplamaya yeter. Kaynak alındığı anda hücresi geçilebilir olur.
- Merkezi sistem, erişilebilir ve ayrılmamış hedefler için sırayla karakter çıkarır. Her karakter çıkmadan önce en yakın uygun kaynağı kendine ayırır. Aynı hedef iki kez atanamaz. Tek uygun kaynak varsa yalnızca bir karakter çıkar. Tüm kutular ortak bir aktif karakter üst sınırına tabidir.
- Taşıyıcılar birbirlerinin yolunu kapatmaz. Görsel olarak hafifçe ayrışabilir, gerektiğinde birbirlerinin içinden geçebilirler.

### Aynı renkli kutular için önerilen öncelik

Önce slota daha erken giren kutuya hedef ata. Bu kutu erişemediği kaynakları diğer kutular için engellemez. Mesafeyi kutudan toplama noktasına yürünecek adım sayısıyla ölç. Eşitlikte önce üstteki, sonra soldaki kaynağı seç. Bu düzen ilk kutunun işini bitirip slot açmasını kolaylaştırır ve eşitlikleri tekrarlanabilir biçimde çözer. Tıklama hızından bağımsız sonuç garantisi vermez.

## 3. Renk dengesi ve jokerler

Bölüm başında her renk için kutulardaki toplam karakter sayısı o renkteki kaynak sayısına eşittir. Kaynağa giden karakter hâlâ o kaynağın karşılığıdır. Yükünü almış karakter ise teslimat yapmaktadır. Aynı kaynağı silerken hem atanmış karakteri hem de kutudan başka bir karakteri eksiltme.

Bir renk beklenmedik biçimde erken tükenirse o renkteki fazla karakterleri ve gereksiz kutuları kaldır. Olağan teslimatları bu düzeltme nedeniyle iptal etme.

Jokerler yalnızca mevcut bölümü etkiler. Bölüm başına kullanım kotası yoktur. SLOT ekran kapasitesiyle sınırlıdır. Jokerler önceden satın alınabilir veya envanter boşsa kullanım sırasında gold ile alınabilir. Hedef seçimi oyunu duraklatır. Geçersiz hedef joker tüketmez.

| Joker | Etki | Geçici fiyat (gold) |
|---|---|---:|
| SLOT | Ekranda yer varsa bir aktif slot ekler. Kilitlenme sırasında da kullanılabilir. Sınırda devre dışıdır ve ücret veya joker tüketmez. | 60 |
| PICK | Boş slot varsa görünür kutulardan birini seçtirir. Altındaki kutular yukarı kayar. Kilitli kutu ve gizli paket seçilemez, bağlı kutu eşiyle gelir. | 30 |
| BOMB | Dokunma noktası etrafındaki karede her renkten kaynağı siler. Kenar en az 4 hücredir, büyük resimde uzun kenarın yaklaşık altıda birine çıkar (48 hücrede 8×8). Alan harita kenarında kırpılır. | 50 |
| COLOR REMOVE | Erişilemeyen bir kaynağa da dokunulabilir. Seçilen rengin tüm kaynaklarını, aktif ve gizli kutularını, hareket hâlindeki karakterlerini kaldırır. | 90 |

**BOMB** çukura veya patlama alanındaki karakterlere doğrudan zarar vermez. Silinen hedefe giden karakter nerede olursa olsun kaldırılır. Atanmamış kaynak için önce aynı renkteki aktif kutudan, sonra sütunlarda tepeye en yakın uygun kutudan bir boşta karakter düşülür. Önerilen alan hesabında merkeze dokunma noktasına en yakın ızgara kesişimi alınır ve her yönde kenarın yarısı kadar hücre sayılır. Generatör alanında silinen kaynak, toplanmış gibi generatörün kapasitesinden yenilenir.

## 4. Bölüm üretim aracı

Araç yalnızca geliştirici tarafından kullanılır. Tasarımcı arka planı ayıklanmış görseli yükler. Araç görseli seçilen ızgaraya pikselleştirir, benzer renkleri birleştirir ve ayarlanan renk üst sınırını uygular. Saydam hücreler boş ve yürünebilirdir. Dolu hücreler birer kaynaktır ve birlikte resmi oluşturur.

Zorluk parametreleri renk sayısı, aktif slot sayısı, sütun sayısı, kutu başına karakter sayısı, kaynakların birbirini kapatma oranı, görünen kutu sayısı ve geçerli çözüm sayısıdır. Araç bunları birlikte kullanarak kutuları üretir ve sıralar. Sütun sayısının alt ve üst sınırları açık, önerilen alt sınır 3.

- Zorluk hesabı oyuncunun kalıcı gelişimlerinden bağımsızdır. Her bölüm temel slot sayısıyla, jokersiz ve hiçbir geliştirme gerekmeden çözülebilmelidir. Tasarımcı en az 1 olmak üzere gereken minimum çözüm sayısını girer. Araç yeterli sayıda farklı geçerli seçim sırası bulur ve kaydeder. Minimum sayı tek başına Extreme için üst sınır sağlamaz.
- Aynı sıra farklı hızlarda tercihen aynı sonucu verir. Zamanlama etkisi kabul edilebilir. Sonucu etkiliyorsa doğrulama gerçek hareket ve zamanlamayı simüle etmeli, kayıtlı çözüm yeniden oynatılabilmelidir.
- Başarısız üretim otomatik tekrarlanır. Her deneme bildirilir, sınırlı sayıda denemeden sonra araç durur ve başarısızlığı bildirir. Bölümler elle düzenlenebilir. Düzenlenen bölüm de doğrulamadan geçmelidir.

### Izgara boyutu için önerilen hesap

Kare ızgarada kenar uzunluğunu iki sınırla değerlendir. İlk sınır görsel okunabilirlik, ikincisi taşıma süresidir.

- Görsel sınır = ⌊oyun alanının kısa kenarı / okunabilir en küçük hücre kenarı⌋. İki ölçü de aynı birimde olmalı.
- Süreye göre tahmini sınır = ⌊√(saniyedeki ortalama teslimat × hedef saniye / dolu hücre oranı)⌋. Ortalama hız, seçim beklemeleri dahil temsili oynanıştan ölçülür.
- İki sınırın küçüğünü al. Dikdörtgen görselde en ve boyu ekrana ayrı ayrı sığdır, toplam dolu hücreyi teslimat bütçesiyle karşılaştır.

**Örnek varsayımlar** — 360 dp oyun alanı, 8 dp hücre, %75 doluluk, saniyede 10 teslimat ve 120 saniye için görsel sınır 45, süre sınırı 40 çıkar. Bu örnekte 40×40 yaklaşık 1.200 kaynak demektir. Aynı koşullarda 512×512 yaklaşık 196.608 kaynak ve 5 saat 28 dakika gerektirir. Bunlar cihaz ölçümü veya sabit oyun limitleri değildir.

Alt sınır için seçilen renklerin temsil edilebildiği, görselin tanınabildiği ve istenen çözümleri sağlayan en küçük boyutu dene. İlk prototipte 16×16, 24×24, 32×32 ve 40×40 karşılaştırılabilir. Tek hücreye dokunmayı gerektiren jokerlerin isabet oranını ve düşük performanslı Android cihazlarda kare süresini ayrıca ölç.

## 5. İlerleme ve ekonomi

- Başlangıç bakiyesi 100 gold. Bölümün temel ödülü zorluğa göre 20–100 gold. Yıldız ve skor yoktur.
- İlk kampanya galibiyeti Easy 20, Normal 40, Hard 70, Extreme 100 gold kazandırır. Zorluk belirtilmemişse Easy ödülü geçerlidir. Alıştırma ödülsüzdür.
- Bölüm 1× başlar. Manuel 3× yalnızca aktif oyunda gerçek süre tüketir. Varsayılan paket 50 gold karşılığında 600 saniyedir. Son bekleyen kutu slota seçildiğinde bölüm sonuna kadar ücretsiz 3× başlar. Bu özellik taşıyıcı hareket bonusundan bağımsızdır.
- Mağazada 5 dakikalık (30 gold) ve 30 dakikalık (120 gold) hız paketleri de vardır.
- Süsleme odasında birim (arının yerine geçen karakter), şapka, zemin, kutu görünümü ve kazanma kutlaması gold ile alınır (100–400 gold). Süsler oynanışı değiştirmez, satın almadan önce denenir ve bir kez alınınca hep kalır.
- İlk açılışta dört temel jokerin her birinden 1 adet verilir. Sonrası gold ile alınır.
- Kaybeden oyuncu mevcut bölümü tekrar dener. Tamamlanan bölümler tekrar oynanamaz. Son bölümden sonra oyuncu yeni içerik güncellemesini bekler.
- Normal reklamlar seyrek gösterilir, ödüllü reklamlar da bulunur. İlk sürümde uygulama içi satın alma yoktur.

### Enerji ve kalıcı enerji geliştirmeleri

Başlangıç kapasitesi **5 enerji**, yenilenme süresi **1 enerji için 20 dakika**. Enerji sıfırken oyuncu bekleyebilir veya enerji için ödüllü reklam izleyerek **1 enerji** kazanabilir. Gold ile enerji alınamaz. Yenilenme, reklam ve iadeler oyuncunun güncel kapasitesini aşamaz.

İlk denge ayarında iki kalıcı geliştirme birbirinden bağımsızdır. Her satırdaki kademeler sırayla açılır. Parantezdeki tutar ilgili kademenin yetenek puanı maliyetidir.

| Geliştirme | Başlangıç | 1. kademe | 2. kademe |
|---|---|---|---|
| Enerji kapasitesi | 5 | 6 (5 puan) | 7 (10 puan) |
| 1 enerji için bekleme | 20 dk | 18 dk (5 puan) | 15 dk (10 puan) |

| Olay | Enerji ve ilerleme |
|---|---|
| Yeni denemeye giriş | Girişte 1 enerji düşülür. |
| Kazanma | Girişte alınan 1 enerji bir kez iade edilir. |
| Kayıp veya uygulamayı kapatma | İade yapılmaz, ek kesinti olmaz. Yarım bölüm kaydedilmez. |
| Manuel yeniden başlatma | Önceki denemenin enerjisi iade edilmez. Yeni deneme için 1 enerji gerekir. |
| Gold veya reklamla devam | Aynı deneme sürer. Yeni giriş ücreti alınmaz. Reklamla devamda süresi dolmamış geçici güçlendirmeler korunur. |

### Oyuncu seviyesi ve kalıcı slotlar

Oyuncu seviyesi bölüm numarasından bağımsızdır. XP yalnızca bölüm başarıyla tamamlandığında verilir. Başlangıç ayarında oyuncu her seviye atladığında **1 yetenek puanı** kazanır ve puanlarını nereye harcayacağını seçer. Puan verme aralığı denge ayarlarından değiştirilebilir. Örneğin her 2 veya 3 seviye artışında 1 puan verilebilir.

Kalıcı slot bonusu **+0** ile başlar ve **+2** ile sınırlıdır. İki kademe de yüksek yetenek puanı maliyetiyle veya birikimli ödüllü reklam izleyerek açılabilir. Oyunun herhangi bir yerinde tamamlanan her ödüllü reklam aynı sayaca bir kez katkı sağlar. Normal reklamlar sayılmaz.

| Kalıcı slot | Kademe maliyeti | Alternatif reklam eşiği |
|---|---|---|
| İlk ek slot (+1) | 15 yetenek puanı | Toplam 20 ödüllü reklam |
| İkinci ek slot (+2) | 50 yetenek puanı | Toplam 150 ödüllü reklam |

Kademeler sırayla açılır. Her ikisini puanla açmak toplam 65 puan tutar. Reklam eşiğine ulaşıldığında ilgili slot zaten puanla açılmışsa oyuncu slotu korur ve o kademe için ödediği puanları **yalnızca bir kez** geri alır. Örneğin iki slotu da puanla açmış bir oyuncu 20. reklamda 15, 150. reklamda 50 puan geri alır. Reklamla doğrudan açılan slot için iade yapılmaz.

Temel, kalıcı ve jokerle açılan slotların toplamı ekrana sığan slot sayısını aşamaz. Bu sınır bölümden bağımsızdır. **Tasarım önerisi** — En küçük desteklenen ekranda en yüksek temel slot sayısına ek olarak iki kalıcı slot için yer ayır. Böylece kalıcı bonus her bölümde kullanılabilir.

### Geçici güçlendirmeler

Oyuncu her 5 bölüm tamamladığında geçici bir güçlendirme seçer. Ayrıca günlük ödüllerden, ödüllü reklam izleyerek veya gold ile satın alarak güçlendirme edinebilir. Seçenekler gold veya ödüllü reklamla yenilenebilir.

| Geliştirme | Etki | Süre |
|---|---|---|
| Hareket hızı | Taşıyıcıların gidiş ve dönüş hızı artar | 10 dakika |
| Gold bonusu | Kazanılan bölümün temel gold ödülü artar | 30 dakika |

Süreler gerçek zamanla işler ve uygulama kapalıyken de ilerler. Her kopyanın bitiş zamanı ayrıdır. Kayıp veya yeniden başlatma süreyi sıfırlamaz. İleride 5 veya 15 dakikalık ya da belirli sayıda bölüm boyunca geçerli etkiler de eklenebilir.

Aynı türden en fazla **3 kopya** aynı anda etkin olabilir. Farklı nadirlikler de bu sınıra dahildir. Bonuslar toplanır. Örneğin üç +%10 hız bonusu toplam +%30 verir. İlk kopyanın süresi dolunca bonus +%20’ye iner.

**İlk denge önerisi** — Her iki geçici etki için Common +%10, Rare +%15, Epic +%20, Legendary +%30.

### Taşıma kapasitesi

Çoklu taşıma prototipe alınmadı. Her karakter tek kaynak taşıdığı için kutu sayıları, jokerlerin eksilttiği miktarlar ve bölüm doğrulaması aynı birimi kullanır.

### Açık ilerleme kararları

- Bölüm başına XP miktarı ve oyuncu seviyesi eşikleri.
- Geçici güçlendirmelerin gold fiyatları ve seçenekleri yenileme bedeli.

## 6. İleride değerlendirilecek fikirler

Bunlar temel kuralların parçası değildir. Gizli renkler, içinden sırayla kutu çıkan üreteçler, birlikte seçilen bağlı kutular, çift renkli kutular, geri alma veya takas jokerleri ve yeni jokerlerin ilerlemeyle açılması düşünülebilir.

