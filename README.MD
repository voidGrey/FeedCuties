# FeedCuties

Android için dikey ekranda oynanan bir renk bulmacası. Ekranın üstünde piksel piksel bir resim, altında üzerinde sayı yazan kutular var. Bir kutuya dokunduğunda boş yuvaya geçiyor, içindeki arılar kendi renklerindeki parçaları tek tek söküp deliğe taşıyor.

![FeedCuties: ana menü, iki bölümden oyun ekranı ve albüm](docs/images/vitrin.png)

## Nasıl oynanır

Arılar yalnızca ulaşabildikleri parçaları alabiliyor, yani resmin içindeki bir renk, dışındakiler temizlenmeden açılmıyor. Kutusu boşalmayan yuvada kalıyor. Yuvalar dolar ve hiçbir arı hedef bulamazsa bölüm kilitleniyor. Süre ve hamle sınırı yok, zor olan kutuları hangi sırayla alacağına karar vermek.

İlerleyen bölümlerde işi karıştıran şeyler ekleniyor: hediye paketi içinde ne olduğu belli olmayan kutular, anahtarı resmin içinde duran kilitler, birbirine iple bağlı kutular, çekiçle kırılan tahtalar.

Takıldığında dört joker var (ek yuva, kutu seçme, bomba, renk silici). Bölüm kazandıkça gold birikiyor; bununla joker, hızlandırma ya da arılara şapka alınabiliyor. Gerçek parayla satılan bir şey yok. Bitirdiğin resimler albümde duruyor.

## Çalıştırmak

Godot 4.7 gerekiyor. Depoyu klonla, `project.godot` dosyasını Godot'da içe aktar ve çalıştır.

Oyun bölümleri internetten (Supabase) indirip cihazda saklıyor. İlk açılışta bağlantı yoksa kısa bir alıştırma bölümü oynanabiliyor.

Testler [GUT](https://github.com/bitwes/Gut) ile yazıldı. PowerShell 7 ile:

```powershell
pwsh -NoProfile -File tools/test.ps1 -Import
```

Godot PATH'te değilse sonuna `-Godot 'C:\Godot\Godot.exe'` ekle.

## Depoda neler var

- `src/` oyun kodu. Kurallar `src/core/` altında, sahnelerden bağımsız.
- `tools/map_generator/` bir görselden bölüm üreten atölye. Ayrıntısı [kendi README'sinde](tools/map_generator/README.md).
- `tools/audio/make_audio.py` oyundaki bütün sesleri ve müziği üretiyor, hazır kayıt kullanılmadı.
- [docs/GDD.md](docs/GDD.md) oyun tasarımı, [decisions.md](decisions.md) teknik kararlar.

## Lisans

Kod ve görseller için açık lisans vermiyorum, bakabilirsin ama izinsiz kullanma. Baloo 2 yazı tipi [SIL OFL](art/fonts/OFL.txt) ile, GUT ve godot_mcp eklentileri kendi lisanslarıyla dağıtılıyor.
