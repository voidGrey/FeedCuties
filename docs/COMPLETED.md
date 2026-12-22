# Tamamlanan görevler

Geçmiş bir kararın kapsamını veya testlerini ararken ilgili kart numarasına git. Güncel işler [planda](PLAN.md) yer alır.

Godot bağlantı kontrolü, GUT ve headless test komutu tamamlandı.

| Kart | Çıktı | Kabul | İnceleme |
|---|---|---|---|
| [001](#001) | Kazanma, devam ve kilitlenme kararı | Kabul edildi · 6/6 test geçti | Yerel inceleme |
| [002](#002) | Dört yönlü erişim ve teslimat yolu | Kabul edildi · 9/9 test geçti | [#1](https://github.com/voidGrey/FeedCuties/pull/1) |
| [003](#003) | Sütun seçimi ve aktif slotların yaşam döngüsü | Kabul edildi · 6/6 test geçti | [#5](https://github.com/voidGrey/FeedCuties/pull/5) |
| [004](#004) | Hedef ayırma ve ortak aktif karakter sınırı | Kabul edildi · 9/9 test geçti | [#7](https://github.com/voidGrey/FeedCuties/pull/7) |
| [005](#005) | Ayrılan kaynağı toplama | Kabul edildi · 7/7 test geçti | [#9](https://github.com/voidGrey/FeedCuties/pull/9) |
| [006](#006) | Yük teslimi ve taşıyıcıyı kaldırma | Kabul edildi · 4/4 test geçti | [#10](https://github.com/voidGrey/FeedCuties/pull/10) |
| [007](#007) | Seçim, toplama ve teslimattan sonra hedef atama | Kabul edildi · 5/5 test geçti | [#11](https://github.com/voidGrey/FeedCuties/pull/11) |
| [008](#008) | Güncel bölüm durumundan sonuç belirleme | Kabul edildi · 5/5 test geçti | [#12](https://github.com/voidGrey/FeedCuties/pull/12) |
| [009](#009) | Sabit bölümde jokersiz kazanma ve kilitlenme testi | Kabul edildi · 2/2 test geçti | [#14](https://github.com/voidGrey/FeedCuties/pull/14) |
| [010](#010) | Proje README dosyası | Kabul edildi | [#8](https://github.com/voidGrey/FeedCuties/pull/8) |
| [011](#011) | 009’daki sabit bölümün dikey başlangıç sahnesi | Kabul edildi · 2/2 test geçti | [#16](https://github.com/voidGrey/FeedCuties/pull/16) |
| [012](#012) | Dokunarak kutuyu boş slota taşı | Kabul edildi · 58/58 test geçti | [#18](https://github.com/voidGrey/FeedCuties/pull/18) |
| [013](#013) | Sabit bölümde taşıyıcıyı kaynağa ve çukura götür | Kabul edildi · 60/60 test geçti | [#19](https://github.com/voidGrey/FeedCuties/pull/19) |
| [015](#015) | Dikey oyun ekranının yerleşimini kur | Kabul edildi · 64/64 test geçti | [#21](https://github.com/voidGrey/FeedCuties/pull/21) |
| [014](#014) | Sabit bölümün sonucunu göster | Kabul edildi · 65/65 test geçti | [#22](https://github.com/voidGrey/FeedCuties/pull/22) |
| [016](#016) | Çok satırlı tahtada taşıyıcıları yürüt | Kabul edildi · 69/69 test geçti | [#23](https://github.com/voidGrey/FeedCuties/pull/23) |
| [017](#017) | Birden fazla slot ve kutu sütununu göster | Kabul edildi · 71/71 test geçti | [#24](https://github.com/voidGrey/FeedCuties/pull/24) |
| [018](#018) | Çok satırlı örnek bölümü oynanabilir hale getir | Kabul edildi · 74/74 test geçti | [#25](https://github.com/voidGrey/FeedCuties/pull/25) |
| [025](#025) | Kaynak mozaiği ve bölüm atölyesi | Kabul edildi · 103/103 test geçti | [#30](https://github.com/voidGrey/FeedCuties/pull/30) |
| [029](#029) | Özel blok verisi, atölye ve ilk karşılaşma | Kabul edildi · 127/127 test geçti | [#34](https://github.com/voidGrey/FeedCuties/pull/34) |

## 001

### Bölüm sonucunu belirle

**Hedef** — Verilen anlık durumdan devam, galibiyet veya kayıp kararı üret. Sahne veya taşıyıcı kodu yazma.

**Oku** — docs/GDD.md §1, özellikle “Sonuç kontrolü”.

**Değiştir** — src/core/level_outcome.gd ve tests/unit/test_level_outcome.gd (yeni).

**Kabul** — Sahada kaynak ve taşınan yük kalmayınca kazanılır. Taşıma, hedefe gidiş veya yeni hedef atama olanağı varken oyun sürer. Aktif karakter sınırı kayıp sayılmaz. İşlemler durmuş ve kaynak kalmışsa yalnızca boş slot **ve** seçilebilir kutu birlikte varsa oyun sürer. Joker varlığı sonucu değiştirmez.

**Testler** — Son yük yolda, son teslimat, jokerle son kaynağın silinmesi, dolu slotta çalışan kutu, hedef atanabilir bekleyen kutu ve durmuş oyunda boş slot × seçilebilir kutunun dört birleşimi. GUT özetini bildir.

## 002

### Erişilebilir kaynakları bul

**Hedef** — Verilen ızgara, kutu çıkışı, renk ve çukur için uygun kaynakları ve yürüme mesafelerini hesapla.

**Oku** — docs/GDD.md §2.

**Değiştir** — src/core/grid_paths.gd ve tests/unit/test_grid_paths.gd (yeni).

**Kabul** — Yalnızca dört yönde boş hücrelerden yürü. Kendi rengindeki hedefin komşusuna ulaş ve hedef alındıktan sonra çukura yol olduğunu doğrula. Gidişte en kısa adım sayısını kullan. Eşitlikte üst, ardından sol öncelikli. Girdi ızgarasını değiştirme.

**Testler** — Kapalı merkez, yalnızca çapraz açıklık, dönüşlü yol, yanlış renk, hedef alınca açılan dönüş yolu, ulaşılamayan çukur ve eşit mesafe. GUT özetini bildir.

## 003

### Sütunlardan aktif slotlara geçiş

**Hedef** — Verilen kutu sütunlarını ve slot sayısını yöneten sahneden bağımsız bir model ekle. Jokerleri ve animasyonu kapsam dışında tut.

**Oku** — docs/GDD.md §1 ve §3’ün renk dengesi kuralları.

**Değiştir** — src/core/box_slots.gd ve tests/unit/test_box_slots.gd (yeni).

**Kabul** — Seçilen sütunun yalnızca tepesini ilk boş slota taşı. Aynı renkli kutular bağımsız çalışır. Geçersiz seçim durumu değiştirmez. Hedef bekleyen kutu yerinde kalır. Normal akışta slot ancak kutunun son teslimatıyla boşalır.

**Testler** — Sütunun ilerlemesi, boş sütun, dolu slotlar, aynı renkli iki kutu, kısmi ve son teslimat, boşalan ilk slotun yeniden kullanılması. GUT özetini bildir.

## 004

### Hedef ayırma ve ortak aktif karakter sınırı

**Hedef** — Aktif kutulardan çıkacak taşıyıcılar için bir turda yeni hedefleri belirle. Hareket, toplama ve teslimat kapsam dışı.

**Oku** — docs/GDD.md §1–3, decisions.md §005, src/core/grid_paths.gd ve src/core/box_slots.gd.

**Değiştir** — src/core/target_assignment.gd ve tests/unit/test_target_assignment.gd (yeni).

**Kabul** — Izgara, çukur, slota giriş sırasındaki aktif kutular ve çıkış hücreleri, mevcut taşıyıcılar ve ortak sınır verildiğinde yeni slot ve kaynak eşleşmelerini döndür. Her kutu için GridPaths sırasındaki en yakın uygun kaynakları seç. Önceden ayrılmış veya bu turda seçilmiş bir kaynağı tekrar atama. Hedef bulamayan kutuyu atlayıp diğerlerine devam et. Yük taşıyanlar dahil mevcut taşıyıcıları hem ortak sınırdan hem kendi kutularının kalan sayısından düşerek yeni atama kapasitesini hesapla. Girdileri değiştirme.

**Testler** — Aynı renkli iki kutuda daha yüksek slot indeksine önce giren kutunun önceliği, tek hedef için yarış, erişemeyen ilk kutu, mevcut rezervasyon, farklı renklerin ortak sınırı, teslimat yolundaki taşıyıcı, dolu sınır ve girdi bütünlüğü.

## 005

### Ayrılan kaynağı toplama

**Hedef** — Toplama noktasına varış bildirildiğinde taşıyıcıya tek yük ver. Hareketi simüle etme.

**Oku** — docs/GDD.md §2–3, decisions.md §005, src/core/target_assignment.gd ve src/core/grid_paths.gd.

**Değiştir** — src/core/carriers.gd ve tests/unit/test_carriers.gd (yeni).

**Kabul** — 004 eşleşmesinden oluşturulan taşıyıcı, yalnızca kendi ayırdığı aynı renkli kaynağı alır. Hücre hemen boşalır, rezervasyon kalkar. Taşıyıcı slotuyla ilişkisini korur ve yüklü olarak aktif kalır. Kutunun kalan sayısı değişmez. Geçersiz veya tekrarlanan toplama durumu değiştirmez.

**Testler** — Toplamayla arka kaynağa yol açılması, başka taşıyıcının rezervasyonunun korunması, kayıp veya yanlış renkli hedef ve aynı bildirimin tekrarı.

## 006

### Çukura teslimat

**Hedef** — Çukura varış bildirildiğinde tek taşıyıcının teslimatını tamamla.

**Oku** — docs/GDD.md §1–2, src/core/carriers.gd ve src/core/box_slots.gd.

**Değiştir** — src/core/carriers.gd ve tests/unit/test_carriers.gd.

**Kabul** — Yüklü taşıyıcının kendi slotuna BoxSlots.deliver ile bir teslimat işle. Başarıda taşıyıcı ve yükü kalkar, ortak sınırda bir yer açılır. Slot yalnızca son teslimatta boşalır. Başarısız teslimat hiçbir durumu değiştirmez.

**Testler** — Aynı kutudan iki yükün ters sırada teslimi, yüksüz taşıyıcı, geçersiz slot ve slot yeniden kullanıldıktan sonra eski teslimatın tekrarı.

## 007

### Bölüm boyunca hedefleri yeniden ata

**Hedef** — Sütun seçimi ve taşıyıcı olaylarını sahnesiz tek bir bölüm oturumunda birleştir.

**Oku** — docs/GDD.md §1–2, src/core/box_slots.gd, src/core/target_assignment.gd ve src/core/carriers.gd.

**Değiştir** — src/core/level_session.gd ve tests/unit/test_level_session.gd (yeni).

**Kabul** — Her başarılı seçim, toplama ve teslimattan sonra tüm aktif kutuları slota giriş sırasıyla 004’e ver. Yeni eşleşmelerden taşıyıcı oluştur. Mevcut rezervasyonları ve ortak sınırı koru. Taşıyıcılar çalışırken boş slota seçim yapılabilsin. Geçersiz işlem yeni atama başlatmaz.

**Testler** — Toplamada açılan yoldan bekleyen kutunun çıkışı, dolu sınırda teslimata kadar bekleme, yeniden kullanılan düşük indeksli slotun en son değerlendirilmesi ve dolu slota seçim.

## 008

### Bölüm sonucunu güncelle

**Hedef** — Oturumun güncel sonucunu LevelOutcome.determine ile hesapla.

**Oku** — docs/GDD.md §1, decisions.md §004, src/core/level_outcome.gd ve src/core/level_session.gd.

**Değiştir** — src/core/level_session.gd ve tests/unit/test_level_session.gd.

**Kabul** — Başlangıçta ve her başarılı işlemden sonra hedef ataması tamamlanınca sonucu bildir. Kaynakları, yüklü ve aktif taşıyıcıları, atama ve seçim imkânını oturumdan türet. Son kaynağın alınmasıyla teslimi arasında CONTINUE, son teslimatta WIN ver. Kaynak varken işlem, atama ve seçim kalmadığında LOSS ver.

**Testler** — İlk seçim öncesi, son yük yoldayken ve teslimden sonra, bekleyen kutuyla boş slota seçim mümkünken, dolu slotlarla kilitlenme ve boş slota rağmen tükenmiş sütunlar.

## 009

### Sabit bölümü baştan sona doğrula

**Hedef** — Aynı dengeli bölümde iki seçim sırasının sonucunu jokersiz ve sahnesiz sınamak.

**Oku** — docs/GDD.md §1–4, src/core/level_session.gd ve tests/unit/test_level_session.gd.

**Değiştir** — tests/integration/test_fixed_level.gd (yeni).

**Kabul** — Tek satırda soldan sağa çukur, boş çıkış, kırmızı ve mavi kaynak kullan. Tek slot, bir taşıyıcı sınırı ve ayrı sütunlarda birer kişilik kırmızı ve mavi kutu ver. Her denemeyi temiz oturumla başlat. Yalnızca sütun seçimi ve atanan taşıyıcıların varış bildirimleriyle ilerle.

**Testler** — Kırmızı önce seçilirse ilk teslimatta slot açılır. Maviyi seçip toplayınca CONTINUE, teslim edince WIN bekle. Mavi önce seçilirse kırmızı yolu kapatır, taşıyıcı çıkmaz ve iki kaynak da yerindeyken LOSS oluşur.

## 010

### Proje README dosyası

**Hedef** Yeni gelen biri oyunun amacını, mevcut durumu ve ilk testi anlayabilsin.

**Oku** docs/GDD.md oyun döngüsü, MAP.md, project.godot ve tools/test.ps1.

**Değiştir** Kökte README.MD.

**Kabul** Türkçe tanıtım, kurulum, test komutu ve çalışan belge bağlantıları yer alır. Planlanan özellikler mevcutmuş gibi sunulmaz.

**Testler** İlk içe aktarmayla testleri çalıştır. Bağlantıları ve oynanabilir sahne durumunu doğrula.

## 011

### Sabit bölümü dikey ana sahnede göster

**Hedef** — 009’daki bölümün başlangıç durumunu dikey ekranda göster. Dokunma, hareket ve sonuç ekranı sonraki kartlarda ele alınacak.

**Oku** — docs/GDD.md §1–4, tests/integration/test_fixed_level.gd, src/core/level_session.gd ve project.godot.

**Değiştir** — project.godot, scenes/main.tscn, src/main.gd, tests/integration/test_main.gd ve README.MD içindeki ana sahne bilgisi.

**Kabul** — Proje açıldığında yeni bir LevelSession üzerinden soldan sağa çukur, boş çıkış, kırmızı ve mavi kaynak göster. Tek boş slot ve ayrı sütunlardaki birer kişilik kırmızı ve mavi kutular ayırt edilsin. Renkleri metinle de belirt. Oyun kurallarını sahnede tekrar yazma.

**Testler** — GUT ile ana sahneyi yükle, başlangıçtaki hücreleri, slotu ve kutuları doğrula. 360×640 ve 360×800 dikey görünümlerde öğelerin kırpılmadığını ve üst üste binmediğini kontrol et.

## 012

### Dokunarak kutuyu boş slota taşı

**Hedef** — 011’deki sabit bölümde oyuncunun ilk kutu seçimini sahneye yansıt. Taşıyıcı hareketi ve sonuç ekranı sonraki kartlarda ele alınacak.

**Oku** — docs/GDD.md §1, src/core/level_session.gd, tests/integration/test_fixed_level.gd, src/main.gd ve tests/integration/test_main.gd.

**Değiştir** — src/main.gd, gerekirse scenes/main.tscn, tests/integration/test_main.gd ve README.MD içindeki etkileşim bilgisi.

**Kabul** — Kutuya dokununca veya fareyle tıklayınca ilgili sütunu LevelSession.select_column ile seç. Kabul edilen kutunun rengini, adını ve kalan sayısını slotta göster. Boşalan sütun yerini korusun. Diğer kutu yerinde kalsın. Kutu dışına, boş sütuna veya slot doluyken diğer kutuya dokunmak durumu değiştirmesin. Seçim ve sonuç kurallarını sahnede tekrarlama.

**Testler** — GUT ile 360×640 ve 360×800 boyutlarında sahneye giriş olayı gönder. Yeni oturumlarda kırmızı ve mavi ilk seçimi ayrı ayrı dene. Slotu, boşalan sütunu ve kalan kutuyu ekrandaki karşılıklarıyla doğrula. Kutu dışı dokunuşu, boş sütunu ve dolu slota ikinci seçimi sına.

## 013

### Sabit bölümde taşıyıcıyı kaynağa ve çukura götür

**Hedef** — 012’deki seçimden sonra taşıyıcı hareketini göster ve teslimatla slotu yeniden kullanılabilir hale getir. Sonuç ekranı ve genel amaçlı rota üretimi kapsam dışı.

**Oku** — MAP.md içindeki ana sahne ve LevelSession satırları, docs/GDD.md §2, src/main.gd, src/core/level_session.gd, tests/integration/test_fixed_level.gd ve tests/integration/test_main.gd.

**Değiştir** — src/main.gd içinde hareketi ve çizimi, tests/integration/test_main.gd içinde sahne akışını, README.MD içinde oynanış bilgisini güncelle.

**Tasarım** — Sahne tek sıradaki hücrelerin konumlarını mevcut yerleşimden alır. LevelSession tarafından atanan taşıyıcının kimliğini, çıkışını, hedefini ve çukuru kullanır. Toplama ve teslimatı oturuma bildirir. Hedef seçimini, slotu veya sonucu kendisi yönetmez.

**Kabul** — Taşıyıcı kutudan çıkışa, oradan kaynağın komşusuna ilerler. Toplama anında kaynak kaybolur. Yük çukura ulaştığında taşıyıcı kaybolur ve slot boşalır. Kırmızıdan sonra mavi seçilebilsin. Önce mavi seçilirse taşıyıcı çıkmasın.

**Testler** — GUT ile sahnede hareketi gerçek zaman beklemeden ilerlet. Kırmızı ve ardından mavi için toplama öncesini, yükle dönüşü, teslimatı ve son oturum sonucunu doğrula. Teslimattan sonra geçen ek süre durumu değiştirmesin. Yeni oturumda önce mavi seçilince kaynaklar ve dolu slot korunsun.

## 015

### Dikey oyun ekranının yerleşimini kur

**Hedef** — 013’teki oynanışı [referanstaki](references/README.md) dikey düzene taşı. Mevcut tek sıra, tek slot ve iki kutuyla çalış. Sonuç mesajı, yeni oyun işlevleri ve final grafikler kapsam dışı.

**Oku** — MAP.md ana sahne satırları, docs/GDD.md §1–2, decisions.md içindeki kutu seçimi ve sabit bölüm hareketi, scenes/main.tscn, src/main.gd, tests/integration/test_main.gd.

**Değiştir** — scenes/main.tscn ve src/main.gd içinde yerleşim, çizim ve girdi alanlarını, tests/integration/test_main.gd içinde görünüm testlerini ve README.MD içindeki ekran tarifini güncelle.

**Tasarım** — Control ve uygun Godot kapsayıcılarıyla üst bilgi, tahta, geçiş alanı, slot sırası, kutu sütunları ve alt şeridi düzenle. Hücreleri tahta içinde ortala. Çizim, dokunma ve hareket aynı yerleşimden konum alsın. Oturum ve kurallar değişmesin.

**Kabul** — Tahta en büyük alanı kaplar. Slot, kutular ve sayaçlar birbirini örtmez. Çukur mevcut hücresinde kalır. Taşıyıcı kutudan çıkarken görünür ve boyut değişiminde hedefinden kopmaz. Alt şerit kutu seçimi tetiklemez.

**Testler** — GUT ile 360×640 ve 360×800’de alan sırasını, sınırları ve kare hücreleri doğrula. Dokunma ve fareyle seçim, kutu dışına dokunma, hareket sırasında yeniden boyutlandırma, kırmızı ardından mavi teslimatı ve önce mavi kilitlenmesi geçsin. İki boyutta görünümü referansla karşılaştır.

## 014

### Sabit bölümün sonucunu göster

**Hedef** — 015’in [mobil yerleşiminde](references/README.md) sabit bölüm bittiğinde oyuncuya kazandığını veya kilitlendiğini göster. Yeniden başlatma, joker ve devam işlemleri kapsam dışı.

**Oku** — MAP.md içindeki ana sahne ve LevelSession satırları, docs/GDD.md §1, decisions.md 004, scenes/main.tscn, src/main.gd, src/core/level_session.gd, src/core/level_outcome.gd ve tests/integration/test_main.gd.

**Değiştir** — scenes/main.tscn ve src/main.gd içinde sonuç görünümünü, tests/integration/test_main.gd içinde sahne testlerini ve README.MD içinde oynanış bilgisini güncelle.

**Tasarım** — Ana sahne LevelSession.outcome değerini tahta üzerinde Türkçe bir mesajla gösterir. Mesaj tahtayı veya dokunma alanlarını kaydırmaz. Oyun kuralları ve sonuç kararı oturumda kalır. Görünüm hem seçim hem teslimat sonrasında güncellenir.

**Kabul** — CONTINUE sırasında sonuç görünmez. Kırmızıdan sonra mavi yük çukura ulaşınca “Kazandın”, ilk seçim mavi olduğunda “Kilitlendin” görünür. Sonuç 360×640 ve 360×800 ekranlarda okunur ve yeni kutu seçimi oturumu değiştirmez.

**Testler** — GUT ile iki ekran boyutunda başlangıcı ve iki seçim sırasını dene. Son yük taşınırken sonuç gösterilmediğini, teslimatta doğru metnin göründüğünü ve sonuç alanının ekrana sığdığını doğrula. Kilitlenmeden sonra kırmızıya dokunulduğunda sonuç ve kutular korunsun.

## 016

### Çok satırlı tahtada taşıyıcıları yürüt

**Hedef** — 014 sonrasında [tahta alanında](references/README.md) birden fazla satırı göster. Taşıyıcı atanan kaynağa ve çukura engelleri dolaşarak ulaşsın. Bu kartta çok satırlı örneği test verisiyle çalıştır.

**Oku** — MAP.md içindeki GridPaths, TargetAssignment, LevelSession ve ana sahne satırları, docs/GDD.md §2, decisions.md 005–006, ilgili src/core dosyaları ve tests/unit/test_grid_paths.gd, tests/integration/test_main.gd.

**Değiştir** — src/core/grid_paths.gd içinde rota adımlarını üret, src/main.gd içinde hücre yerleşimi ve hareketi güncelle. İlgili iki test dosyasını ve hareket açıklamasını güncelle.

**Tasarım** — GridPaths mevcut dört yönlü aramadan atanan hedef için sıralı hücreleri çıkarsın. LevelSession hedef ve teslimat kararlarını korur. Sahne çıkıştan erişilebilir komşuya ilerler, toplamayı bildirir ve boşalan kaynak hücresinden çukura döner. Tek sıra için ayrı hareket kodu kalmasın.

**Kabul** — Dikdörtgen tahta kırpılmaz. Yürüyüşte çapraz adım, engel veya dolu kaynak üzerinden geçiş olmaz. Mesafe ve hedef önceliği değişmez. Son yük teslim edilene kadar sonuç görünmez.

**Testler** — GUT ile dönüş gerektiren engelli bir tahta, çıkışa bitişik kaynak ve erişilemeyen hedefi sına. Rota uzunluklarını mevcut mesafelerle karşılaştır. Sahnede süreyi elle ilerletip iki eksendeki ara konumları, toplama ve teslimatı doğrula. 009’un tek satırlı çözümü ve kilitlenmesi korunsun.

## 017

### Birden fazla slot ve kutu sütununu göster

**Hedef** — 016’nın [mobil ekranında](references/README.md) bölümdeki slotları ve kutu sütunlarını göster. Oyuncu ilk teslimatı beklemeden başka bir boş slota kutu alabilsin.

**Oku** — MAP.md ana sahne, BoxSlots ve LevelSession satırları, docs/GDD.md §1–2, decisions.md 006, src/main.gd, src/core/box_slots.gd, src/core/level_session.gd, tests/unit/test_box_slots.gd ve tests/integration/test_main.gd.

**Değiştir** — scenes/main.tscn ve src/main.gd içinde slot sırasını, sütun çizimini, dokunmayı ve hareket başlangıçlarını düzenle. tests/integration/test_main.gd ve README.MD dosyalarını güncelle.

**Tasarım** — Boyutları ve sayaçları oturumdaki kutulardan al. Renge özel sabit alanlar yerine sütun indeksiyle LevelSession.select_column çağır. Taşıyıcıyı kendi slotundan ilgili çıkışa ilerlet ve kimliğiyle izle. Seçim sırası, kapasite ve slot boşaltma BoxSlots ile LevelSession’da kalır.

**Kabul** — Bekleyen kutuların sırası görünür. Yalnız tepedeki kutu seçilir. Boş sütun yerini korur. Dolu slotlarda seçim etkisizdir. Aynı renkli kutuların sayaçları karışmaz ve boşalan slot yeniden kullanılabilir.

**Testler** — GUT ile iki dikey boyutta tek slotlu örneği ve en az iki slotlu, farklı derinlikte sütunları dene. Alt kutuya dokunma, iki hızlı seçim, dolu slot, ters sırada teslimat ve aynı slotu tekrar kullanma durumlarını doğrula. Eşzamanlı taşıyıcıların kendi kutularından çıktığını kontrol et.

## 018

### Çok satırlı örnek bölümü oynanabilir hale getir

**Hedef** — 017 sonrasında oyun [mobil düzende](references/README.md) birden fazla slot, renk ve sütun içeren çözülebilir bir bölümle açılsın. Bölüm seçici, üretim aracı, jokerler ve final çizimler kapsam dışı.

**Oku** — MAP.md ana sahne ve LevelSession satırları, docs/GDD.md §1–3, decisions.md 002–003, src/main.gd, src/core/level_session.gd, tests/integration/test_fixed_level.gd ve tests/integration/test_main.gd.

**Değiştir** — Sabit örneği ve yeni bölümü ayrı bölüm verileri olarak tanımla. src/main.gd içinde başlangıç verisini bağla. tests/integration/test_fixed_level.gd, tests/integration/test_main.gd ve README.MD dosyalarını güncelle.

**Tasarım** — Mevcut LevelSession kurucu girdilerini kullan. Izgara, çukur, sütunlar, slotlar, çıkışlar ve aktif sınır veriden gelsin. Her oturum bağımsız başlasın. 009’un örneği aynı yükleme yoluyla testlerde çalışsın.

**Kabul** — Yeni bölümde en az iki slot, üç sütun ve birden fazla derinlikte kutu bulunur. Her renk için kaynak ve karakter toplamları eşittir. En az bir seçim sırası yeni yol açarak kazandırır, başka bir sıra kilitlenir. İki sırayı da README.MD içinde sütun numaralarıyla belirt.

**Testler** — GUT ile renk toplamlarını ve iki seçim sırasını doğrula. Sahnede gerçek kutu girdileri ve elle ilerletilen süreyle WIN ve LOSS sonuçlarını gör. Yeniden yüklemede kaynak ve sayaçların sıfırlandığını, eski örneğin korunduğunu sına. 360×640 ve 360×800’de tahta, sayaçlar ve sonuç görünümü ekrana sığsın.

## 025

### 025 · Kaynak mozaiği ve bölüm atölyesi

Taban 023. Altı adım tek kartta sırayla uygulanır. Yerel seviye çiftleri kontrol girdisidir, üzerlerine yazılmaz.

**Hedef** — Görseli telefonda tek tek ayırt edilebilen parlak parçalar halinde göstermek.

**Kapsam** — [Atölye](../tools/map_generator/README.md) görseli örnekler. JSON okuyucu satırların eşit genişlikte olduğunu denetler. Oyun sahnesi yerleşimi ve ışığı belirler. Oyun kuralları ve dosya sürümü korunur. Uygulama ve testler bu kartta kullanıcı isteğiyle Astra'ya aittir.

**Kabul sırası**

1. Paletli kaynaklar aynı materyalle üstten ışık ve alt kenarda gölge alır. Kaynak kimliği, sayısı ve palet verisi değişmez.
2. Yeni üretim 40 hücrelik uzun kenarla başlar. Dikdörtgen mozaiklerde hücreler kare kalır. Eski kare kayıtlar açılır.
3. Dikey ekranda tahta büyür. 360×640 ve 360×800 boyutlarında hız, geçiş, yuvalar, kutular ve jokerler birbirini örtmez.
4. Aynı kaynaktan Lanczos, Point, baskın renk, kutu ortalaması, trilinear ve kontur örneklemesi seçilebilir. Dinozor üzerinden altı yöntem, dokuz ön ayar ve dört ek renk kontrolü karşılaştırılır.
5. Doygunluk ve kontrast ayarlanabilir. Otomatik öneri ön ayar seçer ve uygulamaya kadar mozaiği korur. Nötr ayar ve kilitler korunur.
6. Tahta iç gölgesi ve kenar ışığı oyun öğelerini örtmez.

Kabul için atölyeden üretilen bölüm JSON olarak yüklenmeli, çözümü doğrulanmalı ve tam GUT koşusu geçmelidir.

### Kabul

[#30](https://github.com/voidGrey/FeedCuties/pull/30) · a108672b üzerinde 103/103 test ve 935 doğrulama geçti. Dinozorda 19 üretimin çözümü doğrulandı. Masaüstünde üç dikey boyut kontrol edildi. Fiziksel Android kontrolü bekliyor.

## 029

Özel blok verisi, atölye ve ilk karşılaşma

**Önkoşul** — 028 main’e birleşmiş olmalı.

**İlgili alanlar** — `LevelData`, `LevelJson`, `tools/map_generator/workspace.gd`, `generator.gd`, atölye sahnesi, `src/main.gd` ve cihaz kaydı.

### Davranış

Eski JSON ve .fcmap dosyaları özel nesnesiz açılır. Çalışma dosyası üretim ayarlarını ve elle sabitlenen yerleşimleri, oyun verisi kesinleşmiş düzeni saklar. Mekanik alanlarını ilgili kartta ekle.

Atölyede Özel Bloklar bölümünü aç. Uygun aday başına bağımsız yüzde, adet sınırı ve elle yerleştirme için ortak akışı kur. Yeniden üretim elle konanları korur, çakışmayı bildirir. Bir kutu tek özel tür taşır.

Taslak çözülmeden kaydedilebilir. Düzen değişince eski çözüm geçersiz olur. Oynanabilir dışa aktarım ve yayın güncel jokersiz çözüm doğrulamasından geçer.

Tür ekranda ilk göründüğünde başlık, kısa açıklama, hareketli örnek ve Anladım düğmesi göster. Oyun, otomatik hamleler ve süre durur, örnek çalışır. Aynı türü tekilleştir, farklı türleri sırala. Onaylanan türü cihazda kalıcı tut. Atölyede oyuncu kaydını değiştirmeden tekrar göster.

### Kabul testleri

Eski dosya, taslak dönüşü, geçersiz çözüm, ekran dışı öğe, iki eşzamanlı tür, yeniden başlatma ve atölye tekrarı. Henüz gerçek tür yoksa test verisi kullan.

### 029–036 ortak kabul kuralları

- Her mekanik kendi kartında oyun, görsel ve animasyon, ilk görünüm açıklaması, elle düzenleme, olasılıklı üretim, kayıt ve çözüm desteğiyle teslim edilir. Harita nesneleri için uygun yerleşim adaylarını kullan. Elle eklenenleri yeniden üretimde koru.
- Oyun ve çözücü aynı LevelSession kurallarını kullanır. Görsel gizlilik veriyi değiştirmez. Hatalı veriyi gerekçesiyle bildir. .fcmap ve JSON dönüşünü, geçerli çözümün oynatılmasını ve geçersiz dışa aktarımı sına.
- MAP.md ve decisions.md üzerinden güncel sahipleri kontrol et. Luna GDScript ve GUT testlerini, Astra sahne, bağlantı, dikey ekran kontrolü ve belgeleri üstlenir. AGENTS.md doğrulama ve teslim kurallarını uygula.

**Kabul notu** — Geriye uyumluluk kullanıcı kararıyla kabul koşulundan çıkarıldı. İlk mekanik 030 kartında eklenecek.
