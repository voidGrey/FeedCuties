# FeedCuties dosya haritası

| Yol | Sorumluluk |
|---|---|
| [README.MD](README.MD) | Oyun tanıtımı, kurulum ve ilk test |
| [project.godot](project.godot) · [Android](export_presets.cfg) | Godot 4.7, dikey ekran, menü, LevelDownloads, Transition, MCPRuntimeProbe ve internet izni |
| [Menü](src/menu.gd) · [LevelDownloads](src/level_downloads.gd) · [Test](tests/integration/test_level_downloads.gd) | Oyuncu ilerlemesi, 100 bölümlük paketler, çevrimdışı kayıt ve sonraki bölüme geçiş |
| [Ortak tema](art/theme.tres) · [Yazı tipi](art/fonts/OFL.txt) | Menü ve oyun arayüzünün düğme, kart, anahtar ve yazı stilleri. Renkler GreenButton, PurpleButton gibi tür çeşitleriyle seçilir |
| [transition.gd](src/transition.gd) · [motion.gd](src/motion.gd) | Sahne değişiminde kararma. Düğmelerde basma tepkisi ve pencerelerin açılış hareketi |
| [Duraklatma](scenes/pause_menu.tscn) · [Kod](src/pause_menu.gd) · [Test](tests/integration/test_pause_menu.gd) | Oyunu duraklatır, yeniden başlatma ve menü isteğini sinyalle bildirir |
| [Anahtarlar](scenes/options.tscn) · [Kod](src/options.gd) · [preferences.gd](src/preferences.gd) | Menü ve duraklatma penceresinin ortak ses, müzik ve titreşim ayarları |
| [Albüm](scenes/album.tscn) · [Kod](src/album.gd) · [mosaic_image.gd](src/core/mosaic_image.gd) · [Test](tests/integration/test_album.gd) | Tamamlanan bölümlerin hücrelerinden resim üretir ve sergiler. [Gölgelendirici](art/mosaic_picture.gdshader) oyundaki mozaik kenarlarını çizer |
| [supabase.gd](src/supabase.gd) | Oyun ve atölyenin ortak proje adresi ve yayımlanabilir istemci anahtarı |
| [Kayıt yedeği](scenes/save_backup.tscn) · [Kod](src/save_backup.gd) | Menü ayarlarından ilerlemeyi sistem dosya seçicisiyle JSON olarak yazar ve geri yükler. Kayıt biçimi LevelDownloads içindedir |
| [Mağaza](scenes/shop.tscn) · [Kod](src/shop.gd) · [Test](tests/integration/test_shop.gd) | Giriş ekranı ve hızlandırma reyonu. Cüzdan olarak LevelDownloads kullanır |
| [Süsleme odası](scenes/dressing_room.tscn) · [Kod](src/dressing_room.gd) · [looks.gd](src/looks.gd) · [Görseller](art/looks/) | Birim, şapka, zemin, kutu ve kutlama eşyalarının denenmesi ve satışı. Liste, fiyat ve kayıt biçimi looks.gd içindedir |
| [Şans makinesi](scenes/luck_machine.tscn) · [Kod](src/luck_machine.gd) · [Gövde](src/luck_cabinet.gd) · [Pencere](src/luck_reel.gd) · [Görseller](src/luck_art.gd) · [Test](tests/integration/test_luck_machine.gd) | Çevirme ekranı ve ödül canlandırmaları. Bölümden sonra ve menüden açılır |
| [Makine pencereleri](scenes/luck_popup.tscn) · [Kod](src/luck_popup.gd) · [Son şans](scenes/luck_rescue.tscn) · [Kod](src/luck_rescue.gd) | Seçimler, tur sonu sandığı, makinedeki resimler ve birleşim defteri. Kilitlenince bölüm başına bir kez açılan son çevirme |
| [luck_items.gd](src/core/luck/luck_items.gd) · [luck_spin.gd](src/core/luck/luck_spin.gd) · [luck_state.gd](src/core/luck/luck_state.gd) · [level_xp.gd](src/core/luck/level_xp.gd) · [Test](tests/unit/test_luck.gd) | Makinenin içeriği, bir çevirmenin puanı, tur, seviye ve kayıt kuralları, bölümün XP hesabı. Sahne bilmezler |
| [luck_balance.gd](tools/luck_balance.gd) | Makine sayılarının benzetimi. `-- random` veya `-- careful` ile çalışır |
| [Satın alma](scenes/purchase.tscn) · [Kod](src/purchase.gd) · [Ayarlar](supabase/migrations/202612220002_fc_economy.sql) | Oyun içindeki hız paketi satışı ve joker kullanma onayı. LevelDownloads yerel bakiyeyi, joker envanterini, makine kaydını, süsleri, ödülü ve günlük ayar önbelleğini yönetir. |
| [game_settings.tres](config/game_settings.tres) · [game_settings.gd](src/game_settings.gd) | Oyun ve atölyenin ortak birim çıkış aralığı, joker hediyesi, toplam slot sınırı ve yeni oyuncunun başlangıç bakiyesi |
| [Joker şeridi](src/joker_bar.gd) · [Hedef seçme](scenes/joker_aim.tscn) · [Kod](src/joker_aim.gd) · [Metinler](src/core/jokers.gd) · [Kural testi](tests/unit/test_jokers.gd) · [Sahne testi](tests/integration/test_joker_play.gd) | Dört jokerin düğmeleri ve hedef önizlemesi. Etkileri LevelSession ve BoxSlots uygular, main.gd hedefi hücre ve kutuya çevirir |
| [scenes/main.tscn](scenes/main.tscn) · [src/main.gd](src/main.gd) | Renkli kavşak ile açılır. [Arı](src/bee.gd) kanatlarını gidilen mesafeye göre çırpar. World altında hücre, kaynak, kutu ve taşıyıcı düğümlerini yönetir. Seçimleri ve varışları LevelSession’a iletir. HUD sonuç penceresini gösterir |
| [tests/integration/test_main.gd](tests/integration/test_main.gd) | Kutu seçimi, taşıyıcının gidiş ve dönüşü, teslimat, kilitlenme, slot ve sütun görünümü, başlangıç sahnesi, mobil ekran yönü, kutu etiketleri ve iki dikey boyutta yerleşim |
| [docs/GDD.md](docs/GDD.md) | Oynanış, bölüm üretimi ve ekonomi kuralları |
| [AGENTS.md](AGENTS.md) | Mühendislik ilkeleri, tamamlanma ölçütleri, ortak Git ve test kuralları |
| [Astra](.agents/skills/astra/SKILL.md) | Planlama, sahne tasarımı, tüm Godot editörü işlemleri, görsel doğrulama, belgeler, PR incelemesi ve birleştirme |
| [Luna](.agents/skills/luna/SKILL.md) | GDScript ve GUT test kodu, ilgili headless testler, görev PR'ı açma ve güncelleme |
| [.github/pull_request_template.md](.github/pull_request_template.md) | Kart, değişiklik ve test kanıtı için PR şablonu |
| [docs/PLAN.md](docs/PLAN.md) · [docs/tasks/](docs/tasks/) | Aktif kartlar, sıra, bağımlılıklar ve kabul ölçütleri |
| [docs/COMPLETED.md](docs/COMPLETED.md) | Tamamlanan kartların metinleri, kabul ve PR kayıtları |
| [decisions.md](decisions.md) | Teknik kararlar ve gerekçeleri |
| [tools/test.ps1](tools/test.ps1) | Headless import, tek dosya veya tam GUT koşusu |
| [src/core/level_outcome.gd](src/core/level_outcome.gd) | LevelOutcome.determine ile anlık oyun durumundan WIN, CONTINUE veya LOSS kararı |
| [tests/unit/test_level_outcome.gd](tests/unit/test_level_outcome.gd) | Teslimat, hedef atama ve kilitlenme senaryoları |
| [src/core/grid_paths.gd](src/core/grid_paths.gd) | GridPaths.reachable_sources ile kaynakları sıralar, route_to_source_neighbor ve route ile dört yönlü gidiş ve teslimat rotalarını üretir |
| [tests/unit/test_grid_paths.gd](tests/unit/test_grid_paths.gd) | Dört yönlü yürüyüş, teslimat, renk, eşit mesafe ve girdi bütünlüğü |
| [feedback.gd](src/feedback.gd) · [Test](tests/integration/test_feedback.gd) | Feedback autoload’u. Ses, müzik ve titreşimin tek çıkışı. Çok sık yinelenen sesi atlar, bütün düğmelere basma sesi verir |
| [test_touch_scroll.gd](tests/integration/test_touch_scroll.gd) | Kaydırılan alanların parmakla kayması ve hafif titreyen dokunuşun kaybolmaması |
| [make_audio.py](tools/audio/make_audio.py) · [art/audio/](art/audio/) | Bütün sesleri ve müziği sıfırdan üreten betik ve çıktıları |
| [effects.gd](src/effects.gd) | Oyun sahnesinin kısa tepkileri. Patlama, kırık, konfeti, sarsıntı |
| [victory.gd](src/victory.gd) · [picture.gdshader](art/picture.gdshader) | Kazanınca resmi çukurdan başlayarak geri getirir ve kutlar. Bitince sonuç kartı açılır |
| [Temel anlatım](scenes/coach.tscn) · [Kod](src/coach.gd) | İlk bölümde oyunu durdurmayan üç adımlık yönlendirme. Görüldü kaydı özel kutularınkiyle aynı dosyadadır |
| [src/key_badge.gd](src/key_badge.gd) | Oyun ve ilk açıklamada aynı numaralı kilit ve anahtar işaretlerini çizer. LevelSession erişim açıldığında çifti kaldırır. |
| [board_rules.gd](src/core/board_rules.gd) · [Test](tests/unit/test_boards.gd) | Tahta ve çekiç verisini gerekçesiyle denetler, çekiçleri oyun sütunlarına yerleştirir |
| [board_view.gd](src/board_view.gd) | Tahtayı, kalan canı ve çatlakları oyunda ve ilk açıklamada çizer |
| [machine_rules.gd](src/core/machine_rules.gd) · [Test](tests/unit/test_machines.gd) | Kaynak generatörü verisini gerekçesiyle denetler ve renk başına ek arı sayısını verir |
| [machine_view.gd](src/machine_view.gd) | Generatörü, kalan kapasitesini ve besleme alanını oyunda ve ilk açıklamada çizer |
| [src/core/box_slots.gd](src/core/box_slots.gd) | Kilitli ön kutu yalnızca Kutu seçici jokeriyle alınır. BoxSlots.select_column sütunun tepesini ilk boş slota taşır. Son birim çıktığında slot boşalır. Gizli yığın öndeki boşluğu sıradaki kutuyla doldurur. Son çıkışta paket kalkar. |
| [tests/unit/test_box_slots.gd](tests/unit/test_box_slots.gd) | Sütun sırası, geçersiz seçim, dolu slotlar, aynı renkli kutular, teslimat ve slotun yeniden kullanımı |
| [src/core/target_assignment.gd](src/core/target_assignment.gd) | TargetAssignment.assign_targets kaynak rezervasyonlarını ve JSON bölümlerinde her kutunun bağımsız çıkış kapasitesini gözetir. |
| [tests/unit/test_target_assignment.gd](tests/unit/test_target_assignment.gd) | Tek hedef için yarış, slot önceliği, erişim, yüklü taşıyıcılar ve kapasite |
| [src/core/carriers.gd](src/core/carriers.gd) | Carriers.collect_source ile ayrılan kaynağı toplar, deliver_to_pit ile taşıyıcıyı kaldırır |
| [tests/unit/test_carriers.gd](tests/unit/test_carriers.gd) | Toplama, açılan yol, rezervasyonlar, ters teslimat sırası ve slot yeniden kullanıldığında eski bildirimler |
| [src/core/level_data.gd](src/core/level_data.gd) | İlk lokma ve Renkli kavşak verilerini tutar, create_session ile bağımsız oturum açar |
| [src/core/level_session.gd](src/core/level_session.gd) | LevelSession.depart çıkışta kutu sayacını azaltır. Oturum seçim, toplama ve teslimat sonrasında giriş sırasını koruyarak yeni hedefler atar ve bölüm sonucunu günceller |
| [tests/unit/test_level_session.gd](tests/unit/test_level_session.gd) | Açılan yollar, ortak sınır, slot önceliği, taşıyıcı kimlikleri, geçersiz işlemler ve bölüm sonucu |
| [tests/integration/test_fixed_level.gd](tests/integration/test_fixed_level.gd) | İki bölümün çözüm ve kilitlenme sıralarını, renk dengesini ve oturum bağımsızlığını sınar |
| [tests/unit/test_project.gd](tests/unit/test_project.gd) | Proje adı ve içe aktarılan ikon kontrolü |
| [addons/gut/](addons/gut/) | GUT test bağımlılığı |
| [addons/godot_mcp/](addons/godot_mcp/) | Editör bağlantısı, yerel HTTP uç noktası http://localhost:9080/mcp |

