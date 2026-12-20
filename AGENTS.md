# FeedCuties çalışma düzeni

Godot 4.7, GDScript, Android, dikey ekran. Belgeleri Türkçe yaz. Komutları proje kökünden çalıştır.

## Yeni oturum

- İnceleme ve kart planlama için [$astra](.agents/skills/astra/SKILL.md), tek kartı uygulamak veya düzeltmek için [$luna](.agents/skills/luna/SKILL.md) yönergelerini kullan. İstenen rolün dosyasını otomatik yüklenmediyse aç.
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
3. Luna değişen davranışla ilgili modül README’sini veya yorumları günceller. Görevle geçersiz kalan kodu ve belge satırlarını kaldırır. Astra kabulde [MAP.md](MAP.md) satırlarını günceller ve kalıcı tasarım kararlarını gerekçesiyle 2–3 satırda [decisions.md](decisions.md) içine kaydeder.
4. Kart ancak kabul ölçütleri karşılandığında, testler ve headless doğrulama geçtiğinde, ilgili belgeler güncel olduğunda tamamlanır.

## Tek sohbetten çalışma

`$astra 003'ü Luna'ya yaptır ve incele` komutunda Astra işi [alt ajan akışıyla](.agents/skills/astra/SKILL.md) yürütür. Kullanıcı yalnızca inceleme istiyorsa Astra doğrudan inceler. `$luna` ayrı sohbette de kullanılabilir. Alt ajan görevlendirmesi ve model seçimi kullanıcının talebiyle sınırlıdır.

Araç çıktılarını kısaltan özetlerdeki `pass` veya `elided` işaretlerini uygulama kanıtı sayma. İlgili satırları tam oku, gerekirse çıktıdaki ccr kaydını caveman_retrieve ile geri al.

## Ortak sınırlar

- Tek kart, tek dal, tek PR. Tüm işleri ana FeedCuties dizininde sırayla yürüt. Ek proje dizini, klon veya worktree oluşturma. Birden fazla kart istenirse her kart için önce bağımlılıkların main’e birleştiğini doğrula.
- Luna PR açar ve düzeltir, birleştirmez. Astra, kullanıcı inceleme istediğinde kabul ettiği FeedCuties görev PR’larını aynı oturumda [inceleme kurallarına](.agents/skills/astra/SKILL.md) göre tek tek birleştirir. “Sadece incele” veya “merge etme” isteğinde birleştirme yapma. Force push veya doğrudan main’e push yapma.
- Başkasının değişikliklerini, açık sahneyi ve mevcut index’i koru. Dal geçişi bunları riske atarsa dur ve engeli bildir. Yalnız görev dosyalarını ve ilgili .uid dosyalarını commit et. .godot/ üretilir, addons/ görev dışıysa değiştirilmez.
- Birleşme doğrulanınca `git fetch origin` çalıştır. Güvenliyse ana dizinde `git switch main` ve `git merge --ff-only origin/main` ile güncelle. Yalnız bu işe ait, başka açık PR’da kullanılmayan ve uç commit’leri güncel main geçmişinde olan yerel ve uzak geçici dalları temizle. Dal ilerlediyse veya çalışma kaybı riski varsa silme.
- Salt durum veya danışma isteğinde uzak depoyu değiştirme. GitHub erişimi yoksa yerel doğrulamayı yap, eksik kalan işlemi açıkça belirt.

## Headless doğrulama

İlk çalışma, yeni sınıf, script veya kaynak için `-Import` kullan. Ara kontrollerde yalnızca etkilenen test dosyasını çalıştır. Örneğin `pwsh -NoProfile -File tools/test.ps1 -TestFile tests/integration/test_main.gd`. Luna kartın testlerini, Astra PR incelemesinde `pwsh -NoProfile -File tools/test.ps1 -Import` ile tam paketi çalıştırır. Aynı kod ve taban için başarılı tam koşuyu yalnızca belge değiştiğinde tekrarlama. Gerektiğinde `-Godot 'C:\Godot\Godot.exe'` veya ayrıntılı çıktı için `-Detailed` ekle.

Testler `tests/**/test_*.gd` içinde `extends GutTest` ve `test_` metotları kullanır. Başarı için çıkış kodu 0 olmalı, beklenen testler çalışmalı ve script hatası bulunmamalı. Komutu, test edilen sürümü, çıkış kodunu, GUT özetini ve varsa uyarıları bildir.
