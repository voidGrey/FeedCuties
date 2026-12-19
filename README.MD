# FeedCuties

FeedCuties, Android için geliştirilen dikey ekranlı bir mobil bulmaca oyunu prototipidir. Oyuncu, sütunlardaki kutuları sınırlı sayıdaki slota yerleştirir. Kutulardaki sevimli taşıyıcılar kendi renklerindeki kaynakları toplayıp ortak çukura götürür. Amaç, yeni yollar açacak kutuları slotlar kilitlenmeden seçmektir.

## Proje durumu

Şu anda sütun seçimi, slot yönetimi, yol bulma, hedef ayırma ve bölüm sonucu kuralları GUT testleriyle doğrulanıyor. Oynanabilir ana sahne, bölüm üretim aracı, ekonomi ve jokerler henüz geliştirme planında.

## Gereksinimler

- Godot 4.7
- Git
- Testler için PowerShell 7 (`pwsh`)

Projeyi klonladıktan sonra Godot proje yöneticisinden `project.godot` dosyasını içe aktarın. Henüz ana sahne olmadığı için projeyi çalıştırmak oynanabilir bir bölüm açmaz.

## Testleri çalıştırma

Proje kökünde PowerShell ile tüm GUT testlerini ilk içe aktarmayla birlikte çalıştırın:

```powershell
pwsh -NoProfile -File tools/test.ps1 -Import
```

Godot çalıştırılabilir dosyanız PATH üzerinde değilse yolu belirtin:

```powershell
pwsh -NoProfile -File tools/test.ps1 -Import -Godot 'C:\Godot\Godot.exe'
```

## Belgeler

- [Oyun tasarım belgesi](docs/GDD.md)
- [Dosya haritası](MAP.md)
- [Görev planı](docs/PLAN.md)
- [Görev kartları](docs/tasks/)
- [Godot proje ayarları](project.godot)
- [Test çalıştırıcısı](tools/test.ps1)
