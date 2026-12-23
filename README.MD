# FeedCuties

FeedCuties, Android için geliştirilen dikey ekranlı bir mobil bulmaca oyunu prototipidir. Oyuncu, sütunlardaki kutuları sınırlı sayıdaki slota yerleştirir. Kutulardaki sevimli taşıyıcılar kendi renklerindeki kaynakları toplayıp ortak çukura götürür. Amaç, yeni yollar açacak kutuları slotlar kilitlenmeden seçmektir.

## Proje durumu

Ana menü, cihazda kayıtlı sıradaki bölümü açar. İlk bölüm indirilemezse “Renkli kavşak” alıştırması oynanabilir. Alıştırma ilerlemeyi değiştirmez. Kutulara dokunarak veya fareyle tıklayarak kutuyu slota alabilir, taşıyıcıların kaynakları çukura götürmesini izleyebilirsiniz. Bölümde iki slot, üç kutu sütunu ve iki derinlikte kırmızı kutular bulunur. Tahta dikdörtgen ve birden fazla satırlı olabilir. Kaynağa ulaşınca kaynak kaybolur; teslimat tamamlanınca slot açılır. Sütun seçimi, hücre hücre hareket, slot yönetimi, yol bulma, hedef ayırma ve bölüm sonucu kuralları GUT testleriyle doğrulanıyor. Bölümler [atölyeden](tools/map_generator/README.md) yayımlanır.

Kutular her sütunda ayrı kartlar halinde dikey sıralanır. Arkadaki küçük kartlar kendi renk ve adetlerini gösterir; yalnızca tepedeki kart dokunmayla seçilebilir. Slotlarda renk işareti ve kısa adet sayacı, dar telefonlarda da taşmadan gösterilir.

Alıştırmanın çözümü için 1 → 1 → 2 → 3 sırasını seçin; her teslimattan sonra sonraki kutuyu seçin. 2 → 3 sırası mavi kaynaklara giden yolu açmadan önce kırmızı kaynakları geride bırakır ve kilitlenir. Numaralar soldan sağa kutu sütunlarını gösterir.

Kazanınca tamamlanan resim geri gelir, ardından kazanılan gold ile **Devam et** ve **Menüye dön** seçenekleri açılır. Kutlama ekrana dokunarak geçilir. İlk bölüm temel kuralları üç kısa adımda anlatır.

## Ses ve müzik

Bütün sesler ve müzik [make_audio.py](tools/audio/make_audio.py) ile kodla üretilir, hazır kayıt içermez. Betiği değiştirince `python tools/audio/make_audio.py` ile dosyaları yenileyin. Python, numpy ve ffmpeg gerekir. Ses, müzik ve titreşim ayarlardan kapatılabilir.

## İndirme ve çevrimdışı oyun

Menü açılınca oyun mevcut 100’lük aralığın kalan bölüm numaralarını Supabase üzerinden kontrol eder. Örneğin 90. bölümde 101–200, 190. bölümde 201–300 aralığını da arka planda indirir. Daha önce kaydedilmiş aynı sürümleri tekrar indirmez. İndirme kesilirse tamamlanan dosyalar korunur. Yarım kalan JSON dosyası sonraki denemede baştan alınır.

Kazanılan bölümden sonra sıradaki numara, gold, hızlandırma süresi, jokerler ve süsler cihazdaki `user://published/progress` dosyasına birlikte yazılır. Yeni oyuncu 100 gold ile başlar. Eski kayıtlar bölüm numarasını korur. **Devam et** sıradaki bölümü açar. Bölüm henüz yoksa menüye dönülür. **Yeni bölüm ara** veya **Yeniden dene** ile katalog tekrar kontrol edilir. Yayın sırası 1’den başlamalı ve kesintisiz olmalıdır.

