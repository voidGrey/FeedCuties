# FeedCuties çalışma düzeni

Godot 4.7, GDScript, Android, dikey ekran. Belgeleri Türkçe yaz. Komutları proje kökünden çalıştır.

## Yeni oturum

- İnceleme ve kart planlama için [$astra](.agents/skills/astra/SKILL.md), tek kartı uygulamak veya düzeltmek için [$luna](.agents/skills/luna/SKILL.md) yönergelerini kullan. İstenen rolün dosyasını otomatik yüklenmediyse aç.
- Önce `git status -sb` ile yerel durumu kontrol et. Dal veya PR işlemi öncesinde `git fetch origin` çalıştır. Yerel dalın doğru görevde olduğunu varsayma.
- [Plan](docs/PLAN.md) sırayı, [kartlar](docs/tasks/) kapsamı, GitHub PR’ları açık işleri ve son incelemeyi gösterir. `002` kart numarasıdır, `#2` PR numarasıdır. Planın güncel sürümünü origin/main üzerinden kontrol et.
- Gerektikçe [MAP.md](MAP.md), [decisions.md](decisions.md) ve [GDD](docs/GDD.md) içinden yalnızca ilgili bölümleri oku. Önceki sohbet geçmişine ihtiyaç duyulmamalı.

## Tek sohbetten çalışma

`$astra 003'ü Luna'ya yaptır ve incele` komutunda Astra işi [alt ajan akışıyla](.agents/skills/astra/SKILL.md) yürütür. Kullanıcı yalnızca inceleme istiyorsa Astra doğrudan inceler. `$luna` ayrı sohbette de kullanılabilir. Alt ajan görevlendirmesi ve model seçimi kullanıcının talebiyle sınırlıdır.

Araç çıktılarını kısaltan özetlerdeki `pass` veya `elided` işaretlerini uygulama kanıtı sayma. İlgili satırları tam oku, gerekirse çıktıdaki ccr kaydını caveman_retrieve ile geri al.

## Ortak sınırlar

- Tek kart, tek PR. Kullanıcı birden fazla kartı Luna’ya verdiğinde Astra bağımsız ve hazır kartları en fazla iki Luna ile paralel yürütür. Her Luna ayrı dal ve çalışma ağacı kullanır. Bağımlı kartlar, önkoşulları main’e birleşince başlar. Tek kart isteğinde kapsamı genişletme.
- Luna PR açar ve düzeltir, birleştirmez. Astra, kullanıcı inceleme istediğinde kabul ettiği FeedCuties görev PR’larını aynı oturumda [inceleme kurallarına](.agents/skills/astra/SKILL.md) göre tek tek birleştirir. “Sadece incele” veya “merge etme” isteğinde birleştirme yapma. Force push veya doğrudan main’e push yapma.
- Başkasının değişikliklerini, açık sahneyi ve mevcut index’i koru. Gerekirse ayrı bir worktree kullan. Yalnız görev dosyalarını ve ilgili .uid dosyalarını commit et. .godot/ üretilir, addons/ görev dışıysa değiştirilmez.
- Salt durum veya danışma isteğinde uzak depoyu değiştirme. GitHub erişimi yoksa yerel doğrulamayı yap, eksik kalan işlemi açıkça belirt.

## Headless doğrulama

İlk çalışma, yeni sınıf, script, kaynak ve PR incelemesinde `pwsh -NoProfile -File tools/test.ps1 -Import` çalıştır. Normal tekrar için `-Import` kaldırılabilir. Gerekirse `-Godot 'C:\Godot\Godot.exe'` ekle.

Testler `tests/**/test_*.gd` içinde `extends GutTest` ve `test_` metotları kullanır. Başarı için çıkış kodu 0 olmalı, beklenen testler çalışmalı ve script hatası bulunmamalı. Komutu, test edilen sürümü, çıkış kodunu, GUT özetini ve varsa uyarıları bildir.
