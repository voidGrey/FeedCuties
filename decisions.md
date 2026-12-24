# Teknik kararlar

## Bölüm indirme ve ilerleme

LevelDownloads sahneler arasında çalışır. 100’lük aralıkların 90. bölümünden itibaren sonraki aralığı da ister. Böylece menüden oyuna geçiş indirmeyi kesmez.
Sürüm ve içerik aynı dosyada saklanır. Yalnızca doğrulanmış JSON eski dosyanın yerini alır. Ağ kesintisi yerel bölümleri silmez.

## Bölüm yayını

Atölye doğrulanmış JSON’u her yüklemede yeni bir yola yazar. Katalog, dosya yüklenince beklenen sürümü kontrol ederek yolu değiştirir. Böylece yarım yükleme veya eski bir oturum güncel bölümü ezmez.
Oyuncular yalnızca yayındaki dosyaları okuyabilir. Sunucu yazma yetkisini doğrulanmış hesap ve yayıncı listesiyle sınırlar.

## Dikdörtgen mozaik ve kaynak yüzeyi

JSON ve FCMAP boyutlarını satır sayısı ve ortak satır genişliği belirler. Böylece eski kare kayıtlar geçerli kalır ve yeni görseller gereksiz boş satır ya da sütun taşımaz.
Oyun sahnesindeki ortak materyal ışığı hücre üzerinde hesaplar. Palet ve kutu eşleşmeleri görünümden bağımsız kalır.

## 001 — Headless testler için GUT