Mağaza üç bölümdür: jokerler, hızlandırma ve süsleme odası. 50 gold karşılığında 600 saniye hız, mağazadan veya süresi bitmiş hız düğmesinden alınabilir. 5 ve 30 dakikalık paketler yalnız mağazadadır. Süsleme odasında birim, şapka, zemin, kutu görünümü ve kutlama gold ile alınır. Son kutu seçildiğinde 3× ücretsiz olur. Alt şeritteki ve kilitlenme penceresindeki dört joker gold ile alınır: ek slot 60, kutu seçme 30, bomba 50, renk silici 90. Yeni oyuncu her birinden 1 tane ile başlar. Toplam 7 slota ulaşınca ek slot kapanır. [Ekonomi migration’ı](supabase/migrations/202612220002_fc_economy.sql) uygulandığında oyun menü açılışında en fazla 24 saatte bir güncel paketi ve ödülleri okur. Bağlantı yoksa son geçerli ayarları veya gömülü değerleri kullanır. Oyuncu bakiyesi sunucuya gönderilmez.

## Menüler

Ana menü sıradaki bölümün resmini gösterir. **Albüm** tamamlanan ve cihazda duran resimleri sergiler, resme dokununca büyür. Oyunda sol üstteki düğme veya telefonun geri tuşu oyunu duraklatır. Duraklatma penceresinden devam edilir, bölüm yeniden başlatılır, ses ve titreşim değiştirilir veya menüye dönülür. Yarım kalan bölüm kaydedilmez.

## Gereksinimler

- Godot 4.7
- Git
- Testler için PowerShell 7 (`pwsh`)

Projeyi klonladıktan sonra Godot proje yöneticisinden `project.godot` dosyasını içe aktarın. Projeyi çalıştırınca dikey ana sahnede Renkli kavşak bölümünün çukuru, çıkış yolları, kaynakları ve iki bekleme slotu görünür. 360×640 ve 360×800 ekranlarda üst bilgi, tahta, taşıyıcı geçişi, slot, kutular ve alt şerit bu sırayı korur; ek dikey alan tahtaya ayrılır. Taşıyıcılar dikdörtgen tahtada dört yönlü en kısa rotayı hücre hücre izler; pencere boyutu değişirse mevcut adım yeni hücre yerleşimine uyarlanır. Kutuyu slota taşımak için renkli kutuya dokunun veya tıklayın. Bölüm tamamlandığında tahta üzerinde “Kazandın” veya “Kilitlendin” sonucu görünür; sonuçtan sonra kutu seçimi oturumu değiştirmez.

## Testleri çalıştırma

İlk içe aktarma ve tüm GUT testleri için proje kökünde şu komutu çalıştırın.

```powershell
pwsh -NoProfile -File tools/test.ps1 -Import
```

Ara kontrollerde tek dosya seçebilirsiniz. Özet yerine tüm çıktıyı görmek için `-Detailed` ekleyin.

```powershell
pwsh -NoProfile -File tools/test.ps1 -TestFile tests/integration/test_main.gd
```

Godot PATH üzerinde yoksa çalıştırılabilir dosyanın yolunu belirtin.

```powershell
pwsh -NoProfile -File tools/test.ps1 -Import -Godot 'C:\Godot\Godot.exe'
```

## Belgeler

- [Oyun tasarım belgesi](docs/GDD.md)
- [Dosya haritası](MAP.md)
- [Görev planı](docs/PLAN.md)
- [Aktif kartlar](docs/tasks/)
- [Tamamlanan görevler](docs/COMPLETED.md)
- [Godot proje ayarları](project.godot)
- [Test çalıştırıcısı](tools/test.ps1)

Kutular bölümlerdeki sütun ve slot dizilerine göre yerleşir. Sütunlarda üst kutu ve küçük arka kutular görünür; seçim her zaman yalnız üst kutuyu alır. Taşıyıcı başlangıçları kendi slotuna bağlıdır, böylece farklı boyuttaki ekranlarda hareket yeniden yerleşirken doğru slotu izler.
