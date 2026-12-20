# FeedCuties geliştirme planı

**Tamamlandı** — Godot bağlantı kontrolü, GUT ve headless test komutu.
**Sıradaki oturum** — `$astra 012'yi Luna'ya yaptır ve incele` veya ayrı Luna oturumunda `$luna 012'yi uygula`.

| Sıra | Çıktı | Durum | PR |
|---|---|---|---|
| [001](tasks/001.md) | Kazanma, devam ve kilitlenme kararı | Kabul edildi · 6/6 test geçti | Yerel inceleme |
| [002](tasks/002.md) | Dört yönlü erişim ve teslimat yolu | Kabul edildi · 9/9 test geçti | [#1](https://github.com/voidGrey/FeedCuties/pull/1) |
| [003](tasks/003.md) | Sütun seçimi ve aktif slotların yaşam döngüsü | Kabul edildi · 6/6 test geçti | [#5](https://github.com/voidGrey/FeedCuties/pull/5) |
| [004](tasks/004.md) | Hedef ayırma ve ortak aktif karakter sınırı | Kabul edildi · 9/9 test geçti | [#7](https://github.com/voidGrey/FeedCuties/pull/7) |
| [005](tasks/005.md) | Ayrılan kaynağı toplama | Kabul edildi · 7/7 test geçti | [#9](https://github.com/voidGrey/FeedCuties/pull/9) |
| [006](tasks/006.md) | Yük teslimi ve taşıyıcıyı kaldırma | Kabul edildi · 4/4 test geçti | [#10](https://github.com/voidGrey/FeedCuties/pull/10) |
| [007](tasks/007.md) | Seçim, toplama ve teslimattan sonra hedef atama | Kabul edildi · 5/5 test geçti | [#11](https://github.com/voidGrey/FeedCuties/pull/11) |
| [008](tasks/008.md) | Güncel bölüm durumundan sonuç belirleme | Kabul edildi · 5/5 test geçti | [#12](https://github.com/voidGrey/FeedCuties/pull/12) |
| [009](tasks/009.md) | Sabit bölümde jokersiz kazanma ve kilitlenme testi | Kabul edildi · 2/2 test geçti | [#14](https://github.com/voidGrey/FeedCuties/pull/14) |
| [011](tasks/011.md) | 009’daki sabit bölümün dikey başlangıç sahnesi | Kabul edildi · 2/2 test geçti | [#16](https://github.com/voidGrey/FeedCuties/pull/16) |
| [012](tasks/012.md) | Dokunarak kutuyu boş slota taşı | Hazır · 011’e bağlı | — |

Bağımsız belge işi · [010](tasks/010.md) Proje README dosyası · Kabul edildi · [#8](https://github.com/voidGrey/FeedCuties/pull/8)

002 ile birlikte açık işler GitHub Pull Requests sayfasından izlenir. Astra kabul sırasında ilgili PR bağlantısını tabloya ekler. Sonraki kart birleşme ile main üzerinde hazır olur.

## Sonraki aşamalar

Astra önceki diff ve testleri gördükten sonra aşağıdaki işleri küçük kartlara böler.

1. Dikey oynanabilir sahne, dokunma, karakter hareketi ve sonuç ekranı. 009’daki bölümü Android’de kontrol et.
2. Dört joker, kilitlenmeden devam ve renk dengesi. Normal çözüm ile jokerli çözümü ayrı test et.
3. Geliştirici aracı için görselden ızgara, kutu sıralaması, jokersiz çözüm doğrulama ve çözüm kaydı.
4. Kayıt, enerji, gold, XP, kalıcı ve geçici geliştirmeler. Ardından öğretici, reklam ödülleri, ses ve cihaz performansı.

Her kartın kabulü için AGENTS.md içindeki inceleme döngüsü uygulanır. Kartın hazır olması kodun tamamlandığı anlamına gelmez.
