extends PanelContainer

## Atölyenin akışı: panelleri kurar, belgeyi paylaştırır, üretim ve doğrulamayı yürütür.
const Ui := preload("res://tools/map_generator/ui.gd")
const Workspace := preload("res://tools/map_generator/workspace.gd")
const Generator := preload("res://tools/map_generator/generator.gd")
const Codec := preload("res://src/core/level_json.gd")
const Document := preload("res://tools/map_generator/level_document.gd")
const ImageSettings := preload("res://tools/map_generator/image_settings.gd")
const BoxSettings := preload("res://tools/map_generator/box_settings.gd")
const MosaicPanel := preload("res://tools/map_generator/mosaic_panel.gd")
const PalettePanel := preload("res://tools/map_generator/palette_panel.gd")
const SpecialBoxes := preload("res://tools/map_generator/special_box_editor.gd")
const MapObjects := preload("res://tools/map_generator/map_object_editor.gd")
const DifficultyPanel := preload("res://tools/map_generator/difficulty_panel.gd")
const JobPanel := preload("res://tools/map_generator/job_panel.gd")
const StatusBar := preload("res://tools/map_generator/status_bar.gd")
const Canvas := preload("res://tools/map_generator/canvas.gd")
const DraftKeeper := preload("res://tools/map_generator/draft_keeper.gd")
const Publisher := preload("res://tools/map_generator/publisher.gd")
const Game := preload("res://scenes/main.tscn")
const Palette := preload("res://tools/map_generator/palette.gd")
const SpecialPresets := preload("res://tools/map_generator/special_presets.gd")
const DEEPEST_SEARCH := 64
## Sekmelerin sırası, bir bölümü hazırlama sırasıdır.
enum Step { MOSAIC, PRODUCTION, BOXES, MAP }

var work_path := ""
var title := LineEdit.new()
var status := StatusBar.new()
var panel := VBoxContainer.new()
var tabs := TabContainer.new()
var image_settings_panel := ImageSettings.new()
var box_settings := BoxSettings.new()
var mosaic := MosaicPanel.new()
var palette_panel := PalettePanel.new()
var special_boxes := SpecialBoxes.new()
var map_objects := MapObjects.new()
var publisher := Publisher.new()
var jobs := JobPanel.new()
var difficulty_panel := DifficultyPanel.new()
var drafts := DraftKeeper.new()
var save_state := Label.new()
var leave_dialog := ConfirmationDialog.new()
## Kaydedilmemiş iş sorusu yanıtlanınca yapılacak işlem.
var _after_leaving := Callable()
var boxes := TextEdit.new()
var solutions := TextEdit.new()
var replay := OptionButton.new()
var parallel_replay := CheckBox.new()
## Bölüm belgesini taşıyan ana tuval.
var board: Canvas = mosaic.board
## İki ayar panelinin alanları tek sözlükte.
var fields := {}
var source: Image
var displayed_source: Image
## Görünen mozaiği üreten görsel ayarları.
var image_settings := {}
var busy: bool:
	get:
		return jobs.busy
var _pending_image := {}
var _after_image := -1
var _before_reduce := {}
var _priority_before_reduce := []
var _known_shared := []
## Son üretimde kullanılması istenen özel türler.
var _wanted_kinds := []
## Özel kutular sekmesinde görünen düzen doğrulanırken otomatikler yeniden dağıtılmaz.
var keep_layout := false
var verifying_layout := false
## Arama sınırına takılan doğrulama yinelenince sınır bu katsayıyla büyür.
var search_depth := 1


func _ready() -> void:
	var window := get_window()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.min_size = Vector2i(1120, 680)
	window.size = Vector2i(1360, 900)
	window.move_to_center()
	window.title = "FeedCuties  /  Bölüm atölyesi"
	window.files_dropped.connect(func(paths): _leave(_open.bind(paths[0])))
	theme = Ui.style()
	add_theme_stylebox_override("panel", Ui.surface(Ui.BACKGROUND, 12, 0))
	add_child(panel)
	panel.add_theme_constant_override("separation", 12)
	_build_header()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_stylebox_override("panel", Ui.surface(Ui.BACKGROUND, 0))
	panel.add_child(tabs)
	_build_mosaic()
	_build_production()
	_build_specials()
	for i in tabs.get_tab_count():
		tabs.set_tab_title(i, "%d · %s" % [i + 1, ["Mozaik", "Üretim", "Özel kutular", "Harita nesneleri"][i]])
		tabs.set_tab_tooltip(i, "Ctrl+%d" % (i + 1))
	tabs.tab_changed.connect(func(_index): _show_specials())
	for settings in [image_settings_panel, box_settings]:
		fields.merge(settings.fields)
		settings.changed.connect(_invalidate)
	panel.add_child(status)
	status.info("PNG, WebP veya JPG açın. Düz arka planlar otomatik ayrılır.")
	jobs.finished.connect(_on_job_finished)
	add_child(jobs)
	add_child(publisher)
	publisher.downloaded.connect(func(doc): _leave(_open_document.bind(doc)))
	_setup_drafts()


