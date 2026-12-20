# FeedCuties geliştirme planı

[Tamamlanan görevler](COMPLETED.md) geçmiş kartların tam metinlerini ve inceleme kayıtlarını içerir.

**Sıradaki oturum** — `$astra 015'i Luna'ya yaptır ve incele` veya ayrı Luna oturumunda `$luna 015'i uygula`.

[Mobil yerleşim ve görsel referans](references/README.md) tüm kartlar için ortaktır. Önce yeni yerleşimi kurup 014’ün sonuç görünümünü onun üzerine ekleyeceğiz. Uygulama sırasını tablo belirler.

| Sıra | Çıktı | Durum | PR |
|---|---|---|---|
| [015](tasks/015.md) | Dikey oyun ekranının yerleşimini kur | Hazır · 013’e bağlı | — |
| [014](tasks/014.md) | Sabit bölümün sonucunu göster | 015 bekleniyor | — |
| [016](tasks/016.md) | Çok satırlı tahtada taşıyıcıları yürüt | 014 bekleniyor | — |
| [017](tasks/017.md) | Birden fazla slot ve kutu sütununu göster | 016 bekleniyor | — |
| [018](tasks/018.md) | Çok satırlı örnek bölümü oynanabilir hale getir | 017 bekleniyor | — |

Açık işleri [GitHub PR listesinden](https://github.com/voidGrey/FeedCuties/pulls) izle. Bir kartın önkoşulları main'e birleşince uygulamaya başla.

## Sonraki aşamalar

Astra önceki diff ve testleri gördükten sonra aşağıdaki işleri küçük kartlara böler.

1. 014 sonrasında 009’daki sabit bölümü, 018 sonrasında yeni bölümü Android’de kontrol et.
2. Dört joker, kilitlenmeden devam ve renk dengesi. Normal çözüm ile jokerli çözümü ayrı test et.
3. Geliştirici aracı için görselden ızgara, kutu sıralaması, jokersiz çözüm doğrulama ve çözüm kaydı.
4. Kayıt, enerji, gold, XP, kalıcı ve geçici geliştirmeler. Ardından öğretici, reklam ödülleri, ses ve cihaz performansı.

Her kartın kabulü için AGENTS.md içindeki inceleme döngüsü uygulanır. Kartın hazır olması kodun tamamlandığı anlamına gelmez.