## Bölüm atölyesi

| Dosya | Sorumluluk |
| --- | --- |
| [Özel bloklar](src/core/special_block_rules.gd) | Sabit kutuları ayırır, ardından tür başına yüzde ve adet sınırı uygular |
| [İlk karşılaşma](scenes/first_encounter.tscn) · [Cihaz kaydı](src/core/encounter_records.gd) | Görünür türlerin sırayla anlatımı, duraklatma ve cihazdaki onaylar |
| [Atölye](tools/map_generator/README.md) · [F6 sahnesi](tools/map_generator/map_generator.tscn) | Görsel yükleme, mozaik ve kutu düzenleme, oynama ve çözüm izleme |
| [generator.gd](tools/map_generator/generator.gd) | Görsel oranını koruyan mozaik üretimi, palet çıkarma, kutu üretimi ve LevelSession ile çözüm arama. `solve` çözümsüzlüğü arama sınırından ayırır |
| [box_sizes.gd](tools/map_generator/box_sizes.gd) · [trap_layout.gd](tools/map_generator/trap_layout.gd) | Renkleri 15–50 birimlik kutulara böler, çözüm sırasını bozmadan, sütun boylarını yakın tutarak tuzak payına göre dağıtır |
| [difficulty.gd](tools/map_generator/difficulty.gd) · [Panel](tools/map_generator/difficulty_panel.gd) · [Test](tests/integration/test_difficulty.gd) | Paralel varış denemeleri, rastgele ve dikkatli yapay oyuncularla kazanma oranı, tahmini süre ve zorluk hedefleri |
| [Eski bölüm örnekleri](tests/fixtures/levels/) | Uyumluluk, sahne ve yayınlama testleri için oyun kataloğundan bağımsız kayıtlar |
| [job_estimate.gd](tools/map_generator/job_estimate.gd) | Uzun işlerin kalan yüzdesi ve süresi. Pencereyi [job_panel.gd](tools/map_generator/job_panel.gd) çizer |
| [special_box_editor.gd](tools/map_generator/special_box_editor.gd) · [special_box_grid.gd](tools/map_generator/special_box_grid.gd) · [Test](tests/integration/test_special_box_editor.gd) | Özel kutular sekmesi. İlki bütün kutu türlerinin ve çekiçlerin araçlarını, ayarları, geçmişi, listeyi ve doğrulama sonucunu, ikincisi sütunların çizimini ve gezinmeyi yönetir. Kurallar special_block_rules.gd içindedir |
| [key_picker.gd](tools/map_generator/key_picker.gd) | Seçili kilidin anahtarını küçük mozaik üzerinde yerleştirir |
| [map_object_editor.gd](tools/map_generator/map_object_editor.gd) · [Test](tests/integration/test_map_object_editor.gd) | Harita nesneleri sekmesi. Tahta ve generatörlerin araçları, ayarları ve listesi. Boyama ve geçmiş canvas.gd içindedir |
| [special_presets.gd](tools/map_generator/special_presets.gd) · [Test](tests/integration/test_special_presets.gd) | Zorluğun özel türlere verdiği miktar ve ayarlar, otomatik tür seçimi. Kullanıcının ayarladığı türlere dokunmaz |
| [map_objects.gd](tools/map_generator/map_objects.gd) | Otomatik generatörleri kutulardan önce, tahta ve çekiçleri çözüm sırasına göre yerleştirir |
| [mosaic.gdshader](art/mosaic.gdshader) | Oyun sahnesindeki paletli kaynak hücrelerinin yüzey ışığı ve gölgesi |
| [level_json.gd](src/core/level_json.gd) | JSON doğrulama ve oyun bölümüne dönüştürme |
| [test_map_generator.gd](tests/integration/test_map_generator.gd) | Saydamlık, renk sınırı, iki çözüm, bozuk veri ve kayıtlı bölümün oynatılması |
| [test_combined_puzzles.gd](tests/integration/test_combined_puzzles.gd) | Altı mekaniğin birlikte çözümü, karışık varış sırası, çözümsüz örnekler, öğretici sırası ve eski bölümler |
| [palette.gd](tools/map_generator/palette.gd) | Korunan renklere göre hücre ve kutu indekslerini günceller. Panda paletini uygular. |
| [canvas.gd](tools/map_generator/canvas.gd) | Mozaik üzerinde yakınlaştırma, kaydırma, boyama, nesne araçları, geri alma ve yineleme |
| [workspace.gd](tools/map_generator/workspace.gd) | Kaynak görsel ve doğrulanmamış ayarlarla birlikte .fcmap çalışma dosyası okuma ve kaydetme |
| [editor.gd](tools/map_generator/editor.gd) · [Test](tests/integration/test_workshop.gd) | Atölyenin akışı. Panelleri kurar, belgeyi paylaştırır, üretimi, doğrulamayı, dosyaları, kısayolları ve kapanış sorusunu yönetir |
| [image_settings.gd](tools/map_generator/image_settings.gd) · [box_settings.gd](tools/map_generator/box_settings.gd) · [settings_list.gd](tools/map_generator/settings_list.gd) | Görsel ayarları, zorluk ve kutu üretim ayarları, ikisinin ortak ayar satırları |
| [mosaic_panel.gd](tools/map_generator/mosaic_panel.gd) · [palette_panel.gd](tools/map_generator/palette_panel.gd) | Boyama araçlarıyla tuval ve palet düzenleme |
| [level_document.gd](tools/map_generator/level_document.gd) | Kutu metni, elle konan yerleşimler ve oyun dosyası dönüşümleri. Arayüze bağlı değildir |
| [job_panel.gd](tools/map_generator/job_panel.gd) | Arka plan işi, ilerleme günlüğü ve iptal |
| [draft_keeper.gd](tools/map_generator/draft_keeper.gd) | Kaydedilmemiş değişikliği izler, otomatik taslağı yazar ve siler |
| [ui.gd](tools/map_generator/ui.gd) · [status_bar.gd](tools/map_generator/status_bar.gd) · [icons](tools/map_generator/icons/) | Ortak tema ve denetimler, türüne göre renkli durum çubuğu, araç simgeleri |
| [publisher.gd](tools/map_generator/publisher.gd) · [SQL](supabase/migrations/202612220001_fc_levels.sql) · [Sıralama SQL’i](supabase/migrations/202612230001_fc_reorder.sql) · [Test](tests/integration/test_publisher.gd) | Bölümler penceresi. Supabase yayıncı oturumu, yayınlama, indirme, sıra kaydı ve toplu doğrulama |
| [level_list.gd](tools/map_generator/level_list.gd) · [level_library.gd](tools/map_generator/level_library.gd) | Sürüklenerek sıralanan bölüm listesi. İndirilen dosyaların önbelleği, küçük resmi ve denetimi |
| [publisher_session.gd](tools/map_generator/publisher_session.gd) | Windows hesabına bağlı şifreli yayıncı oturumu |