func _build_header() -> void:
	var header := Ui.row(panel, 8)
	Ui.label(header, "Bölüm adı", 14)
	title.placeholder_text = "Bölüm adı"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	save_state.add_theme_font_size_override("font_size", 13)
	save_state.mouse_filter = Control.MOUSE_FILTER_PASS
	header.add_child(save_state)
	Ui.tool_button(header, "Aç", "open", _ask_open).tooltip_text = "Görsel, çalışma (.fcmap) veya oyun bölümü (.json) açar. Ctrl+O"
	Ui.tool_button(header, "Kaydet", "save", _save_work.bind(false)).tooltip_text = "Ctrl+S"
	var more := MenuButton.new()
	more.text = "Diğer ▾"
	more.flat = false
	more.custom_minimum_size.y = 32
	more.get_popup().add_item("Farklı kaydet…   Ctrl+Shift+S")
	more.get_popup().add_item("Oyun dosyası aktar (JSON)…")
	more.get_popup().index_pressed.connect(func(index): [_save_work.bind(true), _export][index].call())
	header.add_child(more)
	Ui.tool_button(header, "Bölümler", "levels", func(): publisher.open(_publication, title.text)).tooltip_text = "Veritabanındaki bölümleri yayınlar, sıralar ve düzenler."
	Ui.tool_button(header, "Oyna", "play", _play, true).tooltip_text = "Doğrulanmış bölümü oyunda açar. F5"


func _build_mosaic() -> void:
	var body := Ui.split(tabs, false, 330)
	var sidebar := Ui.card(body, 300)
	Ui.label(sidebar, "Görsel ayarları", 18)
	Ui.scroll(sidebar).add_child(image_settings_panel)
	image_settings_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image_settings_panel.suggest_requested.connect(_suggest_tone)
	image_settings_panel.tone_applied.connect(func(caption):
		status.info("%s seçildi. Mozaiği yenilemek için görsel ayarlarını uygulayın." % caption))
	Ui.button(sidebar, "Görsel ayarlarını uygula", _pixelize, true)
	var workspace := Ui.split(body, false, 690)
	Ui.card(workspace, 370).add_child(mosaic)
	mosaic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.picked.connect(_select_brush)
	board.painted.connect(func():
		_after_paint()
		_invalidate())
	var colors := Ui.card(workspace, 214)
	colors.add_child(palette_panel)
	palette_panel.brush_selected.connect(_select_brush)
	palette_panel.colors_changed.connect(board.queue_redraw)
	palette_panel.reduce_requested.connect(_reduce)
	palette_panel.undo_requested.connect(_undo_palette)


func _build_production() -> void:
	var body := Ui.split(tabs, false, 330)
	var sidebar := Ui.card(body, 300)
	Ui.scroll(sidebar).add_child(box_settings)
	box_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(sidebar, "Kutuları üret ve doğrula", _generate.bind(true), true).tooltip_text = "Ctrl+Enter"
	var output := Ui.split(body, false, 500)
	var queue := Ui.card(output, 245)
	Ui.label(queue, "Kutu sırası", 18)
	Ui.label(queue, "Her satır bir sütun. İlk kutu solda.\nRenk × birim sayısı    ·    1x5  2x3", 13)
	Ui.text_area(queue, boxes)
	boxes.text_changed.connect(_invalidate)
	Ui.button(queue, "Sırayı doğrula", _generate.bind(false))
	var right := Ui.card(output, 245)
	right.add_child(difficulty_panel)
	Ui.label(right, "Çözüm sıraları", 18)
	Ui.label(right, "Soldan sağa sütun numaraları", 13)
	Ui.text_area(right, solutions)
	solutions.editable = false
	parallel_replay.text = "Paralel deneme"
	parallel_replay.tooltip_text = "Boş slotları hemen doldurur. Her kutu doğrulanan çözümdeki kaynaklarını toplar."
	right.add_child(parallel_replay)
	var playback := Ui.row(right)
	replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	playback.add_child(replay)
	Ui.button(playback, "Çözümü izle", _play.bind(true))


func _build_specials() -> void:
	tabs.add_child(special_boxes)
	tabs.add_child(map_objects)
	map_objects.problem_of = Document.map_problem
	map_objects.canvas.history = board.history
	map_objects.canvas.future = board.future
	map_objects.changed.connect(_on_map_changed)
	map_objects.rebuild_requested.connect(func(): _generate(true))
	map_objects.box_requested.connect(func(at):
		tabs.current_tab = Step.BOXES
		special_boxes.go_to(at))
	special_boxes.changed.connect(_on_layout_changed)
	special_boxes.production_requested.connect(func(): tabs.current_tab = Step.PRODUCTION)
	for view in [special_boxes, map_objects]:
		view.settings_changed.connect(_invalidate)
		view.verify_requested.connect(_verify_layout)
		view.tutorial_requested.connect(func(kind): $FirstEncounter.present(kind, true))


