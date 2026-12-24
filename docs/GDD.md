# FeedCuties — Mobil bulmaca oyunu

Oyuncu sütunların tepesindeki kutuları sınırlı sayıdaki aktif slota yerleştirir. Kutulardan çıkan taşıyıcılar kendi renklerindeki kaynakları ortak çukura götürür. Bulmaca, yeni yollar açacak kutuları slotlar kilitlenmeden seçmektir.

Android için Godot ile geliştirilir. Ekran dikeydir, temel kontrol dokunmadır. Hedef kitle gündelik mobil oyun oyuncularıdır. Görsel dil sıcak ve rahatlatıcıdır. Sevimli karakterler için stil referansı 1980’lerin Şirinler çizgi filmidir. Ses efektleri, müzik ve titreşim ayarlardan kapatılabilir.

## 1. Kutu seçimi ve bölüm sonucu

- **Sütun** seçilmeyi bekleyen kutu listesidir. Sütun sayısı ve görünür derinlik bölüme göre değişir. Biten sütunun yeri kapanır, kalan sütunlar ortaya kayar.
- **Slot** aktif bir kutunun yeridir. Bölüm temel slot sayısıyla başlar. Yalnızca Ek slot jokeri o bölüme slot ekler, kalıcı slot yoktur. Bekleyen kutu kalmayınca boşalan slotlar kalkar, dolu olanlar ortaya kayar.
- Oyuncu yalnızca bir sütunun en üstündeki kutuya dokunabilir. Kutu ilk boş slota gider. Boş slot kaldıkça önceki işlemleri beklemeden seçim yapılabilir. Normal oyunda geri alma, iade ve takas yoktur.
- Kutular tek renklidir. Her kutunun başlangıçtaki karakter sayısı bölüm tasarlanırken belirlenir. Aynı renkten birden fazla kutu aktif olabilir.
- Hedef bulamayan kutu slotta bekler. Yeni yol açılınca bekleyen tüm kutular tekrar hedef arar. Normal akışta kutu **son karakteri teslimatı tamamladığında** kalkar.
- Süre ve hamle sınırı yoktur. Oyunu bitiren her seçim sırası geçerlidir. Yanlış seçim anında ceza vermez. Sonucu daha sonra bir kilitlenmeyle ortaya çıkabilir. Extreme bölümlerde yalnızca 2–3 çözüm kalması hedeflenebilir.

### Sonuç kontrolü

