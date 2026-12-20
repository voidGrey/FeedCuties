# FeedCuties çalışma düzeni

Godot 4.7, GDScript, Android, dikey ekran. Belgeleri Türkçe yaz. Komutları proje kökünden çalıştır.

## Yeni oturum

- Planlama, Godot editörü, sahne tasarımı, teslim ve inceleme için [$astra](.agents/skills/astra/SKILL.md), tek kartın kod ve testleri için [$luna](.agents/skills/luna/SKILL.md) yönergelerini kullan. İstenen rolün dosyasını otomatik yüklenmediyse aç.
- Önce `git status -sb` ile yerel durumu kontrol et. Dal veya PR işlemi öncesinde `git fetch origin` çalıştır. Yerel dalın doğru görevde olduğunu varsayma.
- Güncel `origin/main` üzerinden [planı](docs/PLAN.md) ve [aktif kartı](docs/tasks/) kontrol et. Açık işleri GitHub PR’larından izle. `002` kart, `#2` PR numarasıdır. [Tamamlanan görevlerden](docs/COMPLETED.md) yalnızca gerektiğinde ilgili kartı oku. Arşivdeki numaraları yeniden kullanma.
- Gerektikçe [MAP.md](MAP.md), [decisions.md](decisions.md) ve [GDD](docs/GDD.md) içinden yalnızca ilgili bölümleri oku. Önceki sohbet geçmişine ihtiyaç duyulmamalı.

## Mühendislik ilkeleri

- Kartı tasarlamadan ve kod yazmadan önce [MAP.md](MAP.md) üzerinden ilgili sistemi bul. Mevcut kodu, testleri ve ilgili [teknik kararları](decisions.md) oku. Davranışı zaten sağlayan kodu kullan. Değişiklik gerekiyorsa mevcut sorumlu bileşeni ve proje kalıplarını tercih et.
- Her sınıf ve dosyanın tek, açık bir sorumluluğu olsun. Bağımsız değişen işler birikiyorsa ayır. Bağımlılıkları az ve tek yönlü tut. Bir sistemin iç yapısı değiştiğinde diğerleri aynı sözleşmeyle çalışabilsin.
- Sistemler birbirinin iç durumuna veya sahne düzenine bağlanmasın. İletişimde ihtiyaca göre açık bir metot arayüzü, sinyal veya `Resource` kullan. Örneğin sahne seçimleri `LevelSession` üzerinden iletir. Oyun kuralları sahne ağacına bağımlı olmaz.
- Bölüm ve içerik verisini oyun kurallarından ayır. Aynı kurallarla yeni içerik eklemek için yalnızca veri değişmeli. Uygun yerde `Resource` veya yapılandırma dosyası kullan.
- Kök nedeni gider. Geçici çözüm zorunluysa `TODO` yorumunda nedenini ve hangi koşulda kaldırılacağını belirt. Bugünkü ihtiyacı karşılayan en basit yapıyı seç. Varsayımsal ihtiyaçlar için katman veya genişletme noktası ekleme.

## Planlama ve tamamlanma