func _unhandled_key_input(event: InputEvent) -> void:
	if busy or not event is InputEventKey or not event.pressed:
		return
	if (not event.echo and _shortcut(event)) or _tab_key(event):
		get_viewport().set_input_as_handled()


func _shortcut(event: InputEventKey) -> bool:
	if event.keycode == KEY_F5:
		_play()
		return true
	if not event.ctrl_pressed:
		return false
	match event.keycode:
		KEY_S:
			_save_work(event.shift_pressed)
		KEY_O:
			_ask_open()
		KEY_ENTER, KEY_KP_ENTER:
			# Özel nesnelerde görünen düzen korunur, diğer sekmelerde kutular üretilir.
			if tabs.current_tab >= Step.BOXES:
				_verify_layout()
			else:
				_generate(true)
		KEY_1, KEY_2, KEY_3, KEY_4:
			tabs.current_tab = event.keycode - KEY_1
		_:
			return false
	return true


func _tab_key(event: InputEventKey) -> bool:
	match tabs.current_tab:
		Step.MOSAIC:
			return mosaic.handle_key(event)
		Step.BOXES:
			return special_boxes.handle_key(event)
		Step.MAP:
			return map_objects.handle_key(event)
	return false


# --- Mozaik ve palet

func _select_brush(index: int) -> void:
	mosaic.select_brush(index)
	palette_panel.show_brush(index)


func _suggest_tone() -> void:
	if not source:
		status.warn("Öneri için görsel veya kaynak içeren çalışma dosyası açın.")
		return
	image_settings_panel.apply_tone(Palette.suggest_tone(source) - 1)


func _after_paint() -> void:
	mosaic.refresh()
	# Silinen tahtanın çekiçleri hedefsiz kalmasın.
	var ids: Array = board.doc.get("boards", []).map(func(item): return item.id)
	board.doc.hammers = board.doc.get("hammers", []).filter(func(item): return item.target in ids)
	_sync_shared(special_boxes.clear_history)


func _reduce(keep: Array) -> void:
	if keep.is_empty() or busy:
		return
	var doc: Dictionary = board.doc.duplicate(true)
	if not boxes.text.strip_edges().is_empty():
		var columns := Document.read_boxes(boxes.text)
		if columns.is_empty():
			status.error("Önce kutu yazımını düzeltin.")
			return
		if not Document.boxes_fit_palette(columns, doc.palette.size()):
			status.error("Kutu rengini kontrol edin.")
			return
		doc.columns = columns
	_before_reduce = doc.duplicate(true)
	_priority_before_reduce = box_settings.priority_colors
	var priorities := []
	for color in _priority_before_reduce:
		if color in keep:
			priorities.append(keep.find(color))
	var colors := keep.map(func(i): return doc.palette[i])
	Palette.remap_colors(doc, colors, keep)
	_display(doc, true)
	box_settings.priority_colors = priorities
	status.warn("Palet %d renge indirildi. Kutuları doğrulayın veya yeniden üretin." % colors.size())


func _undo_palette() -> void:
	if not _before_reduce.is_empty():
		var priorities := _priority_before_reduce
		_display(_before_reduce)
		box_settings.priority_colors = priorities
		_invalidate()


func _pixelize(after := -1) -> void:
	if busy:
		return
	if not source:
		status.warn("Pikselleştirmek için önce bir görsel açın.")
		return
	var options := image_settings_panel.options()
	var available := int(OS.get_memory_info().get("available", 0))
	if options.side > Image.MAX_WIDTH or options.padding >= options.side / 2.0 or (available > 0 and options.side * options.side * 128 > available):
		status.error("Izgara belleğe sığmıyor veya kenar boşluğu çok geniş.")
		return
	_pending_image = options
	_after_image = after
	_begin("Görsel işleniyor", Generator.pixelize.bind(source, options.side, 24 if options.panda else options.colors, options.tolerance if options.cutout else -1, options, jobs.generator))


func _image_ready(doc: Dictionary) -> void:
	var options := _pending_image
	_pending_image = {}
	if doc.is_empty():
		status.error("Kaynak kalmadı. Toleransı azaltın veya arka plan ayırmayı kapatın.")
		return
	doc.version = 1
	image_settings = options
	doc.columns = []
	doc.solutions = []
	if options.panda:
		Palette.panda(doc)
	var priorities := []
	if source == displayed_source:
		_carry_over(doc, options)
		var chosen := box_settings.priority_colors
		if chosen.size() == board.doc.palette.size():
			priorities = range(doc.palette.size())
		else:
			for color in chosen:
				var next: int = doc.palette.find(board.doc.palette[color])
				if next >= 0 and next not in priorities:
					priorities.append(next)
	displayed_source = source
	board.fit()
	_display(doc)
	box_settings.priority_colors = priorities
	if _after_image >= 0:
		_generate(_after_image == 1)
		return
	status.success("Mozaik hazır. Renkleri düzenleyin, ardından Üretim sekmesinde kutuları üretin.")