1. **Kazanma** — Sahada kaynak kalmadığında son yükün çukura teslim edilmesini bekle. Joker veya devam işlemi son kaynağı silerse ve taşınan yük yoksa hemen kazanılır. Artan kutular galibiyeti engellemez.
2. **Devam** — Toplama veya teslimat sürüyorsa ya da yeni hedef atanabiliyorsa kayıp oluşmaz. Aktif karakter sınırına takılan kutu erişimsiz sayılmaz. Boş slot ve seçilebilir kutu varsa tüm aktif kutular durmuş olsa bile oyuncu seçim yapabilir.
3. **Kayıp** — Kaynak kaldığı hâlde tüm işlemler bitmişse ve yeniden değerlendirme sonucunda hiçbir aktif kutuya hedef atanamıyorsa oyuncunun yeni kutu ekleyip ekleyemediğine bakılır. Tüm slotlar doluysa veya sütunlarda seçilebilir kutu kalmadıysa oyuncu kaybeder. İkinci durumda boş slot bulunması sonucu değiştirmez.
4. **Kilitlenmeden çıkış** — Oyuncu elindeki jokerlerden işe yarayanı kullanabilir. Yoksa bölüm başına bir kez [son şans](#şans-makinesi) çevirmesi yapar veya bölümü baştan oynar. SLOT için sütunlarda seçilebilir kutu ve ekranda yer gerekir.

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

Jokerler yalnızca mevcut bölümü etkiler. Bölüm başına kullanım kotası yoktur. SLOT ekran kapasitesiyle sınırlıdır. Jokerler satılmaz, [şans makinesinden](#şans-makinesi) çıkar. Aynı jokerden en fazla 3 tane taşınır, Joker cebi geliştirmesi bunu 5’e çıkarır. Hedef seçimi oyunu duraklatır. Geçersiz hedef joker tüketmez.

| Joker | Etki |
|---|---|
| SLOT | Ekranda yer varsa bir aktif slot ekler. Kilitlenme sırasında da kullanılabilir. Sınırda devre dışıdır ve joker tüketmez. |
| PICK | Boş slot varsa görünür kutulardan birini seçtirir. Altındaki kutular yukarı kayar. Kilitli kutunun kilidi açılır. Gizli paket seçilemez, bağlı kutu eşiyle gelir. |
| BOMB | Dokunma noktası etrafındaki karede her renkten kaynağı siler. Kenar en az 4 hücredir, büyük resimde uzun kenarın yaklaşık altıda birine çıkar (48 hücrede 8×8). Alan harita kenarında kırpılır. Silinen hücredeki anahtar yol beklemeden alınır. |
| COLOR REMOVE | Erişilemeyen bir kaynağa da dokunulabilir. Seçilen rengin tüm kaynaklarını, aktif ve gizli kutularını, hareket hâlindeki karakterlerini kaldırır. Silinen hücrelerdeki anahtarlar yol beklemeden alınır. |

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
- İlk açılışta dört temel jokerin her birinden 1 adet verilir. Sonrası şans makinesinden gelir. Gold süsleme ve hız paketleri içindir.
- Kaybeden oyuncu mevcut bölümü tekrar dener. Tamamlanan bölümler tekrar oynanamaz. Son bölümden sonra oyuncu yeni içerik güncellemesini bekler.
- Reklam ve uygulama içi satın alma yoktur.

### Oyuncu seviyesi

Oyuncu seviyesi bölüm numarasından bağımsızdır. XP yalnızca kazanınca verilir ve elle girilmez. Kutu sayısı (en çok 60) ile atölyenin ölçtüğü zorluktan hesaplanır: rastgele oyuncunun kaybetme yüzdesinin yarısı ve dikkatli oyuncunun kaybetme yüzdesinin iki katı eklenir. Ölçümü olmayan bölümde zorluk adının tipik değerleri kullanılır.

İlk seviye 60 XP ister, sonraki her seviye 35 XP fazlasını. Seviye atlayan oyuncu üç kalıcı geliştirmeden birini seçer. Geliştirmeler yalnızca makineyi güçlendirir: fazladan çevirme, altın resim şansı, hazır parça, hazır resimler, joker cebi, dördüncü seçenek, büyük sandık, hazır bal ve 6. seviyeden sonra dördüncü pencere. Bulmacanın zorluğu değişmez.

### Şans makinesi

Kazanılan her bölümden sonra makine çevrilir. Easy ve Normal 2, Hard 3, Extreme 4 çevirme verir. Makine gerçek parayla veya gold ile çalışmaz, çevirme satılmaz. Görünümü bal ve ahşaptır, kumarhane öğesi kullanılmaz.

**Tur** kazanılan 5 bölümdür. Kaybetmek turu bozmaz. Oyuncuya “tur” denmez, ekranda sandığa kaç bölüm kaldığı yazar.

1. Her çevirmede makinedeki resimlerden üçü çıkar. Resimler bal, gold veya joker verir ve birbirini etkiler.
2. Çevirmeler bitince üç resimden biri seçilir, seçilenden 2 tane makineye eklenir.
3. Turun 2. ve 4. bölümünde üç parçadan biri takılır. Parça makinenin bir kuralını değiştirir.
4. Turun 5. bölümünde bal iki kat sayılır, ardından sandık açılır. Hedef dolduysa 60 gold ve yarı ihtimalle özel süs, dolmadıysa 20 gold çıkar. Süs çıkmayan dolu sandıktan sonraki dolu sandık kesin süs verir.
5. Resimler ve parçalar sıfırlanır. Seviye, geliştirmeler, jokerler, gold ve süsler kalır.

Hedef 80 baldır. Dolan her turdan sonra 24 artar, dolmayan turdan sonra 24 azalır. Biten ilk yedi turun her biri seçeneklere yeni bir resim veya parça ekler.

**Anlatım** ilk açılışta kendiliğinden açılır: makinedeki resimler, sandık ve makineyi güçlendirme. Sonra soru işareti düğmesiyle açılır.

**Joker** aynı joker resminden ikisi birlikte çıkınca kazanılır. Üç çevirmede hiç joker çıkmazsa sıradaki kesin verir. Cepte yer yoksa 15 gold verilir.

**Sürprizler** — Kazancı üçe katlayan altın resim (%3, joker resmiyse tek başına 2 joker verir), beklenmedik bal yağmuru (%2) ve on gizli birleşim (ekranda “Üçlüler”). Bulunan birleşim deftere yazılır, ilk bulunuşunda 30 gold verir.

**Son şans** — Kilitlenen oyuncu bölüm başına bir kez makineyi çevirebilir. %40 ihtimalle o an işe yarayan bir joker çıkar ve oyun sürer.

Resim, parça ve geliştirmelerin tam listesi `src/core/luck/luck_items.gd`, sayılar `luck_state.gd` dosyasındadır. Sayıları değiştirince `tools/luck_balance.gd` benzetimini çalıştır. Hedef, bölüm başına yaklaşık 1 joker ve turlar ilerledikçe artmayan joker sayısıdır.

### Kullanılmayan eski fikirler

Enerji, ödüllü reklam, yetenek puanı, kalıcı ek slot ve süreli güçlendirmeler tasarımdan çıktı. Oyun ticari değildir. Ölçümde bir kalıcı slot, rastgele oyuncunun Dinazor’daki kazanma oranını %23’ten %60’a çıkardı.

### Taşıma kapasitesi

Çoklu taşıma prototipe alınmadı. Her karakter tek kaynak taşıdığı için kutu sayıları, jokerlerin eksilttiği miktarlar ve bölüm doğrulaması aynı birimi kullanır.

## 6. İleride değerlendirilecek fikirler

Bunlar temel kuralların parçası değildir. Gizli renkler, içinden sırayla kutu çıkan üreteçler, birlikte seçilen bağlı kutular, çift renkli kutular, geri alma veya takas jokerleri ve yeni jokerlerin ilerlemeyle açılması düşünülebilir.