1. Etkilenen dosyaları, değişecek arayüzleri ve riskleri belirle. Birden çok sistemin sorumluluğunu değiştiren veya geri dönüşü zor büyük işlerde uygulamadan önce planı kullanıcıya sun ve onayını bekle. Onaylanmış kapsam için tekrar onay isteme.
2. Küçük adımlarla uygula. [Headless doğrulamayı](#headless-doğrulama) çalıştır, çıktıyı oku ve hataları gider. Kendi diff’ini gereksiz bağımlılık, yinelenen kod ve mevcut kalıplardan sapma açısından incele.
3. Luna kodu ve ilgili yorumları günceller. Astra modül README'sini ve diğer belgeleri günceller. Geçersiz kalan satırları kaldır. Astra kabulde [MAP.md](MAP.md) satırlarını günceller ve kalıcı tasarım kararlarını gerekçesiyle 2–3 satırda [decisions.md](decisions.md) içine kaydeder.
4. Kart ancak kabul ölçütleri karşılandığında, testler ve headless doğrulama geçtiğinde, ilgili belgeler güncel olduğunda tamamlanır.

## Görev paylaşımı

- **Astra** tüm Godot editörü işlemlerini yürütür. Sahne ve arayüz tasarımı, düğüm ağacı, yerleşim, Inspector değerleri, script ve sinyal bağlantıları, animasyonlar, kaynaklar, varlık içe aktarımı, proje ve dışa aktarma ayarları Astra''ya aittir. Bu sınır dosyalar elle, araçla veya kodla düzenlendiğinde de geçerlidir.
- **Luna** yalnızca GDScript ve GUT test kodunu yazar, düzeltir ve ilgili testleri çalıştırır. Kodla çizilen ekranlarda tasarımı Astra belirler, Luna verilen ölçü ve davranışları uygular. Editör işlemini otomasyon koduyla üstlenmez.
- **Karma kartta** Astra önce gerekli düğümleri, sinyalleri, kaynakları ve script arayüzünü tanımlar. Luna kodu taslak PR ile teslim eder. Astra aynı dalda bağlantıları tamamlar, sahneyi çalıştırır ve görünümü doğrular. Eksikler giderilip testler geçince Astra PR’ı incelemeye hazır hale getirir. Yalnızca editör işi varsa Astra doğrudan uygular.

## Tek sohbetten çalışma

`$astra 003'ü Luna'ya yaptır ve incele` komutunda Astra işi [alt ajan akışıyla](.agents/skills/astra/SKILL.md) yürütür. Kullanıcı yalnızca inceleme istiyorsa Astra doğrudan inceler. `$luna` ayrı sohbette de kullanılabilir. Alt ajan görevlendirmesi ve model seçimi kullanıcının talebiyle sınırlıdır.

Araç çıktılarını kısaltan özetlerdeki `pass` veya `elided` işaretlerini uygulama kanıtı sayma. İlgili satırları tam oku, gerekirse çıktıdaki ccr kaydını caveman_retrieve ile geri al.

## Ortak sınırlar

- Tek kart, tek dal, tek PR. Tüm işleri ana FeedCuties dizininde sırayla yürüt. Ek proje dizini, klon veya worktree oluşturma. Birden fazla kart istenirse her kart için önce bağımlılıkların main’e birleştiğini doğrula.
- Luna görev dalına commit ve push yapabilir, PR açabilir, güncelleyebilir ve incelemeye sunabilir. Luna main’e birleştiremez, otomatik birleştirmeyi açamaz ve PR’ı birleştirme kuyruğuna ekleyemez. Astra kendi değişikliklerini aynı dala gönderir. Kullanıcı inceleme istediğinde yalnızca Astra kabul ettiği görev PR’larını aynı oturumda [inceleme kurallarına](.agents/skills/astra/SKILL.md) göre tek tek birleştirir. “Sadece incele” veya “merge etme” isteğinde birleştirme yapma. Force push veya doğrudan main’e push yapma.
- Başkasının değişikliklerini, açık sahneyi ve mevcut index’i koru. Dal geçişi bunları riske atarsa dur ve engeli bildir. Yalnız görev dosyalarını ve ilgili .uid dosyalarını commit et. .godot/ üretilir, addons/ görev dışıysa değiştirilmez.
- Birleşme doğrulanınca `git fetch origin` çalıştır. Güvenliyse ana dizinde `git switch main` ve `git merge --ff-only origin/main` ile güncelle. Yalnız bu işe ait, başka açık PR’da kullanılmayan ve uç commit’leri güncel main geçmişinde olan yerel ve uzak geçici dalları temizle. Dal ilerlediyse veya çalışma kaybı riski varsa silme.
- Salt durum veya danışma isteğinde uzak depoyu değiştirme. GitHub erişimi yoksa yerel doğrulamayı yap, eksik kalan işlemi açıkça belirt.

## Headless doğrulama

İlk çalışma, yeni sınıf, script veya kaynak için Astra `-Import` kullanır ve üretilen .uid dosyalarını kontrol eder. Luna hazır projede yalnızca ilgili testleri headless çalıştırır. Örneğin `pwsh -NoProfile -File tools/test.ps1 -TestFile tests/integration/test_main.gd`. İçe aktarım gerekiyorsa Astra teslimden sonra ilgili testleri de çalıştırır. Astra PR incelemesinde `pwsh -NoProfile -File tools/test.ps1 -Import` ile tam paketi çalıştırır. Aynı kod ve taban için başarılı tam koşuyu yalnızca belge değiştiğinde tekrarlama. Gerektiğinde `-Godot 'C:\Godot\Godot.exe'` veya ayrıntılı çıktı için `-Detailed` ekle.

Testler `tests/**/test_*.gd` içinde `extends GutTest` ve `test_` metotları kullanır. Başarı için çıkış kodu 0 olmalı, beklenen testler çalışmalı ve script hatası bulunmamalı. Komutu, test edilen sürümü, çıkış kodunu, GUT özetini ve varsa uyarıları bildir.