## Aynı görsel yeniden işlenince elle konanlar, kilitli renkler ve özel ayarlar korunur.
func _carry_over(doc: Dictionary, options: Dictionary) -> void:
	var old := board.doc
	var fixed := func(item): return item.get("fixed", false)
	doc.special_types = old.get("special_types", [])
	doc.special_blocks = old.get("special_blocks", {})
	doc.manual_specials = Document.manual_placements(old)
	doc.boards = old.get("boards", []).filter(fixed)
	doc.hammers = old.get("hammers", []).filter(fixed)
	Palette.restore_locks(doc, old, 4 if options.panda else options.colors)
	doc.machines = []
	for item in old.get("machines", []).filter(fixed):
		var machine: Dictionary = item.duplicate(true)
		machine.color = Palette.nearest(doc.palette, old.palette[item.color])
		if machine.y < doc.cells.size() and machine.x < doc.cells[0].size():
			doc.cells[machine.y][machine.x] = -1
		doc.machines.append(machine)


# --- Belge

func _display(doc: Dictionary, can_undo := false) -> void:
	if not can_undo:
		_before_reduce = {}
	if not doc.has("locks"):
		doc.locks = []
	Document.ensure_kinds(doc)
	board.doc = doc
	board.brush = 0
	board.forget()
	board.queue_redraw()
	mosaic.refresh()
	palette_panel.present(doc, can_undo)
	box_settings.palette = doc.palette
	keep_layout = false
	special_boxes.clear_history()
	_known_shared = _shared(doc)
	boxes.text = Document.box_text(doc.columns)
	_show_specials()
	_forget_solutions()


func _forget_solutions() -> void:
	solutions.text = ""
	replay.clear()
	search_depth = 1
	special_boxes.report(SpecialBoxes.Verdict.STALE)
	difficulty_panel.clear()


func _invalidate() -> void:
	if board.doc.is_empty():
		return
	board.doc.solutions = []
	board.doc.erase("measured")
	_forget_solutions()
	mosaic.refresh()
	status.warn("Değişiklikleri doğrulayın veya kutuları yeniden üretin.")


func _on_map_changed() -> void:
	_after_paint()
	board.queue_redraw()
	_invalidate()
	map_objects.refresh()


func _on_layout_changed() -> void:
	keep_layout = true
	_sync_shared(board.forget)
	_invalidate()
	status.warn("Düzen değişti. Görünen sırayı yeniden doğrulayın.")


# Çekiçler ve anahtarlar iki sekmede de değişir. Diğer sekmenin eski geçmişi onları geri getirmesin.
func _sync_shared(forget: Callable) -> void:
	var shared := _shared(board.doc)
	if shared != _known_shared:
		_known_shared = shared
		forget.call()


func _shared(doc: Dictionary) -> Array:
	return [doc.get("hammers", []).duplicate(true), Canvas.keys_of(doc)]


## Sekme kutu metnini izler. Metin değiştiyse yalnızca sabit yerleşimler yeni kutulara taşınır.
func _show_specials() -> void:
	var on_map := map_objects.is_visible_in_tree()
	if not on_map and not special_boxes.is_visible_in_tree():
		return
	var doc := board.doc
	var issue := _place_typed_boxes()
	if on_map:
		map_objects.open(doc)
	elif not issue.is_empty():
		special_boxes.open({}, issue)
	elif doc.is_empty() or (boxes.text.strip_edges().is_empty() and not Document.same_boxes(doc, [])):
		special_boxes.open({})
	else:
		special_boxes.open(doc)


# Kutu metni değiştiyse belgeyi günceller. Uygulanamayan metnin nedenini döndürür.
func _place_typed_boxes() -> String:
	var doc := board.doc
	if doc.is_empty() or boxes.text.strip_edges().is_empty():
		return ""
	var columns := Document.read_boxes(boxes.text)
	if not Document.same_boxes(doc, columns):
		special_boxes.clear_history()
		if columns.is_empty() or not Document.boxes_fit_palette(columns, doc.palette.size()) \
				or columns.any(func(column): return column.any(func(box): return box.remaining < 1)):
			return "Kutu metni okunamadı. Üretim sekmesinde kutu sırasını düzeltin."
		var placed := Document.place_fixed(doc, columns)
		if placed.is_empty():
			return "Elle konan yerleşimler kutu metnine uymuyor. Metni düzeltin veya kutuları yeniden üretin."
		doc.columns = placed
		doc.erase("manual_specials")
		keep_layout = false
	return ""


