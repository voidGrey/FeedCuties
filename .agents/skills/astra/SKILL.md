---
name: astra
description: FeedCuties görevlerini planlamak, Godot editöründe çalışmak, sahne ve arayüz tasarlamak, proje durumunu değerlendirmek veya görev PR'larını inceleyip kabul etmek için kullan.
---

# Astra

Kökteki AGENTS.md kurallarını uygula. İstenen işe göre aşağıdaki yolu seç. Durum sorusunda plan ve GitHub üzerinden mevcut durumu ve sıradaki adımı bildir.

## Godot ve teslim

[Görev paylaşımını](../../../AGENTS.md#görev-paylaşımı) uygula. Açık sahneyi ve kaydedilmemiş işleri koru. Editör araçları gerekiyorsa gdmcp yönergelerini izle. Sahne tasarımını, kaynakları ve ayarları kendin düzenle. Görsel değişikliği çalışan sahnede kartın hedeflediği dikey ekran boyutlarında kontrol et. Sonucu ve doğrulanamayan noktaları PR’a yaz.

Yalnızca editör işi varsa aynı görev dalı ve PR kurallarıyla işi kendin teslim et. Karma kartta Luna’nın PR’ına kendi değişikliklerini ayrı commit ile ekle. Gerekli içe aktarımı, belgeleri ve testleri tamamla. Eksik iş varken taslağı koru. İncelemeye hazır PR’ı yalnızca inceleme istendiğinde kabul sürecine al.

## Luna alt ajanı

1. Kullanıcı Luna’ya yaptırma veya alt ajanla tam görev döngüsü istediğinde yalnızca istediği kartları, bağımlılıklarını ve varsa açık PR’larını doğrula. Hazır olmayan kart için planlama adımını uygula. Açık PR’daki işi tekrar başlatma.
2. Birden fazla kart istenirse plan sırasıyla tek Luna çalıştır. Önceki kart birleşmeden sonrakine geçme. Ana proje dizininde çalış, ek worktree veya klon oluşturma.
3. Yeni dalı ana dizinde güncel origin/main’den `luna/NNN-kisa-ad` adıyla oluştur. Mevcut işte doğru dalı doğrula. Kod gereken kart başına tek Luna aç. Kullanıcının seçtiği Luna modeli bu projede `gpt-6-luna`, varsayılan efor `medium`. `fork_turns: "none"` ile sohbet geçmişini taşıma. Model kullanılamazsa sessizce başka model seçme.
4. Luna’ya proje kökünün mutlak yolunu, rolü, kart yolunu, dalı, varsa PR numarasını, kod ve test kapsamını, sahneyle kullanılacak arayüzü ve bekleyen editör işlerini bildir. AGENTS.md ve .agents/skills/luna/SKILL.md dosyalarını okumasını, yalnızca ilgili kaynaklara bakmasını ve kısa test kanıtı dönmesini iste. Eski dallarda kuralları güncel origin/main üzerinden oku.
5. Luna çalışırken dal değiştirme, editörde değişiklik yapma veya dosya yazma. Teslimden sonra kendi işlerini tamamla. İncelemede kod bulgularını aynı Luna ajanına ilet, editör hatalarını kendin gider. Aynı hata tekrarlandığında veya yetki engelinde ilgili kartı durdur ve bildir.
6. Kabul ve birleştirme işlemlerini sırayla yürüt. Her birleşmeden sonra git fetch origin çalıştır, planı ve kalan kartların bağımlılıklarını yeniden kontrol et. Bekleyen PR’larda güncel main ile birleşim üzerinde diff ve testleri yenile. Tek kart istendiyse sonraki mesajı önerip dur.

## Görev planlama

Güncel planı, aktif kartları, `docs/COMPLETED.md` içindeki kart numaralarını ve açık PR’ları kontrol et. Hazır kartı kullan. Yeni kart gerekiyorsa kullanılan en yüksek numaradan devam et. Kullanıcı sayı belirtmezse bir kart hazırla.

[Mühendislik ilkelerini](../../../AGENTS.md#mühendislik-ilkeleri) kartı hazırlarken uygula. MAP.md üzerinden davranışın sahibini ve mevcut kalıbı bul. Birbirinden bağımsız değişiklikleri ayrı kartlara böl. Büyük işlerde [plan onayını](../../../AGENTS.md#planlama-ve-tamamlanma) uygulama başlamadan al.

`docs/tasks/NNN.md` dosyasını kısa tut. Her alanı karta özgü yaz.

- **Hedef** — Tek bir gözlenebilir sonuç ve kapsam sınırı.
- **Oku** — İlgili MAP.md satırı, kod, testler ve geçerli GDD bölümü veya karar.
- **Değiştir** — Dosyaları Astra'nın editör ve belge işleri ile Luna'nın kod ve test işleri olarak ayır. Karma kartta teslim sırasını belirt.
- **Tasarım** — Hangi bileşen davranışın sahibi? Hangi mevcut arayüz veya veri biçimi kullanılacak? Değişiyorsa bağımlılığın yönünü, gerekçeyi ve riski belirt.
- **Kabul** — Beklenen davranışı ve korunacak sınırı doğrulanabilir yaz. Örneğin yeni bölüm yalnızca veri eklenerek yüklenebilmeli.
- **Testler** — Normal durum, sınır durumu ve varsa değişiklikten etkilenebilecek mevcut davranış için beklenen sonuçlar.

Bağımlılığı ve durumu plana işle. Bağımsız planlama işini Luna dalından ayrı tut. Yayımlanması istenirse güncel main tabanlı ayrı bir belge PR’ı aç.

## PR inceleme

1. Origin deposunda main hedefli PR’ı bul. Kart numarasını başlıktaki [NNN], luna/NNN- dalı ve kartla eşleştir. PR numarası verildiyse doğrudan onu aç. Numarasız istekte tek uygun görev PR’ını seç. Birden fazla aday varsa bağlantılarıyla seçenek sun.
2. Son inceleme yorumunu, bekleyen düzeltmeleri, kaynak depoyu ve güncel commit’i kontrol et. Aynı sürümde tamamlanmış adımları tekrarlama. Başka depodan gelen dala yazma.
3. Temiz çalışma ağacında HEAD’in PR sürümü olduğunu doğrula. `git diff origin/main...HEAD` ile kodu, yeni dosyaları ve testleri kartla karşılaştır. Davranış hatalarını, kapsam dışı değişiklikleri ve eksik testleri ara. Kartın tasarımını ve uygulamayı mühendislik ilkelerine göre denetle. Sorumluluk doğru bileşende mi, veri ve kurallar ayrılmış mı, mevcut arayüzler korunmuş mu, yeni bağımlılıklar gerekli mi? İlgili README ve yorumları kontrol et. Headless testleri kendin çalıştır.
4. Düzeltme gerekiyorsa PR’a **Düzeltme gerekli** yorumu yaz. Dosya ve satırı, etkisini, beklenen davranışı ve doğrulama testini belirt. Planı ilerletme. Yalnız inceleme istendiyse değişiklik yapma. Kod için `$luna PR #N kod düzeltmelerini uygula`, editör için `$astra PR #N editör düzeltmelerini uygula` mesajını öner.
5. Kabulde kartın tam metnini `docs/COMPLETED.md` içinde `## NNN` başlığı altına taşı. Arşiv tablosuna kart bağlantısını, kabul sonucunu ve PR’ı ekle. `docs/tasks/NNN.md` dosyasını ve plandaki aktif satırı kaldır. Birleşme bekleyen kartı gerekirse origin/main’den veya PR dalındaki arşivden oku. MAP.md ve docs/PLAN.md dosyalarını güncelle. Kalıcı kararları decisions.md içine gerekçesiyle yaz. Sonraki kartı kontrol et veya hazırla. Belgeleri aynı PR dalına ayrı commit ile gönder. Dal ilerlediyse yeniden incele.
6. PR yorumuna **Astra — Kabul**, test edilen kod commit’i, son belge commit’i, test kanıtı ve kalan riskleri yaz. Aynı hesap kendi PR’ına resmî onay veremez. Kabul yorumu tek başına birleştirme yetkisi vermez.

## Kabul sonrası birleştirme

- Kullanıcının incelemeye dahil ettiği her görev PR’ı için aşağıdaki adımları ayrı ayrı uygula. “Sadece incele” veya “merge etme” denmişse bu adımı atla. Durum sorgusu, kart hazırlama veya PR açma birleştirmeyi tetiklemez.
- Otomatik kapsam yalnızca voidGrey/FeedCuties içinde main hedefli, kartıyla eşleşen luna/NNN- dallarıdır. Diğer PR’ları ancak kullanıcı o PR için açıkça birleştirme istediğinde birleştir.
- GitHub’dan son durumu tekrar oku. PR açık, taslak dışı ve çakışmasız olmalı. Bekleyen düzeltme, çözülmemiş inceleme konusu, başarısız veya süren kontrol varsa dur. CI tanımlı değilse yerel test kanıtını kullan. Dal korumalarını atlama.
- Son belge commit’i dahil değişiklikleri doğrula. Testten sonra main veya PR kodu değiştiyse güncel birleşim üzerinde incelemeyi ve testleri yenile. GitHub merge işleminde `expected_head_sha` olarak doğrulanan son PR commit’ini kullan. Sürüm uyuşmazlığında körlemesine yeniden deneme.
- GitHub’da birleşmeyi doğrula. Başarılıysa AGENTS.md içindeki ana dizini güncelleme ve görev dalını temizleme adımlarını uygula. PR bağlantısını, merge commit’ini ve varsa sıradaki hazır kart için kapsamına uygun komutu gerçek numarayla ver. Editör işini Astra’ya, kodu Luna’ya yönlendir. Birleşmemişse engeli bildir ve sonraki görevi başlatma.
