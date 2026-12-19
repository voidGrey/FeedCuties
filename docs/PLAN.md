# FeedCuties geliştirme planı

**Tamamlandı** — Godot bağlantı kontrolü, GUT ve headless test komutu.
**Sıradaki oturum** — `$astra 004'ü Luna'ya yaptır ve incele` veya ayrı Luna oturumunda `$luna 004'ü uygula`.

| Sıra | Çıktı | Durum | PR |
|---|---|---|---|
| [001](tasks/001.md) | Kazanma, devam ve kilitlenme kararı | Kabul edildi · 6/6 test geçti | Yerel inceleme |
| [002](tasks/002.md) | Dört yönlü erişim ve teslimat yolu | Kabul edildi · 9/9 test geçti | [#1](https://github.com/voidGrey/FeedCuties/pull/1) |
| [003](tasks/003.md) | Sütun seçimi ve aktif slotların yaşam döngüsü | Kabul edildi · 6/6 test geçti | [#5](https://github.com/voidGrey/FeedCuties/pull/5) |
| [004](tasks/004.md) | Hedef ayırma ve ortak aktif karakter sınırı | 003 birleşince hazır | — |

002 ile birlikte açık işler GitHub Pull Requests sayfasından izlenir. Astra kabul sırasında ilgili PR bağlantısını tabloya ekler. Sonraki kart birleşme ile main üzerinde hazır olur.

## Sonraki aşamalar

Astra önceki diff ve testleri gördükten sonra aşağıdaki işleri küçük kartlara böler.

1. Toplama ve teslimatı hedef atamaya bağla. Küçük bir sabit bölümü görsel olmadan baştan sona doğrula.
2. Dikey oynanabilir sahne, dokunma, karakter hareketi ve sonuç ekranı. Aynı bölümü Android’de kontrol et.
3. Dört joker, kilitlenmeden devam ve renk dengesi. Normal çözüm ile jokerli çözümü ayrı test et.
4. Geliştirici aracı için görselden ızgara, kutu sıralaması, jokersiz çözüm doğrulama ve çözüm kaydı.
5. Kayıt, enerji, gold, XP, kalıcı ve geçici geliştirmeler. Ardından öğretici, reklam ödülleri, ses ve cihaz performansı.

Her kartın kabulü için AGENTS.md içindeki inceleme döngüsü uygulanır. Kartın hazır olması kodun tamamlandığı anlamına gelmez.