func _open_document(doc: Dictionary) -> void:
	if busy:
		status.warn("İşlem devam ediyor. Bitince bölümü tekrar aç.")
		return
	work_path = ""
	image_settings = {}
	source = null
	displayed_source = null
	board.fit()
	title.text = doc.name
	image_settings_panel.reset_tones()
	if doc.get("settings") is Dictionary:
		var saved := {}
		for key in doc.settings:
			if doc.settings[key] is float or doc.settings[key] is bool:
				saved[key] = doc.settings[key]
		if image_settings_panel.tone_problem(saved).is_empty():
			image_settings_panel.write(saved)
	fields.side.value = maxi(doc.cells.size(), doc.cells[0].size())
	box_settings.load_document(doc)
	if not doc.get("solutions") is Array:
		doc.solutions = []
	Document.import_specials(doc)
	_display(doc)
	drafts.mark_saved()
	_generate(false)


# --- Üretim ve doğrulama

func _generate(rebuild: bool, keep := keep_layout) -> void:
	if busy or board.doc.is_empty():
		status.warn("Önce bir görsel açın.")
		return
	var options := box_settings.values()
	options.merge(image_settings_panel.options())
	options.special_types = board.doc.get("special_types", []).duplicate()
	options.special_blocks = board.doc.get("special_blocks", {}).duplicate(true)
	options.manual_placements = Document.manual_placements(board.doc)
	options.priority_colors = box_settings.priority_colors.duplicate()
	options.goal = box_settings.goal()
	if options.slots > Image.MAX_WIDTH or options.columns > Image.MAX_WIDTH:
		status.error("Slot veya sütun sayısı Godot'un görüntü genişliğini aşıyor.")
		return
	if rebuild and box_settings.special.button_pressed and box_settings.special_mode.selected == 1 and box_settings.chosen_kinds().is_empty():
		status.error("Özel kutular için en az bir tür işaretleyin veya otomatik seçimi kullanın.")
		return
	if source and image_settings_panel.options() != image_settings:
		_pixelize(int(rebuild))
		return
	var doc := board.doc.duplicate(true)
	doc.name = title.text
	doc.slots = options.slots
	doc.parallel = options.parallel
	doc.visible = options.visible
	if rebuild and options.min_units > options.units:
		status.error("Minimum birim sayısı azami birim sayısını aşamaz.")
		return
	if doc.cells.all(func(row): return row.count(-1) == row.size()):
		status.error("En az bir kaynak gerekli.")
		return
	_wanted_kinds = []
	if rebuild:
		_fill_specials(doc, options)
	else:
		var typed := Document.read_boxes(boxes.text)
		options.keep_layout = keep and Document.same_boxes(board.doc, typed)
		if not options.keep_layout:
			doc.columns = typed
		var issue := Document.map_problem(doc)
		if not issue.is_empty():
			status.error(issue)
			return
		if Codec.decode(doc).is_empty():
			status.error("Kutu biçimini ve her rengin toplam birim sayısını kontrol edin. Generatör kapasitesi de arı ister.")
			return
		options.columns = doc.columns.size()
	verifying_layout = options.get("keep_layout", false)
	jobs.generator.search_depth = search_depth
	_begin("Kutular hazırlanıyor" if rebuild else "Kutu sırası doğrulanıyor", jobs.generator.generate.bind(doc, options, rebuild))


# Hazır ayar kopyaya yazılır. Üretim başarısız olursa açık belgenin ayarları değişmez.
func _fill_specials(doc: Dictionary, options: Dictionary) -> void:
	SpecialPresets.clear(options.special_blocks)
	if box_settings.special.button_pressed:
		var rng := RandomNumberGenerator.new()
		if options.seed > 0:
			rng.seed = options.seed
		var fixed := func(item): return item.get("fixed", false)
		var placed: Array = options.manual_placements.map(func(item): return item.type)
		for key in {"boards": "board", "machines": "machine"}:
			if doc.get(key, []).any(fixed):
				placed.append({"boards": "board", "machines": "machine"}[key])
		var units := 0
		for row in doc.cells:
			units += row.size() - row.count(-1)
		var boxes := ceili(units * 2.0 / (options.min_units + options.units))
		_wanted_kinds = SpecialPresets.fill(options.special_blocks, box_settings.preset.text, box_settings.chosen_kinds(), placed, boxes, rng)
	doc.special_blocks = options.special_blocks


func _special_summary(doc: Dictionary) -> String:
	var counts := SpecialPresets.counts(doc)
	var used := PackedStringArray()
	var missing := PackedStringArray()
	for kind in _wanted_kinds:
		var amount: int = counts.get(kind, 0)
		if amount > 0:
			used.append("%s %d" % [SpecialPresets.KINDS[kind], amount])
		else:
			missing.append(SpecialPresets.KINDS[kind])
	var text := "" if used.is_empty() else "  ·  Özel: " + ", ".join(used)
	return text if missing.is_empty() else text + "  ·  Yer bulunamadı: " + ", ".join(missing)


func _verify_layout() -> void:
	_generate(false, true)
	# Arama başlamadıysa nedeni sekmede de göster.
	if not busy:
		special_boxes.report(SpecialBoxes.Verdict.FAILED, status.text)


