# FeedCuties dosya haritası

| Yol | Sorumluluk |
|---|---|
| [README.MD](README.MD) | Oyun tanıtımı, kurulum ve ilk test |
| [project.godot](project.godot) | Godot 4.7, dikey ekran, başlangıç sahnesi ve MCPRuntimeProbe |
| [scenes/main.tscn](scenes/main.tscn) · [src/main.gd](src/main.gd) | Renkli kavşak ile açılır. Tahtayı, slotları ve kutuları çizer, seçimleri ve taşıyıcı varışlarını LevelSession’a iletir, sonucu gösterir |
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
| [src/core/box_slots.gd](src/core/box_slots.gd) | BoxSlots.select_column sütunun tepesini ilk boş slota taşır. deliver son teslimatta slotu boşaltır. |
| [tests/unit/test_box_slots.gd](tests/unit/test_box_slots.gd) | Sütun sırası, geçersiz seçim, dolu slotlar, aynı renkli kutular, teslimat ve slotun yeniden kullanımı |
| [src/core/target_assignment.gd](src/core/target_assignment.gd) | TargetAssignment.assign_targets ile giriş sırasına göre rezervasyonları ve ortak sınırı gözeterek hedef seçer |
| [tests/unit/test_target_assignment.gd](tests/unit/test_target_assignment.gd) | Tek hedef için yarış, slot önceliği, erişim, yüklü taşıyıcılar ve kapasite |
| [src/core/carriers.gd](src/core/carriers.gd) | Carriers.collect_source ile ayrılan kaynağı toplar, deliver_to_pit ile kutuya teslim edip taşıyıcıyı kaldırır |
| [tests/unit/test_carriers.gd](tests/unit/test_carriers.gd) | Toplama, açılan yol, rezervasyonlar, ters teslimat sırası ve slot yeniden kullanıldığında eski bildirimler |
| [src/core/level_data.gd](src/core/level_data.gd) | İlk lokma ve Renkli kavşak verilerini tutar, create_session ile bağımsız oturum açar |
| [src/core/level_session.gd](src/core/level_session.gd) | LevelSession ile seçim, toplama ve teslimat sonrasında giriş sırasını koruyarak yeni hedefler atar ve bölüm sonucunu günceller |
| [tests/unit/test_level_session.gd](tests/unit/test_level_session.gd) | Açılan yollar, ortak sınır, slot önceliği, taşıyıcı kimlikleri, geçersiz işlemler ve bölüm sonucu |
| [tests/integration/test_fixed_level.gd](tests/integration/test_fixed_level.gd) | İki bölümün çözüm ve kilitlenme sıralarını, renk dengesini ve oturum bağımsızlığını sınar |
| [tests/unit/test_project.gd](tests/unit/test_project.gd) | Proje adı ve içe aktarılan ikon kontrolü |
| [addons/gut/](addons/gut/) | GUT test bağımlılığı |
| [addons/godot_mcp/](addons/godot_mcp/) | Editör bağlantısı, yerel HTTP uç noktası http://localhost:9080/mcp |
