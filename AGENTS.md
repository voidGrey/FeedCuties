# FeedCuties çalışma düzeni

Godot 4.7, GDScript, Android, dikey ekran. Belgeler Türkçe. Proje kökünden çalış.

1. **Astra** [plandan](docs/PLAN.md) sıradaki küçük işi seçer. `docs/tasks/NNN.md` içinde hedefi, okunacak kaynakları, değişecek dosyaları, kabul kriterlerini ve testleri yazar. Bir kart tek başına uygulanabilir olmalı.
2. **Luna** yeni oturumda yalnızca bu kurallar, verilen kart ve ilgili dosyalarla çalışır. Önce `git status --short` ve `git fetch origin` çalıştırır. Önceki kart birleşmiş olmalı. Yeni iş için güncel `origin/main` üzerinden `luna/NNN-kisa-ad` dalını açar. Başkasının değişikliklerini taşımaz. Gerekirse ayrı bir worktree kullanır.
3. **Luna** tek kartı uygular ve testleri çalıştırır. Yalnız kart dosyalarını ve ilgili .uid dosyalarını seçerek commit eder. Dalı origin’e gönderir ve GitHub üzerinden main hedefli tek PR açar. Başlık `[NNN] Kısa hedef` biçimindedir. [Şablonu](.github/pull_request_template.md) doldurur ve PR bağlantısını verir. Testler başarısızsa PR taslak kalır. Aynı görevin düzeltmeleri aynı dala yeni commit olarak gider.
4. **Astra** PR hedefini, kaynak dalını ve son commit’i doğrular. Temiz bir çalışma ağacında bu sürümün `git diff origin/main...HEAD` çıktısını kartla karşılaştırır, aşağıdaki import ve test komutunu kendisi çalıştırır. Eksik varsa PR’a dosya, satır, beklenen davranış ve testle birlikte **Düzeltme gerekli** yorumu bırakır. Plan ilerlemez. Luna düzeltince inceleme tekrarlanır.
5. **Astra** kabulde aynı dala [MAP.md](MAP.md), [plan](docs/PLAN.md) ve gerekiyorsa [decisions.md](decisions.md) ile sonraki kartı ayrı bir belge commit’i olarak ekler. PR’da yeni kod varsa yeniden inceler. PR yorumunda **Kabul**, test edilen commit, komut, çıkış kodu, GUT özeti ve kalan riskleri kaydeder. Aynı GitHub hesabı kendi PR’ına resmî onay veremez. Yorum inceleme kaydıdır.
6. **Birleştirme** kullanıcıya aittir. Açık izin olmadan merge, force push veya doğrudan main’e push yapılmaz. Astra sıradaki Luna mesajını hazırlar. Sonraki kart ancak PR main’e birleştikten sonra başlar.

## Test ve inceleme

- İlk çalışma, yeni script, yeni sınıf veya kaynak sonrası `pwsh -NoProfile -File tools/test.ps1 -Import`.
- Normal çalışma `pwsh -NoProfile -File tools/test.ps1`. Gerekirse `-Godot 'C:\Godot\Godot.exe'` ekle.
- Testler `tests/**/test_*.gd` içinde `extends GutTest` ve `test_` metotları kullanır. Çıkış 0 olmalı, beklenen testler özette görünmeli ve script hatası olmamalı.
- Kart yollarıyla sınırla. `git diff -- <yollar>` ve `git diff --cached -- <yollar>` izlemesiz dosyaları göstermez. Yeni dosyalar için `git diff --no-index -- /dev/null <dosya>` kullan. Fark varsa bu son komut 1 döndürür.
- Godot’un oluşturduğu ilgili .uid dosyalarını koru. .godot/ üretilen veridir. addons/ bağımlılıklarını görev dışında değiştirme. Kullanıcının açık sahnesini veya değişikliklerini ezme.