func _begin(caption: String, work: Callable) -> void:
	panel.process_mode = Node.PROCESS_MODE_DISABLED
	if not jobs.start(caption, work):
		panel.process_mode = Node.PROCESS_MODE_INHERIT
		_pending_image = {}
		status.error("Arka plan işlemi başlatılamadı.")


func _on_job_finished(result: Variant, stopped: bool) -> void:
	panel.process_mode = Node.PROCESS_MODE_INHERIT
	if stopped or not result is Dictionary:
		_pending_image = {}
		if stopped:
			status.warn("İşlem iptal edildi.")
		else:
			status.error("İşlem başarısız oldu.")
	elif not _pending_image.is_empty():
		_image_ready(result)
	else:
		_finish(result)


func _finish(doc: Dictionary) -> void:
	var kept := verifying_layout
	verifying_layout = false
	if doc.has("generation_error"):
		var reason := str(doc.generation_error)
		if doc.get("search_limited", false) and search_depth < DEEPEST_SEARCH:
			search_depth *= 4
			reason += " Yeniden denersen %d kat derin aranır." % search_depth
		status.error(reason)
		special_boxes.report(SpecialBoxes.Verdict.FAILED, reason)
		return
	if doc.is_empty():
		status.error("Sınır içinde yeterli çözüm bulunamadı. Sütun veya deneme sayısını artırın.")
		special_boxes.report(SpecialBoxes.Verdict.FAILED, status.text)
		return
	doc.erase("manual_specials")
	# Görünen düzen doğrulandıysa kutular değişmez, geri alma geçmişi geçerli kalır.
	var steps := special_boxes.history() if kept else []
	_display(doc)
	if kept:
		keep_layout = true
		special_boxes.restore_history(steps)
	doc.difficulty = box_settings.preset.selected
	var lines := PackedStringArray()
	for order in doc.solutions:
		replay.add_item("Sıra %d" % (lines.size() + 1))
		lines.append("  ".join(order.map(func(col): return str(col + 1))))
	solutions.text = "\n\n".join(lines)
	status.success("%d sıra tek tek seçimle doğrulandı. Paralel denemede hedef sırası değişebilir.%s" % [lines.size(), _special_summary(doc)])
	difficulty_panel.present(doc, box_settings.preset.text)
	if not lines.is_empty():
		special_boxes.report(SpecialBoxes.Verdict.SOLVED, "Doğrulandı · %d çözüm sırası bulundu." % lines.size())


## Dışa aktarımdan önce çözümü oynatarak denetler. `preview` seçili sıranın kaydını alır.
func _verified(preview = null) -> bool:
	if busy or solutions.text.is_empty() or title.text.strip_edges().is_empty():
		status.warn("Bölüm adını girin ve önce kutuları doğrulayın.")
		return false
	board.doc.name = title.text.strip_edges()
	var export := Document.game_export(board.doc)
	var issue := Document.map_problem(export)
	if not issue.is_empty():
		status.error(issue)
		return false
	var doc := Codec.decode(export)
	if doc.is_empty() or doc.get("solutions", []).is_empty():
		status.error("Bölüm verisini, anahtar hücrelerini, benzersiz çift ID’lerini ve çözümü kontrol edin.")
		return false
	for index in doc.solutions.size():
		var order = doc.solutions[index]
		var record: bool = preview != null and index == replay.selected
		if record:
			preview.merge(Codec.to_level(doc))
		if not order is Array or not Generator.wins(doc, order, null, preview if record else {}):
			status.error("Çözüm güncel değil. Kutuları yeniden doğrulayın.")
			return false
	return true


func _publication() -> Dictionary:
	return Codec.decode(Document.game_export(board.doc)) if _verified() else {}


# --- Dosyalar

func _file_dialog(mode: FileDialog.FileMode, filters: Array, action: Callable, file_name := "") -> void:
	if busy:
		return
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = mode
	dialog.filters = PackedStringArray(filters)
	add_child(dialog)
	dialog.current_dir = work_path.get_base_dir() if work_path else ProjectSettings.globalize_path("res://levels")
	if file_name:
		dialog.current_file = file_name
	dialog.file_selected.connect(action)
	dialog.visibility_changed.connect(func():
		if not dialog.visible:
			dialog.queue_free())
	dialog.popup_centered_ratio(0.75)


func _ask_open() -> void:
	_file_dialog(FileDialog.FILE_MODE_OPEN_FILE, ["*.fcmap,*.json,*.png,*.webp,*.jpg,*.jpeg ; Görsel, çalışma veya bölüm",
		"*.png,*.webp,*.jpg,*.jpeg ; Görsel", "*.fcmap ; Düzenlenebilir çalışma", "*.json ; Oyun bölümü"], func(path): _leave(_open.bind(path)))


func _file_name(extension: String) -> String:
	return title.text.validate_filename().left(96) + extension


