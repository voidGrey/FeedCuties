# FeedCuties mobil oyun ekranı

![Dikey oyun ekranında üst bilgi, geniş oyun tahtası, çukur, aktif kutular, sütunlar ve jokerler](mobile-ui.png)

Kullanıcının paylaştığı görsel, alanların sırasını ve görsel ağırlığını gösterir. Referanstaki çizimler, logo, sayılar ve simgeler oyun varlığı olarak kullanılmaz. İlk geçişte sade şekiller ve okunaklı sayaçlar yeterlidir.

| Yukarıdan aşağıya | FeedCuties’te beklenen görünüm |
|---|---|
| Üst bilgi | Bölüm adı veya numarası için ince bir şerit. Ayarlar ve hız düğmesi bu kartların dışında. |
| Tahta | Ekranın en geniş ve baskın alanı. Tamamı görünür, hücreler kare kalır. Örnekteki gibi yoğun desenler için alan bırakılır. |
| Geçiş | Taşıyıcılar kutudan çıkarken görünür. Çukurun konumunu bölüm verisi belirler. Örnekteki konuma uymak için ikinci bir çukur çizilmez. |
| Aktif slotlar | Tek yatay sıra. Boş yuva ile renkli, sayaçlı aktif kutu ayırt edilir. |
| Bekleyen kutular | Her sütunun üst kutusu belirgin, alttakiler daha soluk görünür. Yalnız üst kutu seçilebilir. |
| Alt şerit | İlerideki jokerler için alan ayrılır. İşlevsiz düğme veya kilit gösterilmez. |

360×640 ve 360×800 dikey ekranlarda üst bilgi ve sayaçlar okunmalı, kutular kolayca seçilebilmeli. Kalan dikey alan tahtaya ayrılır; geçiş yolu üzerinde yazı bulunmaz ve alt şeride dokunmak oyun durumunu değiştirmez. Referanstaki beş slot ve dört sütun örnektir. Gerçek sayılar bölümden gelir.

014’te sonuç mesajı tahta üzerinde görünür. Oynanış sırasında yer kaplamaz. Referans görselde sonuç ekranı bulunmuyor.