Godot 4.7.2 ile [GUT v9.6.1](https://github.com/bitwes/Gut/tree/v9.6.1/addons/gut) kullanıyoruz. Resmî addons/gut dizini lisansıyla projede tutulur. CLI çalışması için GUT editör eklentisini etkinleştirmek veya MCP sunucusu başlatmak gerekmez.

## 002 — Test verisi ve içe aktarma

Windows test süreci APPDATA ve LOCALAPPDATA için .godot/test-data kullanır. Oyuncu kayıtları ve editör ayarları testlerden ayrı kalır. Headless import sırasında --recovery-mode editör eklentilerini yüklemez. Test çalışırken proje ayarları korunur.

## 003 — Önce kurallar, sonra sunum

İlk kartlarda ızgara, seçim ve sonuç hesapları sahne ağacından bağımsız GDScript ile sınanır. Oyun ve ilerideki bölüm doğrulayıcı aynı kuralları kullanır. Görsel hareket ayrı ele alınır. Tasarım kurallarının kaynağı docs/GDD.md dosyasıdır.

## 004 — Bölüm sonucu ve devam seçenekleri

LevelOutcome sahadaki kaynakları ve taşınan yükleri ayrı değerlendirir. Böylece son kaynak yerden alındığında erken galibiyet verilmez. Joker envanteri kilitlenme kararını değiştirmez. Oyuncuya sunulan kurtarma seçenekleri sonuç hesabının dışında kalır.

## 005 — Kaynağa yaklaşma ve teslimat mesafeleri

GridPaths eşit maliyetli dört yönlü adımlarda en kısa mesafeyi genişlik öncelikli aramayla hesaplar. `distance` çıkıştan kaynağın erişilebilir en yakın komşusuna, `pit_distance` ise boşaldığı varsayılan kaynak hücresinden çukura kadar ölçülür. Böylece alma işlemiyle açılan yollar girdi ızgarası değişmeden sınanır.

## 006 — Oturum içinde taşıyıcı kimliği ve kutu sırası

LevelSession her yeni taşıyıcıya oturum boyunca artan bir kimlik verir. Böylece boşalan slota başka bir kutu geldiğinde eski bir teslimat bildirimi yeni taşıyıcıyı etkileyemez. Kutu önceliği slota giriş sırasına bağlıdır. Yeniden kullanılan slot sıranın sonuna eklenir.

## Kutu seçimi

Ana sahne çizdiği kutu bölgelerini dokunma ve fare için de kullanır. Böylece ekran boyutu değiştiğinde seçim alanları kutularla birlikte taşınır.
Seçimi LevelSession değerlendirir. Sahne slotu ve sütunları oturumdan çizdiği için ikinci bir oyun durumu tutmaz.

## Sabit bölümde taşıyıcı hareketi

Ana sahne tek sıralı bölümde taşıyıcıyı hücre çizimiyle aynı yerleşim hesabını kullanarak ilerletir.
Sahne varışları taşıyıcı kimliğiyle LevelSession’a bildirir. Böylece kaynak, slot ve sonuç kuralları kare hızından bağımsız kalır.

## Dikey yerleşim ve hareket
Tahta, slot ve kutular aynı yerleşimden çizilir. Hareketin uçları hücre veya slot üzerinden belirlenir.
Ekran boyutu değiştiğinde ilerleme oranı korunur, böylece taşıyıcı hedefinden kopmaz.

## Bölüm sonucu görünümü

Sahne yalnızca LevelSession.outcome değerini okur ve sonuçtan sonra kutu girdisini durdurur.
Böylece kazanma ve kilitlenme kuralları tek yerde kalır.

## Dört yönlü taşıyıcı rotaları

GridPaths en kısa rotayı hedef seçiminde kullanılan mesafelerden çıkarır.
Böylece sahne kaynağın erişilebilir komşusunda toplar ve boşalan hücreden çukura aynı kurallarla döner.

## Slot ve sütun görünümü

Sahne seçimleri sütun indeksiyle iletir, taşıyıcının başlangıcını slot indeksinden bulur.
Aynı renkteki kutuların sayaçları böylece birbirinden bağımsız kalır.

## Bölüm verileri ve oturum bağımsızlığı

LevelData her bölüm için aynı LevelSession kurucusuna ızgaranın ve kutuların bağımsız kopyalarını verir.
Böylece bir teslimat sonraki oyunun kaynaklarını veya sayaçlarını değiştirmez.

## Bölüm üretimi

Atölye bağımsız bir F6 sahnesidir. Oyun yalnızca sürümlü JSON verisini okur. Böylece Android kaynak paketine üretici girmez.
JSON bölümlerinde her kutunun bağımsız çıkış kapasitesi vardır. Böylece ilk kutu diğer kutuların birimlerini bekletemez. Hedef rezervasyonları tüm kutular için ortaktır.
Oyun ve atölye çıkış aralığını aynı `config/game_settings.tres` kaynağından okur.
Eski bölüm dosyalarındaki süre yok sayılır. Böylece hız ayarı tüm bölümlerde tek yerden değişir.
Çözüm araması seçimleri sırayla doğrular. Oynatıcı boş slotları paralel doldurduğunda kaynaklara varış sırası değişebilir.

## 027 · Süreli hızlandırma

İlerleme, gold ve süre aynı geçici dosyadan tek işlemle yayımlanır. Böylece bölüm ilerleyip ödül kaybolmaz. Ayar isteği öncesinde deneme zamanı ayrı kaydedilir. Hatalı yanıt günlük sınırı veya oyuncu bakiyesini değiştirmez.

## 029 · Özel blokların yerleşimi ve tanıtımı

Çalışma dosyası üretim ayarlarını ve sabit konumları saklar. Oynanabilir JSON yalnız kesinleşen kutu türlerini taşır. Böylece oyun açılışında dağıtım tekrarlanmaz.
İlk karşılaşma onayları cihazda ayrı tutulur. Atölye oturumu kendi belleğini kullandığı için önizleme oyuncunun anlatımını tüketmez.

### 032 · Yığın içeriğinin sırası

Yığın, bölüm sütunundaki ardışık normal kutuları kapsar. Böylece renk kapasitesi ve çözüm sırası değişmez.
BoxSlots her oturumda bu aralığı kendi kopyasında paketler. Son kutu çıktığında paketi kaldırır.

### 033 · Kilit ve anahtar

Anahtarın hücresi ve çift numarası kilitli kutuda tutulur. Böylece sütun ilerlediğinde eşleşme korunur ve ayrı bir anahtar listesi gerekmez.
LevelSession başlangıçta ve kaynak kaldırıldığında mevcut yol bilgisini kullanarak kayıp kararından önce kilitleri açar. Animasyon süreleri çözücüyü etkilemez.

### 034 · Çekiç ve tahta

Tahtalar ve çekiçler bölüm verisinde kutulardan ayrı listelerdir. Böylece kutu metni, renk dengesi ve sabit kutu konumları değişmez. Çekiçler yalnızca oyun sütunları kurulurken araya girer.
LevelSession darbeleri seçim anında işler. Sahne aynı olayları sırayla canlandırır, bu yüzden çözücü ve oyun aynı sonucu bulur.
Otomatik tahta, altındaki ilk kaynağın toplandığı hamleden önce kırılacak çekiçlerle eşleşir. Bulunan çözüm sırası geçerli kalır.

### 035 · Kaynak generatörü

Yenilenen kaynak kurallarda aynı anda yerine gelir. Hücre hiç boş kalmadığı için yol açılmaz ve erken galibiyet oluşmaz. Uçuş yalnızca sahnede canlandırılır.
Makineler kutular dağıtılmadan önce yerleştirilir. Ek kapasite böylece renk dengesine ve bulunan çözüme baştan girer.
Paralel önizlemede arıların varış sırası kayıttan farklı olabilir. Her kutu hücre başına kayıtlı sayıda kaynak alır, yenileme de kalan kayıtlı isteğe bakar. Aksi halde kapasite yanlış hücrede bitip çözümü kilitleyebilir.

### 036 · Çözümsüzlük kanıtı

Doğrulama, tek tek seçimle ulaşılan durumları özetleriyle bir kez dener. Bütün dallar kilitlenirse çözüm yoktur. Durum sınırı dolarsa sonuç kanıt sayılmaz ve ayrı bildirilir.
Arama aynı LevelSession kurallarını kullanır. Dallar oturumun kopyasıyla ilerler, böylece ikinci bir kural seti gerekmez.

### 037 · Özel kutular sekmesi

Sekme bölüm belgesinin kutularını doğrudan değiştirir ve engel nedenlerini SpecialBlockRules’tan alır. Böylece ikinci bir veri veya kural seti oluşmaz.
Görünen düzen doğrulanırken otomatikler yeniden dağıtılmaz. Aksi halde kullanıcının gördüğü düzenle çözülen düzen farklı olurdu. Geri alma, kutuların, çekiçlerin ve tür ayarlarının anlık görüntüsünü birlikte saklar.
Doğrulama belirlenimcidir, aynı sınırla yinelemek aynı sonucu verir. Bu yüzden sınıra takılan arama yinelendiğinde sınır büyür.

### Özel kutular ve harita nesneleri

Sütunlardaki kutular ile haritadaki nesneler ayrı sekmelerdedir, çünkü biri kutu seçer, diğeri hücre boyar.
Harita görünümü mozaiğin tuval sınıfını ve geri alma geçmişini paylaşır. Ayrı geçmişler, birindeki geri almanın diğerindeki işi silmesine yol açardı. Çekiçler iki sekmede de değiştiği için, değişince diğer sekmenin geçmişi temizlenir.

### 038 · Ek slot jokeri

Eklenen slot son slotun çıkış hücresini kullanır. Bu hücre her bölümde geçerlidir ve yoldaki taşıyıcıların rotası değişmez.
Fiyat ve toplam slot sınırı `config/game_settings.tres` içindedir. Slot kilitlenmeyi açamayacaksa satılmaz, böylece oyuncu boşa gold harcamaz.

### Atölye düzeni ve taslak

Tek sekme satırı bir bölümü hazırlama sırasını izler. editor.gd yalnızca akışı yönetir, paneller ona sinyalle bağlıdır ve birbirini tanımaz.
Taslak ayrı dosyaya yazılır, çünkü otomatik kayıt kullanıcının dosyasındaki son iyi hâli ezmemelidir. Kaydedilmemiş iş, çalışma verisinin özetiyle bulunur. Böylece değişikliği geri almak işareti de kaldırır.

### Bölüm sırası

Bölüm numarası oyuncunun ilerlemesidir, bu yüzden ayrı bir sıra alanı eklenmedi. `fc_reorder` kayıtları mevcut numaralar arasında tek işlemde taşır ve sürümleri denetler.
Sürüm kayda değil numaraya aittir. Numaranın bölümü değişince sürümü artar, eski oyun sürümleri de yeni dosyayı indirir.

### 039 · Zorluk hedefi ve ölçümü

Zorluk, ayar değerleriyle değil yapay oyuncuların kazanma oranıyla tanımlanır. Aynı ayarlar farklı görsellerde çok farklı zorluk verir. Üretici bu yüzden birkaç dizilimi oynatıp hedefe en yakın olanı seçer.
Oyuncular LevelSession kurallarını kullanır, ikinci bir kural seti yoktur. Her oyunun tohumu sabittir, sonuç çekirdek sayısına göre değişmez.
Kutu boyları sıra kurulmadan belirlenir. Erişilebilen kaynağa göre küçülen kutular sütunları uzatıyor ve bölümü kolaylaştırıyordu.

### Ortak görünüm ve albüm

Menü, oyunun ahşap ve krem görünümünü kullanır. Tema proje ayarına değil sahne köklerine bağlıdır, çünkü proje teması atölyenin arayüzünü de değiştirirdi.
Albüm ayrı kayıt tutmaz. Resimler cihazdaki tamamlanmış bölüm dosyalarından üretilir, böylece eski oyuncuların albümü de dolu açılır. Dosyası olmayan bölüm listelenmez.
Duraklatma ağacı durdurur. Sahne değişene kadar duraklı kalır, böylece kararma sırasında oyun ilerlemez.

### Oynanış tepkileri ve kutlama

Ses, müzik ve titreşim yalnızca Feedback üzerinden çalışır. Böylece sıklık sınırı ve ayarlar tek yerdedir, sahneler ses dosyası bilmez. Dosyalar kodla üretildiği için açık kaynak yayında lisans sorunu çıkmaz.
Kazanılan bölüm kutlamadan önce kaydedilir. Oyuncu kutlama sırasında çıksa da ödül ve ilerleme kaybolmaz.
Geri gelen resim tek doku ve gölgelendiriciyle çizilir. Binlerce hücreyi ayrı ayrı canlandırmak telefonda pahalı olurdu.
Gizli paketler sütunla kaymaz, yeni yerlerinde belirir. Yerinde kalan yığının arkasındaki kutular da kıpırdamaz.
Temel anlatım oyunu durdurmaz ve özel kutu anlatımlarından önce biter. İki anlatım aynı anda ekrana gelmez.

### Reyonlu mağaza ve süsleme odası

Mağaza bir giriş ekranı ve bölüm başına bir sayfadan oluşur. Mustafa üç taslak arasından bunu seçti. Yeni bir bölüm diğer sayfaları sıkıştırmaz.
Süs eşyaları `src/looks.gd` listesindedir, kayda yalnızca kimlikleri yazılır. Süsler kuralları ve kutu renklerini değiştirmez. Kutu görünümü iki katmandır: `art` bölümün rengine boyanır, `top` boyanmadan üstüne çizilir. Bütün birimlerin başı aynı noktadadır, böylece her şapka her birime uyar.
Koyu zeminler `dark` ile işaretlenir, doğrudan zemine yazılan başlıklar orada açık renge döner.
Orta hız paketi sunucudan, ek paketler `config/game_settings.tres` dosyasından gelir. Böylece `fc_economy` tablosu değişmeden yeni paket eklenebildi.

### Şans makinesi ve oyuncu seviyesi

Jokerin tek kaynağı makinedir, gold ile alınamaz. Böylece gold biriktiren oyuncu bölümleri kolaylaştıramaz. Seviye yalnızca makineyi güçlendirir, çünkü kalıcı slot ölçümde bulmacaları çok kolaylaştırdı.
Çevirmenin sonucu canlandırmadan önce hesaplanıp kaydedilir. Uygulama ortada kapansa da ödül kaybolmaz ve aynı çevirme yinelenemez. Bekleyen seçimler de kayıttadır.
Makineden önceki kayıtlar 3 hediye çevirmeyle açılır. Bölümleri bitmiş sayılır, XP’leri geriye dönük verilmez.
Kurallar `src/core/luck/` içinde sahnesizdir, benzetim ve oyun aynı kodu kullanır. Resim, parça ve birleşim kimlikleri kayda yazıldığı için değiştirilmez.

### Jokerler

Her joker renk dengesini korur: silinen kaynağın karşılığı olan birim aynı anda düşer. Aksi hâlde artan kutular slotları kilitlerdi. Joker, geçerli hedef seçilince ve kayıt başarılı olunca harcanır.
Bomba alanı resimle büyür. 48 hücrelik resimlerde 4×4 bomba kilitlenmeyi rastgele hedefle %2–28 açabildi, 8×8 %12–75.
Jokerler önce gold ile satılıyordu. Satış, şans makinesi gelince kalktı.
Kilide veya anahtarına kullanılan joker kilidi açar. Aksi hâlde oyuncu jokerini harcar ama kilit yerinde kalırdı.

### Sütunların dengesi ve ortalanması

Tuzak payı önceden sütun boyuna bakmıyordu, kutuların çoğu tek sütunda toplanıyordu. Dengeli dağılım bölümü biraz kolaylaştırır, çünkü biten sütun oyuncunun seçeneklerini azaltıyordu.
Sütun ve slotların yeri paylarla hesaplanır. Oturumdaki sıra numaraları değişmez, yalnızca ekrandaki yer kapanır.

## 040 · Çözüm araması

LevelSession.branch açık yolları ve erişilebilir kaynakları bağımsız kopyalar. Böylece her hamlede aynı yolları yeniden taramadan dalları ayrı tutar.
Varış denemeleri ayrı oturumlarda çalışır. Deneme numarasından türetilen tohumlar, işlemci sayısı değiştiğinde de aynı varış sıralarını sağlar.

## Özel türlerin zorluk hazır ayarı

Hazır ayarın doldurduğu tür ayarları `auto` alanı taşır, değeri kullanıcının önceki toplam sınırıdır. Böylece sonraki üretim yalnızca kendi yazdıklarını yeniler, elle verilen yüzde ve yerleşimlere dokunmaz.
Miktarlar başlangıç değeridir. Asıl ölçü kazanma oranı olduğu için üretim bunları tuzak payı gibi hedefe doğru kaydırır.

- Kayıt yedeği iki yoldan korunur: Android otomatik yedeği (`user_data_backup/allow`) ve oyuncunun seçtiği JSON dosyası. Uygulama, kaldırılıp yeniden kurulunca ortak depolamadaki kendi dosyasını izinsiz okuyamadığı için geri yükleme dosya seçiciyle elle yapılır. Dosya imzasızdır, oyuncu değiştirebilir; gold parayla satılmaya başlarsa bu karar yeniden ele alınır.