func _open(path: String) -> void:
	if busy:
		return
	match path.get_extension().to_lower():
		"fcmap":
			_read_work(path)
		"json":
			var doc := Codec.decode(JSON.parse_string(FileAccess.get_file_as_string(path)))
			if doc.is_empty():
				status.error("Geçersiz JSON. Izgara, palet ve kutu toplamlarını kontrol edin.")
				return
			_open_document(doc)
		_:
			var image := Image.load_from_file(path)
			if image == null or image.is_empty():
				status.error("Görsel okunamadı.")
				return
			work_path = ""
			drafts.mark_new()
			source = image
			title.text = path.get_file().get_basename()
			tabs.current_tab = Step.MOSAIC
			_pixelize()


func _save_work(as_copy: bool) -> void:
	if busy or board.doc.is_empty():
		status.warn("Önce bir görsel veya çalışma açın.")
		return
	_after_leaving = Callable()
	_choose_and_write(as_copy)


func _choose_and_write(as_copy := false) -> void:
	if work_path.is_empty() or as_copy:
		_file_dialog(FileDialog.FILE_MODE_SAVE_FILE, ["*.fcmap ; Düzenlenebilir çalışma"], _write_work, _file_name(".fcmap"))
	else:
		_write_work(work_path)


## Çalışma dosyasına yazılan her şey, kaynak görsel dışında.
func _work_data() -> Dictionary:
	var settings := image_settings_panel.options()
	settings.merge(box_settings.values())
	settings.priority_colors = box_settings.priority_colors
	settings.special_preset = box_settings.special_choice()
	var doc := {"cells": board.doc.cells, "palette": board.doc.palette, "locks": board.doc.locks,
		"special_blocks": board.doc.get("special_blocks", {}), "special_types": board.doc.get("special_types", []),
		"manual_specials": Document.manual_placements(board.doc)}
	for key in Document.MAP_LISTS:
		doc[key] = board.doc.get(key, [])
	return {"title": title.text, "settings": settings, "applied": image_settings, "doc": doc,
		"boxes": boxes.text, "difficulty": box_settings.preset.selected,
		"colors": image_settings_panel.color_mode.selected,
		"background": image_settings_panel.background_mode.selected,
		"parallel_replay": parallel_replay.button_pressed}


func _write_work(path: String) -> void:
	if path.get_extension().to_lower() != "fcmap":
		path += ".fcmap"
	if Workspace.save(path, _work_data(), displayed_source):
		work_path = path
		drafts.mark_saved()
		status.success("Çalışma kaydedildi  ·  " + path)
		var next := _after_leaving
		_after_leaving = Callable()
		if next.is_valid():
			next.call()
	else:
		status.error("Çalışma kaydedilemedi. Dosya izinlerini kontrol edin.")


func _read_work(path: String) -> bool:
	var data := Workspace.read(path)
	if data.is_empty():
		status.error("Çalışma dosyası okunamadı.")
		return false
	var priorities: Variant = box_settings.read_priority(data.settings, data.doc.palette.size())
	if priorities == null:
		status.error("Geçersiz renk önceliği.")
		return false
	for issue in [box_settings.problem(data.settings), image_settings_panel.problem(data.settings),
			image_settings_panel.tone_problem(data.applied)]:
		if not issue.is_empty():
			status.error(issue)
			return false
	for entry in [["difficulty", BoxSettings.PRESETS], ["colors", ImageSettings.COLORS], ["background", ImageSettings.BACKGROUNDS]]:
		if not Codec._integer(data.get(entry[0]), 0, entry[1].size() - 1):
			status.error("Geçersiz hazır ayar.")
			return false
	box_settings.apply_preset(int(data.difficulty))
	box_settings.write(data.settings)
	box_settings.write_special(data.settings.get("special_preset"))
	image_settings_panel.select_modes(int(data.colors), int(data.background))
	image_settings_panel.write(data.settings)
	parallel_replay.button_pressed = data.get("parallel_replay", false) == true
	source = data.image
	displayed_source = source
	image_settings = data.applied
	for key in image_settings:
		if image_settings[key] is float:
			image_settings[key] = int(image_settings[key])
	work_path = path
	title.text = data.title
	board.fit()
	_display(data.doc)
	box_settings.priority_colors = priorities
	boxes.text = data.boxes
	_show_specials()
	drafts.mark_saved()
	if boxes.text.strip_edges().is_empty():
		status.info("Kutu sırası boş. Üretim sekmesinde Kutuları üret ve doğrula seç.")
	else:
		status.info("Çalışma açıldı. Üretim sekmesinde Sırayı doğrula seç.")
	return true


func _export() -> void:
	if _verified():
		_file_dialog(FileDialog.FILE_MODE_SAVE_FILE, ["*.json ; Bölüm"], _save, _file_name(".json"))


func _save(path: String) -> void:
	if not _verified():
		return
	if path.get_extension().to_lower() != "json":
		path += ".json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		status.error("Dosya açılamadı.")
		return
	file.store_string(JSON.stringify(Document.game_export(board.doc), "\t"))
	file.flush()
	if file.get_error() == OK:
		status.success("Oyun dosyası kaydedildi  ·  " + path)
	else:
		status.error("Kaydetme başarısız.")


# --- Kaydedilmemiş iş

func _setup_drafts() -> void:
	drafts.data_of = func(): return {} if board.doc.is_empty() else _work_data().merged({"work_path": work_path})
	drafts.image_of = func(): return displayed_source
	drafts.state_changed.connect(_show_save_state)
	add_child(drafts)
	leave_dialog.title = "Kaydedilmemiş değişiklikler"
	leave_dialog.dialog_text = "Bu çalışmada kaydedilmemiş değişiklikler var."
	leave_dialog.ok_button_text = "Kaydet"
	leave_dialog.cancel_button_text = "Vazgeç"
	leave_dialog.add_button("Kaydetmeden devam et", true, "discard")
	leave_dialog.confirmed.connect(_choose_and_write)
	leave_dialog.canceled.connect(func(): _after_leaving = Callable())
	leave_dialog.custom_action.connect(func(_name):
		leave_dialog.hide()
		drafts.discard()
		var next := _after_leaving
		_after_leaving = Callable()
		next.call())
	add_child(leave_dialog)
	# Testlerde veya başka bir sahnenin içindeyken kapanışa ve taslağa karışmaz.
	if get_tree().current_scene == self:
		get_tree().auto_accept_quit = false
		drafts.start()
		if drafts.has_draft():
			_offer_draft()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and get_tree().current_scene == self:
		_leave(get_tree().quit)


## Kaydedilmemiş iş yoksa işlemi hemen yapar, varsa önce sorar.
func _leave(action: Callable) -> void:
	if not drafts.is_unsaved():
		action.call()
		return
	_after_leaving = action
	leave_dialog.popup_centered()


func _show_save_state() -> void:
	save_state.text = "●  Kaydedilmedi" if drafts.unsaved else ("Kaydedildi" if work_path else "")
	save_state.add_theme_color_override("font_color", Color("ffcf5c" if drafts.unsaved else "8fa3ba"))
	save_state.tooltip_text = "Otomatik taslak · %s" % drafts.drafted_at if drafts.drafted_at else ""
	get_window().title = ("● " if drafts.unsaved else "") + "FeedCuties  /  Bölüm atölyesi"


func _offer_draft() -> void:
	var offer := ConfirmationDialog.new()
	offer.title = "Taslak bulundu"
	var time := Time.get_datetime_string_from_unix_time(int(FileAccess.get_modified_time(drafts.path)) + int(Time.get_time_zone_from_system().bias) * 60, true)
	offer.dialog_text = "Atölye son kez kaydedilmeden kapanmış.\n%s tarihli otomatik taslak geri yüklensin mi?" % time.left(16)
	offer.ok_button_text = "Geri yükle"
	offer.cancel_button_text = "Taslağı sil"
	offer.confirmed.connect(_restore_draft)
	offer.get_cancel_button().pressed.connect(drafts.discard)
	offer.visibility_changed.connect(func():
		if not offer.visible:
			offer.queue_free())
	add_child(offer)
	offer.popup_centered()


func _restore_draft() -> void:
	var saved: Variant = Workspace.read(drafts.path).get("work_path", "")
	# Okuma taslağı siler, kayıt tamamlanana kadar kopyası yeniden yazılır.
	if not _read_work(drafts.path):
		return
	work_path = saved if saved is String else ""
	drafts.mark_new()
	drafts.check()
	status.info("Taslak geri yüklendi. Kalıcı olması için kaydedin.")


# --- Deneme

func _play(automatic := false) -> void:
	var preview := {}
	if not _verified(preview if automatic else null):
		return
	var window := Window.new()
	window.title = board.doc.name
	window.size = Vector2i(360, 700)
	window.content_scale_size = window.size
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.exclusive = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var game := Game.instantiate()
	game.setup_preview(preview if automatic else Codec.to_level(board.doc))
	window.add_child(game)
	window.popup_centered(Vector2i(360, 700))
	if automatic:
		game.set_process_input(false)
		var order: Array = board.doc.solutions[replay.selected]
		if not await _play_order(game, order, parallel_replay.button_pressed) and is_instance_valid(game):
			status.error("Kayıtlı seçim uygulanamadı. Kutuları yeniden doğrulayın.")


func _play_order(game, order: Array, parallel: bool) -> bool:
	for col in order:
		while is_instance_valid(game) and (get_tree().paused or game.is_in_motion()):
			if not get_tree().paused and parallel and game.can_play_column(col):
				break
			await get_tree().process_frame
		if not is_instance_valid(game) or not game.play_column(col):
			return false
	while is_instance_valid(game) and game.is_in_motion():
		await get_tree().process_frame
	return is_instance_valid(game) and game.has_won()
