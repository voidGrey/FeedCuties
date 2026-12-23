extends PanelContainer

const GAME_SETTINGS := preload("res://config/game_settings.tres")

const Workspace := preload("res://tools/map_generator/workspace.gd")
var work_path := ""
const Generator := preload("res://tools/map_generator/generator.gd")
const Codec := preload("res://src/core/level_json.gd")
const MachineRules := preload("res://src/core/machine_rules.gd")
const BoardRules := preload("res://src/core/board_rules.gd")
const SpecialBlockRules := preload("res://src/core/special_block_rules.gd")
const SpecialBoxes := preload("res://tools/map_generator/special_box_editor.gd")
const Canvas := preload("res://tools/map_generator/canvas.gd")
const Game := preload("res://scenes/main.tscn")
const Palette := preload("res://tools/map_generator/palette.gd")
const TONE_KEYS := ["saturation", "contrast", "brightness", "warmth", "shadows", "highlights"]
const TONES := [
	["Canlı çizim", Generator.Sampling.DOMINANT, {"saturation": 105, "contrast": 105}],
	["Pastel", Generator.Sampling.LANCZOS, {"saturation": 125, "contrast": 110}],
	["Nötr", Generator.Sampling.LANCZOS, {}],
	["Belirgin kontur", Generator.Sampling.OUTLINE, {"contrast": 108, "shadows": -12}],
	["Yumuşak boya", Generator.Sampling.BOX, {"saturation": 118, "shadows": 18}],
	["Piksel çizim", Generator.Sampling.POINT, {"contrast": 110, "saturation": 112}],
	["Sıcak ışık", Generator.Sampling.DOMINANT, {"warmth": 32, "brightness": 6, "highlights": 10}],
	["Buz mavisi", Generator.Sampling.OUTLINE, {"warmth": -36, "shadows": 12}],
	["Mat baskı", Generator.Sampling.TRILINEAR, {"saturation": 90, "contrast": 115, "highlights": -18}],
]
const COLORS := {
	"Dengeli": [10, 15], "Az renk": [6, 23], "İnce tonlar": [20, 6],
	"Panda · 4 renk": [4, 6],
}
const BACKGROUNDS := {
	"Düz zemin": [true, true, 58, 55, 45, 0],
	"Hafif gölge": [true, true, 78, 42, 55, 1],
	"Hassas kenar": [true, true, 20, 70, 25, 1],
	"Orijinal kadraj": [false, false, 0, 55, 45, 0],
}
const PRESETS := {
	"Easy": [5, 5, 4, 16, 10, 2, 0, 4],
	"Normal": [4, 4, 3, 24, 30, 1, 20, 8],
	"Hard": [3, 4, 2, 32, 50, 1, 45, 16],
	"Extreme": [2, 3, 1, 40, 70, 1, 75, 32],
}
const DIFFICULTY := ["slots", "columns", "visible", "units", "cover", "minimum", "shuffle", "lookahead"]
const FIELDS := {
	"side": ["Uzun kenar", 40, "Kenar boşluğu dahil hücre sayısı. Kısa kenar görselin oranına göre hesaplanır."],
	"colors": ["En fazla renk", 10, "Görselden çıkarılacak farklı kaynak rengi sayısının üst sınırı."],
	"merge": ["Ton birleştirme %", 15, "Artırınca birbirine yakın tonlar tek renge dönüşür. 0 en ince farkları korur."],
	"saturation": ["Doygunluk %", 100, "0 gri tonlar, 100 özgün renkler. Artırınca renkler canlanır."],
	"contrast": ["Kontrast %", 100, "100 özgün kontrast. Artırınca koyu çizgiler ve açık alanlar belirginleşir."],
	"brightness": ["Parlaklık", 0, "Tüm renkleri açar veya koyulaştırır."],
	"warmth": ["Sıcaklık", 0, "Pozitif değerler kırmızıyı, negatif değerler maviyi güçlendirir."],
	"shadows": ["Gölgeler", 0, "Koyu tonları açar veya derinleştirir."],
	"highlights": ["Açık tonlar", 0, "Aydınlık bölgeleri açar veya kısar."],
	"tolerance": ["Zemin toleransı", 58, "Zemin renginden izin verilen kanal farkı (0–255). Gölge kalıyorsa artırın."],
	"border": ["Kenar benzerliği %", 55, "Kenarın en az bu kadarı aynı renkteyse arka plan temizlenir. Düşük değer daha agresiftir."],
	"alpha": ["Opaklık eşiği %", 45, "Bu değerin altında kalan yarı saydam pikseller boş hücre olur."],
	"padding": ["Kenar boşluğu", 0, "Şeklin her tarafında bırakılacak boş hücre sayısı."],
	"slots": ["Aktif kutu yeri", 4, "Aynı anda çalışabilecek kutu sayısı."],
	"parallel": ["Aynı anda yola çıkan", 3, "Her kutudan aynı anda kaynağa gidebilen birim sayısı. Dönenler sayılmaz."],
	"columns": ["Kutu sütunu", 4, "Alt bölümde yan yana duran kutu kuyruklarının sayısı."],
	"visible": ["Görünen sıra", 3, "Her sütunda öndeki kutu dahil kaç sıra gösterileceği."],
	"min_units": ["Kutudaki minimum birim", 12, "Erişilebilir kaynak bu sayıdan azsa kutu küçülür."],
	"units": ["Kutudaki azami birim", 24, "Kutu miktarı minimum ve azami değerler arasında rastgele seçilir."],
	"cover": ["Üst üste dizme %", 30, "Üretilen kutunun bir öncekiyle aynı sütuna eklenme olasılığı."],
	"shuffle": ["Renk karıştırma %", 20, "Uygun bir seçimde ilerideki farklı bir rengi öne alma olasılığı. Öncelik henüz açılmamış renklerde. 0 kapatır."],
	"lookahead": ["Öne alma (hamle)", 8, "Bir kutunun çözüm sırasındaki yerinden en fazla kaç hamle önce sunulabileceği."],
	"blocked_bias": ["Bekleyen kutu tercihi %", 80, "Öne alma sırasında önce hiç çalışamayan, sonra kısmen çalışabilen kutuları tercih etme olasılığı. 0 tüm uygun renklerden rastgele seçer."],
	"minimum": ["İstenen çözüm sayısı", 1, "Kaydetmeden önce bulunması gereken farklı jokersiz sütun sıraları."],
	"attempts": ["Arama denemesi", 24, "Yeterli çözüm bulunamazsa kaç denemeden sonra durulacağı."],
	"seed": ["Üretim tohumu", 0, "Aynı pozitif sayı ve aynı ayarlarla aynı dizilimi üretin. 0 rastgele seçer."],
}
var board := Canvas.new()
var fields := {}
var title := LineEdit.new()
var status := Label.new()
var summary := Label.new()
var palette := HFlowContainer.new()
const LOCK := preload("res://tools/map_generator/lock.svg")
const UNLOCK := preload("res://tools/map_generator/unlock.svg")
var displayed_source: Image
var keep_button: Button
var previous := {}
var previous_priority := []
var priority_colors := []
var color_menu := MenuButton.new()
const MIX_PRESETS := {"Kapalı": [0, 8, 80], "Hafif": [20, 8, 80],
	"Dengeli": [45, 12, 60], "Yoğun": [75, 16, 80]}
var undo_button: Button
var color_mode := OptionButton.new()
var sampling := OptionButton.new()
var background_mode := OptionButton.new()
var boxes := TextEdit.new()
var solutions := TextEdit.new()
var source: Image
var cutout := CheckBox.new()
var trim := CheckBox.new()
var defaults := {}
var image_settings := {}
var worker := Thread.new()
var generator := Generator.new()
var panel := VBoxContainer.new()
var busy := false
var job_started := 0
var job_options := {}
var next_action := -1
var activity: VBoxContainer
var meter := ProgressBar.new()
var activity_text := Label.new()
var journal := RichTextLabel.new()
var cancel_button: Button
var stage := ""
var last_report := -1
var progress_overlay: ColorRect
var zoom_label := Label.new()
var tool_buttons := []
var paint_undo: Button
var preset := OptionButton.new()
var replay := OptionButton.new()
var special_kind := OptionButton.new()
var special_percent := SpinBox.new()
var key_x := SpinBox.new()
var key_y := SpinBox.new()
var key_id := SpinBox.new()
var stack_min := SpinBox.new()
var stack_max := SpinBox.new()
var stack_count := CheckBox.new()
var tabs := TabContainer.new()
var special_boxes := SpecialBoxes.new()
## Özel kutular sekmesinde görünen düzen doğrulanırken otomatikler yeniden dağıtılmaz.
var keep_layout := false
var verifying_layout := false
## Arama sınırına takılan doğrulama yinelenince sınır bu katsayıyla büyür.
var search_depth := 1
const DEEPEST_SEARCH := 64
var machine_place: Button
var machine_area: Button
var machine_id := SpinBox.new()
var machine_color := SpinBox.new()
var machine_capacity := SpinBox.new()
var machine_min := SpinBox.new()
var machine_max := SpinBox.new()
var machine_reach := SpinBox.new()
var board_paint: Button
var board_id := SpinBox.new()
var board_hp := SpinBox.new()
var board_min := SpinBox.new()
var board_max := SpinBox.new()
var board_size := SpinBox.new()
var hammer_column := SpinBox.new()
var hammer_row := SpinBox.new()
var special_limit := SpinBox.new()
var special_target := OptionButton.new()
var special_summary := Label.new()
var _loading_special_settings := false
var parallel_replay := CheckBox.new()
var paint_hint := Label.new()


func _ready() -> void:
	var window := get_window()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.min_size = Vector2i(1120, 680)
	window.size = Vector2i(1360, 900)
	window.move_to_center()
	window.title = "FeedCuties  /  Bölüm atölyesi"
	window.files_dropped.connect(func(paths): _open(paths[0]))
	_style_controls()
	var style := _surface("10141d", 12, 0)
	add_theme_stylebox_override("panel", style)
	add_child(panel)
	panel.add_theme_constant_override("separation", 14)
	var header := _row(panel)
	_label(header, "FeedCuties   /   Bölüm atölyesi", 19)
	title.placeholder_text = "Bölüm adı"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_button(header, "Görsel aç", _dialog.bind(false, false))
	_button(header, "Dosya aç", _dialog.bind(true, false))
	_button(header, "Kaydet", _save_work.bind(false))
	_button(header, "Farklı kaydet", _save_work.bind(true))
	_button(header, "JSON aktar", _save_dialog)
	var publisher := preload("res://tools/map_generator/publisher.gd").new()
	add_child(publisher)
	publisher.downloaded.connect(_open_document)
	_button(header, "Supabase", func(): publisher.open(_publication, title.text))
	_button(header, "▶  Oyna", _play, true)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_stylebox_override("panel", _surface("10141d", 0))
	panel.add_child(tabs)
	var body := _split(tabs, false, 362)
	body.name = "Mozaik ve üretim"
	special_boxes.name = "Özel kutular"
	tabs.add_child(special_boxes)
	tabs.tab_changed.connect(func(_index): _show_special_boxes())
	special_boxes.changed.connect(_on_layout_changed)
	special_boxes.settings_changed.connect(_invalidate)
	special_boxes.production_requested.connect(func(): tabs.current_tab = 0)
	special_boxes.verify_requested.connect(_verify_layout)
	special_boxes.tutorial_requested.connect(func(kind): $FirstEncounter.present(kind, true))
	var sidebar := _card(body, 314)
	_label(sidebar, "Zorluk", 18)
	for key in Codec.DIFFICULTIES:
		preset.add_item(key)
	preset.tooltip_text = "Kutu dağılımını ve çözüm hedefini değiştirir. Görselin çözünürlüğünü korur."
	sidebar.add_child(preset)
	preset.item_selected.connect(_preset)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.add_child(scroll)
	var groups := _column(scroll, 0)
	groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := _fold(groups, "Görsel ve renkler")
	for key in FIELDS:
		if key == "side":
			_choices(left, color_mode, COLORS, _choose_colors)
			var tone_row := _row(left)
			_button(tone_row, "Otomatik öner", _apply_tone.bind(0))
			var tones := MenuButton.new()
			tones.text = "Ön ayarlar ▾"
			for i in TONES.size():
				tones.get_popup().add_item(TONES[i][0], i + 1)
			tones.get_popup().id_pressed.connect(_apply_tone)
			tone_row.add_child(tones)
			sampling.tooltip_text = "Lanczos ve trilinear yumuşatır. Point bir piksel seçer. Kutu ortalaması alanı, baskın renk en sık tonu, kontur ise koyu çizgileri öne çıkarır."
			for method in ["Lanczos", "Point", "Baskın renk", "Kutu ortalaması", "Trilinear", "Kontur"]:
				sampling.add_item("Örnekleme · " + method)
			sampling.item_selected.connect(func(_index): _invalidate())
			left.add_child(sampling)
		if key == "tolerance":
			left = _fold(groups, "Arka plan", true)
			_choices(left, background_mode, BACKGROUNDS, _choose_background)
			cutout.text = "Arka planı otomatik ayır"
			cutout.tooltip_text = "Kenardan bağlı düz zemini siler. Saydam görsellerde işlem atlanır."
			cutout.button_pressed = true
			left.add_child(cutout)
			trim.text = "Dış boşlukları kırp"
			trim.tooltip_text = "Saydam kenarları kaldırır ve şekli ızgaraya sığdırır."
			trim.button_pressed = true
			left.add_child(trim)
		if key == "slots":
			left = _fold(groups, "Kutular ve birimler")
			_label(left, "Çıkış aralığı · %d ms (oyun ayarı)" % GAME_SETTINGS.spawn_ms, 14)
		if key == "minimum":
			left = _fold(groups, "Çözüm araması", true)
		if key == "shuffle":
			left = _fold(groups, "Renk sırası")
			var quick := MenuButton.new()
			quick.text = "Hazır ayar uygula ▾"
			for caption in MIX_PRESETS:
				quick.get_popup().add_item(caption)
			quick.get_popup().index_pressed.connect(_apply_mix)
			left.add_child(quick)
			left.add_child(color_menu)
			color_menu.get_popup().hide_on_checkable_item_selection = false
			color_menu.get_popup().index_pressed.connect(_select_priority)
			color_menu.about_to_popup.connect(_fill_colors)
			_color_caption()
		var line := _row(left)
		line.add_theme_constant_override("separation", 5)
		var label := _label(line, FIELDS[key][0], 14)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.tooltip_text = FIELDS[key][2]
		var spin := SpinBox.new()
		spin.min_value = 0 if key in ["padding", "cover", "shuffle", "blocked_bias", "merge", "seed", "tolerance", "border", "alpha"] else 1
		spin.allow_greater = key not in ["cover", "shuffle", "blocked_bias", "merge", "tolerance", "border", "alpha"]
		spin.max_value = 255 if key == "tolerance" else 100
		if key in TONE_KEYS:
			spin.min_value = FIELDS[key][1] - 100
			spin.max_value = FIELDS[key][1] + 100
			spin.allow_greater = false
		spin.custom_minimum_size.x = 92
		spin.tooltip_text = label.tooltip_text
		spin.get_line_edit().tooltip_text = label.tooltip_text
		spin.value = FIELDS[key][1]
		fields[key] = spin
		line.add_child(spin)
		var reset := _button(line, "↺", func(): spin.value = _default(key))
		reset.custom_minimum_size = Vector2(30, 28)
		defaults[key] = reset
	_preset(1)
	for field in fields.values():
		field.value_changed.connect(func(_v): _invalidate())
	cutout.toggled.connect(func(_on): _invalidate())
	trim.toggled.connect(func(_on): _invalidate())
	_button(sidebar, "Görsel ayarlarını uygula", _pixelize)
	_button(sidebar, "Kutuları üret ve doğrula", _generate.bind(true), true)
	var workspace := _split(body, false, 648)
	var middle := _split(workspace, true, 490)
	var center := _card(middle, 370)
	var top := _row(center)
	top.add_child(summary)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(zoom_label)
	zoom_label.text = "100%"
	_button(top, "Sığdır", board.fit)
	var tools := HFlowContainer.new()
	center.add_child(tools)
	var names := ["Fırça", "Silgi", "Doldur", "Değiştir", "Damlalık"]
	var tips := ["Sürükleyerek boya. Sağ tık siler.", "Sürükleyerek hücreleri boşalt.", "Aynı renkteki bitişik alanı doldur.", "Tıklanan rengi tüm mozaikte fırça rengiyle değiştir.", "Hücrenin rengini fırçaya al."]
	var group := ButtonGroup.new()
	for i in names.size():
		var button := _button(tools, names[i], func(): board.tool = i)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == 0
		button.tooltip_text = tips[i]
		tool_buttons.append(button)
	paint_undo = _button(tools, "Geri al", board.undo)
	paint_undo.tooltip_text = "Son boyamayı geri al (Ctrl+Z)"
	paint_undo.disabled = true
	board.tooltip_text = "Ctrl + tekerlek ile yakınlaştır. Orta tuşu basılı tutup sürükle."
	board.zoom_changed.connect(func(percent): zoom_label.text = "%d%%" % percent)
	board.picked.connect(_select_brush)
	board.painted.connect(_after_paint)
	summary.text = "Mozaik"
	summary.clip_text = true
	board.custom_minimum_size.y = 160
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(board)
	board.painted.connect(_invalidate)
	var tray := _card(middle, 370)
	var actions := _row(tray)
	_label(actions, "Palet", 17).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_button = _button(actions, "Geri al", _undo_palette)
	undo_button.disabled = true
	keep_button = _button(actions, "Yalnız kilitli renkler", _keep, true)
	keep_button.disabled = true
	keep_button.tooltip_text = "Diğer hücreleri en yakın kilitli renge taşır."
	paint_hint.text = "Kilitle   ·   × Rengi kaldır   ·   Numara ile fırça seç"
	paint_hint.clip_text = true
	paint_hint.add_theme_font_size_override("font_size", 13)
	tray.add_child(paint_hint)
	var swatches := ScrollContainer.new()
	swatches.custom_minimum_size.y = 125
	swatches.size_flags_vertical = Control.SIZE_EXPAND_FILL
	swatches.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tray.add_child(swatches)
	palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	palette.add_theme_constant_override("h_separation", 8)
	palette.add_theme_constant_override("v_separation", 8)
	swatches.add_child(palette)
	var output := _split(workspace, true, 375)
	output.size_flags_horizontal = Control.SIZE_FILL
	var queue := _card(output, 245)
	_label(queue, "Kutu sırası", 18)
	_label(queue, "Her satır bir sütun. İlk kutu solda.\nRenk × birim sayısı    ·    1x5  2x3", 13)
	_text_area(queue, boxes)
	boxes.text_changed.connect(_invalidate)
	_button(queue, "Sırayı doğrula", _generate.bind(false))
	var special_group := _fold(groups, "Yığın, kilit ve harita nesneleri")
	_label(special_group, "Gizli ve bağlı kutular: Özel kutular sekmesi", 13)
	var special_row := _row(special_group)
	special_kind.add_item("Tür bulunmuyor")
	special_kind.disabled = true
	special_kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	special_row.add_child(special_kind)
	special_percent.min_value = 0
	special_percent.max_value = 100
	special_percent.suffix = "%"
	special_percent.value = 0
	special_percent.custom_minimum_size.x = 88
	special_row.add_child(special_percent)
	special_limit.min_value = 0
	special_limit.max_value = 999
	special_limit.value = 999
	special_limit.custom_minimum_size.x = 88
	special_row.add_child(special_limit)
	key_x.prefix = "Anahtar sütunu"
	key_y.prefix = "Anahtar satırı"
	key_id.prefix = "Çift ID"
	for field in [key_x, key_y, key_id]:
		field.min_value = 1
		field.max_value = 999
		special_group.add_child(field)
	for control in [stack_min, stack_max]:
		control.min_value = 1
		control.max_value = 999
		control.prefix = "En az" if control == stack_min else "En çok"
		control.value_changed.connect(_store_special_settings)
		special_group.add_child(control)
	stack_count.text = "Kalan sayıyı göster"
	stack_count.toggled.connect(func(_on): _store_special_settings(0))
	special_group.add_child(stack_count)
	board_paint = _button(special_group, "Tahtayı mozaikte boya", func(): board.tool = Canvas.Tool.BOARD)
	board_paint.toggle_mode = true
	board_paint.button_group = group
	board_paint.tooltip_text = "Sürükleyerek hücreleri kapat. Sağ tuş kaldırır."
	machine_place = _button(special_group, "Generatörü yerleştir", func(): board.tool = Canvas.Tool.MACHINE)
	machine_place.tooltip_text = "Mozaikte bir hücreye tıkla. Hücredeki kaynak kalkar. Sağ tuş makineyi siler."
	machine_area = _button(special_group, "Besleme alanını boya", _start_area)
	machine_area.tooltip_text = "Makinenin yenileyeceği hücreleri boya. Sağ tuş çıkarır."
	for button in [machine_place, machine_area]:
		button.toggle_mode = true
		button.button_group = group
	for entry in [[machine_id, "Generatör ID"], [machine_color, "Renk"], [machine_capacity, "Kapasite"],
			[machine_min, "Otomatik · en az kapasite"], [machine_max, "Otomatik · en çok kapasite"], [machine_reach, "Otomatik · alan uzaklığı"],
			[board_id, "Tahta ID"], [board_hp, "Can"], [hammer_column, "Çekiç sütunu"], [hammer_row, "Çekiç sırası"],
			[board_min, "Otomatik · en az can"], [board_max, "Otomatik · en çok can"], [board_size, "Otomatik · en çok hücre"]]:
		entry[0].min_value = 1
		entry[0].max_value = 999
		entry[0].prefix = entry[1]
		special_group.add_child(entry[0])
	hammer_row.tooltip_text = "1 ilk kutudan önce, 2 ilk kutu alınınca çalışır."
	machine_capacity.value = 5
	machine_id.value_changed.connect(_select_machine)
	machine_color.value_changed.connect(func(_v): _set_machine())
	machine_capacity.value_changed.connect(func(_v): _set_machine())
	for field in [board_min, board_max, board_size, machine_min, machine_max, machine_reach]:
		field.value_changed.connect(_store_special_settings)
	board_id.value_changed.connect(_select_board)
	board_hp.value_changed.connect(_set_board_hp)
	var special_actions := _row(special_group)
	special_target.add_item("Tür bulunmuyor")
	special_target.disabled = true
	special_percent.editable = false
	special_limit.editable = false
	special_target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	special_target.fit_to_longest_item = false
	special_target.clip_text = true
	special_actions.add_child(special_target)
	_button(special_actions, "Elle ekle", _special_add)
	_button(special_actions, "Elle sil", _special_remove)
	_button(special_group, "Tekrar göster", _special_replay)
	special_limit.tooltip_text = "Bu tür için en fazla kutu sayısı"
	special_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	special_group.add_child(special_summary)
	_refresh_special_targets()
	special_kind.item_selected.connect(_on_special_kind_changed)
	special_percent.value_changed.connect(_store_special_settings)
	special_limit.value_changed.connect(_store_special_settings)
	var right := _card(output, 245)
	_label(right, "Çözüm sıraları", 18)
	_label(right, "Soldan sağa sütun numaraları", 13)
	_text_area(right, solutions)
	solutions.editable = false
	parallel_replay.text = "Paralel deneme"
	parallel_replay.tooltip_text = "Boş slotları hemen doldurur. Her kutu doğrulanan çözümdeki kaynaklarını toplar."
	right.add_child(parallel_replay)
	var playback := _row(right)
	replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	playback.add_child(replay)
	_button(playback, "Çözümü izle", _play.bind(true))
	panel.add_child(status)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", Color("83e9cc"))
	status.text = "PNG, WebP veya JPG açın. Düz arka planlar otomatik ayrılır."
	_setup_progress()


func _fold(parent: Control, caption: String, closed := false) -> VBoxContainer:
	var group := FoldableContainer.new()
	group.title = caption
	group.folded = closed
	group.add_theme_font_size_override("font_size", 16)
	parent.add_child(group)
	var content := _column(group, 0)
	content.add_theme_constant_override("separation", 5)
	return content


func _after_paint() -> void:
	paint_undo.disabled = board.history.is_empty()
	# Silinen tahtanın çekiçleri hedefsiz kalmasın.
	var ids: Array = board.doc.get("boards", []).map(func(item): return item.id)
	board.doc.hammers = board.doc.get("hammers", []).filter(func(item): return item.target in ids)
	if special_kind.text in ["board", "machine"]:
		_refresh_special_targets()


func _select_brush(index: int) -> void:
	board.brush = index
	board.tool = Canvas.Tool.BRUSH
	tool_buttons[0].button_pressed = true
	paint_hint.text = "Fırça %d   ·   #%s   ·   Sağ tık siler" % [index + 1, board.doc.palette[index]]


func _unhandled_key_input(event: InputEvent) -> void:
	if busy or not event is InputEventKey or not event.pressed:
		return
	if event.ctrl_pressed and event.keycode == KEY_S and not event.echo:
		_save_work(event.shift_pressed)
		get_viewport().set_input_as_handled()
		return
	if special_boxes.visible:
		if special_boxes.handle_key(event):
			get_viewport().set_input_as_handled()
		return
	if event.ctrl_pressed and event.keycode == KEY_Z:
		board.undo()
		get_viewport().set_input_as_handled()


func _setup_progress() -> void:
	var overlay := ColorRect.new()
	overlay.color = Color("090f1acc")
	add_child(overlay)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	activity = _card(center, 490)
	_label(activity, "İşlem günlüğü", 18)
	activity.add_child(activity_text)
	activity.add_child(meter)
	meter.add_theme_stylebox_override("fill", _surface("147c72", 0))
	meter.add_theme_stylebox_override("background", _surface("101721", 0))
	journal.custom_minimum_size.y = 128
	journal.scroll_following = true
	journal.add_theme_color_override("default_color", Color("acbfd7"))
	activity.add_child(journal)
	cancel_button = _button(activity, "İptal et", func():
		generator.cancel()
		cancel_button.disabled = true
		cancel_button.text = "Durduruluyor…")
	overlay.hide()
	progress_overlay = overlay


func _surface(tint: String, padding: int, radius := 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(tint)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style


func _style_controls() -> void:
	theme = Theme.new()
	theme.default_font_size = 15
	for type in ["Button", "OptionButton"]:
		for state in ["normal", "hover", "pressed", "disabled"]:
			var tint: String = {"normal":"303b50", "hover":"435675", "pressed":"146f69", "disabled":"252e3e"}[state]
			theme.set_stylebox(state, type, _surface(tint, 6))
	for type in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", type, _surface("101721", 6))
		theme.set_stylebox("read_only", type, _surface("121a27", 6))
		theme.set_color("font_readonly_color", type, Color("bbcfdf"))


func _split(parent: Control, vertical: bool, offset: int) -> SplitContainer:
	var split := SplitContainer.new()
	split.vertical = vertical
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	split.dragger_visibility = SplitContainer.DRAGGER_VISIBLE
	split.add_theme_stylebox_override("split_bar_background", _surface("364357", 0, 4))
	parent.add_child(split)
	split.split_offset = offset
	return split


func _card(parent: Control, minimum: int) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _surface("1c2534", 13, 10))
	parent.add_child(card)
	return _column(card, minimum)


func _choices(parent: Control, menu: OptionButton, values: Dictionary, callback: Callable) -> void:
	for name_text in values:
		menu.add_item(name_text)
	menu.item_selected.connect(callback)
	parent.add_child(menu)


func _apply_tone(index: int) -> void:
	if busy:
		return
	if index == 0:
		if not source:
			status.text = "Öneri için görsel veya kaynak içeren çalışma dosyası açın."
			return
		index = Palette.suggest_tone(source)
	var tone: Array = TONES[index - 1]
	sampling.select(tone[1])
	for key in TONE_KEYS:
		fields[key].value = tone[2].get(key, FIELDS[key][1])
	_invalidate()
	status.text = "%s seçildi. Mozaiği yenilemek için görsel ayarlarını uygulayın." % tone[0]


func _choose_colors(index: int) -> void:
	var values: Array = COLORS[COLORS.keys()[index]]
	fields.colors.value = values[0]
	fields["merge"].value = values[1]
	for key in ["colors", "merge"]:
		fields[key].editable = index != 3
		defaults[key].disabled = index == 3
	_invalidate()


func _choose_background(index: int) -> void:
	var values: Array = BACKGROUNDS[BACKGROUNDS.keys()[index]]
	cutout.button_pressed = values[0]
	trim.button_pressed = values[1]
	fields.tolerance.value = values[2]
	fields.border.value = values[3]
	fields.alpha.value = values[4]
	fields.padding.value = values[5]


func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


func _column(parent: Node, width: int) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = width
	col.add_theme_constant_override("separation", 9)
	parent.add_child(col)
	return col


func _label(parent: Node, caption: String, font_size := 16) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("cedded"))
	parent.add_child(label)
	return label


func _button(parent: Node, caption: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 36
	button.pressed.connect(action)
	if primary:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("147c72")
		style.set_corner_radius_all(7)
		style.set_content_margin_all(8)
		button.add_theme_stylebox_override("normal", style)
	parent.add_child(button)
	return button


func _text_area(parent: Node, area: TextEdit) -> void:
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(area)


func _default(key: String) -> int:
	if key == "min_units":
		return ceili(_default("units") * 0.5)
	var index := DIFFICULTY.find(key)
	return FIELDS[key][1] if index < 0 else PRESETS[preset.text][index]


func _apply_mix(index: int) -> void:
	var values: Array = MIX_PRESETS.values()[index]
	fields.shuffle.value = values[0]
	fields.lookahead.value = values[1]
	fields.blocked_bias.value = values[2]


func _color_caption() -> void:
	var caption := "Otomatik"
	if not priority_colors.is_empty():
		caption = "%d renk seçili" % priority_colors.size()
		if priority_colors.size() == board.doc.palette.size():
			caption = "Tüm renkler"
		elif priority_colors.size() == 1:
			caption = "Renk %d" % (priority_colors[0] + 1)
	color_menu.text = "Öncelik · " + caption + " ▾"


func _fill_colors() -> void:
	var popup := color_menu.get_popup()
	popup.clear()
	popup.add_item("Otomatik")
	popup.add_item("Tüm renkler")
	var colors: Array = board.doc.get("palette", [])
	popup.set_item_disabled(1, colors.is_empty())
	for i in colors.size():
		var swatch := Image.create(18, 18, false, Image.FORMAT_RGB8)
		swatch.fill(Color(colors[i]))
		popup.add_icon_check_item(ImageTexture.create_from_image(swatch), "%d   #%s" % [i + 1, colors[i]])
		popup.set_item_checked(i + 2, i in priority_colors)


func _select_priority(index: int) -> void:
	if index < 2:
		priority_colors = [] if index == 0 else range(board.doc.palette.size())
	else:
		var color := index - 2
		if color in priority_colors:
			priority_colors.erase(color)
		else:
			priority_colors.append(color)
		color_menu.get_popup().set_item_checked(index, color in priority_colors)
	_color_caption()
	_invalidate()


func _preset(index: int) -> void:
	preset.select(index)
	for key in fields:
		if key in DIFFICULTY or key == "min_units":
			fields[key].value = _default(key)
		defaults[key].tooltip_text = "Varsayılana dön  ·  %d" % _default(key)


func _save_work(as_copy: bool) -> void:
	if busy or board.doc.is_empty():
		status.text = "Önce bir görsel veya çalışma açın."
		return
	if work_path.is_empty() or as_copy:
		_dialog(true, true, true)
	else:
		_write_work(work_path)


func _write_work(path: String) -> void:
	if path.get_extension().to_lower() != "fcmap":
		path += ".fcmap"
	var settings := _image_options()
	for key in fields:
		settings[key] = int(fields[key].value)
	settings.priority_colors = priority_colors
	var data := {"title": title.text, "settings": settings, "applied": image_settings,
		"doc": {"cells": board.doc.cells, "palette": board.doc.palette, "locks": board.doc.locks,
			"special_blocks": board.doc.get("special_blocks", {}),
			"special_types": board.doc.get("special_types", []),
			"boards": board.doc.get("boards", []), "hammers": board.doc.get("hammers", []),
			"machines": board.doc.get("machines", []),
			"manual_specials": _manual_special_placements()},
		"boxes": boxes.text, "difficulty": preset.selected, "colors": color_mode.selected,
		"background": background_mode.selected, "parallel_replay": parallel_replay.button_pressed}
	if Workspace.save(path, data, displayed_source):
		work_path = path
		status.text = "Çalışma kaydedildi  ·  " + path
	else:
		status.text = "Çalışma kaydedilemedi. Dosya izinlerini kontrol edin."


func _read_work(path: String) -> void:
	var data := Workspace.read(path)
	if data.is_empty():
		status.text = "Çalışma dosyası okunamadı."
		return
	data.settings.merge({"shuffle": 0, "lookahead": 8, "blocked_bias": 80})
	if Codec._integer(data.settings.get("units"), 1, 2147483647):
		data.settings.merge({"min_units": ceili(data.settings.units * 0.5)})
	var selected: Variant = data.settings.get("priority_colors", [])
	var legacy: Variant = data.settings.get("priority_color", 0)
	var count: int = data.doc.palette.size()
	if not selected is Array or not Codec._integer(legacy, 0, count):
		status.text = "Geçersiz renk önceliği."
		return
	var priorities := []
	if not data.settings.has("priority_colors") and legacy > 0:
		priorities.append(int(legacy) - 1)
	for color in selected:
		if not Codec._integer(color, 0, count - 1) or int(color) in priorities:
			status.text = "Geçersiz renk önceliği."
			return
		priorities.append(int(color))
	for options in [data.settings, data.applied]:
		options.merge({"sampling": Generator.Sampling.LANCZOS})
		for key in TONE_KEYS:
			if not options.has(key):
				options[key] = FIELDS[key][1]
			if not Codec._integer(options[key], int(fields[key].min_value), int(fields[key].max_value)):
				status.text = "Geçersiz ayar  ·  " + key
				return
		if not Codec._integer(options.sampling, 0, sampling.item_count - 1):
			status.text = "Geçersiz örnekleme yöntemi."
			return
	for key in FIELDS:
		if not Codec._integer(data.settings.get(key), int(fields[key].min_value), 2147483647):
			status.text = "Geçersiz ayar  ·  " + key
			return
	if not Codec._integer(data.get("difficulty"), 0, PRESETS.size() - 1) or not Codec._integer(data.get("colors"), 0, COLORS.size() - 1) or not Codec._integer(data.get("background"), 0, BACKGROUNDS.size() - 1):
		status.text = "Geçersiz hazır ayar."
		return
	_preset(int(data.difficulty))
	color_mode.select(int(data.colors))
	_choose_colors(color_mode.selected)
	background_mode.select(int(data.background))
	sampling.select(int(data.settings.sampling))
	cutout.button_pressed = data.settings.get("cutout", true) == true
	trim.button_pressed = data.settings.get("trim", true) == true
	parallel_replay.button_pressed = data.get("parallel_replay", false) == true
	for key in fields:
		fields[key].value = data.settings[key]
	source = data.image
	displayed_source = source
	image_settings = data.applied
	for key in image_settings:
		if image_settings[key] is float:
			image_settings[key] = int(image_settings[key])
	work_path = path
	title.text = data.title
	board.fit()
	priority_colors = priorities
	_display(data.doc)
	boxes.text = data.boxes
	if special_boxes.visible:
		_show_special_boxes()
	status.text = "Kutu sırası boş. Önce Kutuları üret ve doğrula seç." if boxes.text.strip_edges().is_empty() else "Çalışma açıldı. Sırayı doğrula seç."


func _dialog(json: bool, save: bool, work := false) -> void:
	if busy:
		return
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if save else FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = PackedStringArray(["*.json ; Bölüm"]) if json else PackedStringArray(["*.png,*.webp,*.jpg,*.jpeg ; Görsel"])
	if work:
		dialog.filters = PackedStringArray(["*.fcmap ; Düzenlenebilir çalışma"])
	elif json and not save:
		dialog.filters = PackedStringArray(["*.fcmap,*.json ; Çalışma veya oyun bölümü"])
	add_child(dialog)
	if json:
		dialog.current_dir = ProjectSettings.globalize_path("res://levels")
	if save:
		dialog.current_file = title.text.validate_filename().left(96) + (".fcmap" if work else ".json")
	dialog.file_selected.connect(_write_work if work else (_save if save else _open))
	dialog.visibility_changed.connect(func():
		if not dialog.visible:
			dialog.queue_free())
	dialog.popup_centered_ratio(0.75)


func _open(path: String) -> void:
	if busy:
		return
	if path.get_extension().to_lower() == "fcmap":
		_read_work(path)
		return
	if path.get_extension().to_lower() == "json":
		var doc := Codec.decode(JSON.parse_string(FileAccess.get_file_as_string(path)))
		if doc.is_empty():
			status.text = "Geçersiz JSON. Izgara, palet ve kutu toplamlarını kontrol edin."
			return
		_open_document(doc)
		return
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		status.text = "Görsel okunamadı."
		return
	work_path = ""
	source = image
	title.text = path.get_file().get_basename()
	_pixelize()


func _image_options() -> Dictionary:
	var options := {"panda": color_mode.selected == 3, "trim": trim.button_pressed, "cutout": cutout.button_pressed}
	options.sampling = sampling.selected
	for key in ["side", "colors", "merge", "border", "tolerance", "padding", "alpha"] + TONE_KEYS:
		options[key] = int(fields[key].value)
	return options


func _pixelize(after := -1) -> void:
	if busy:
		return
	if not source:
		status.text = "Pikselleştirmek için önce bir görsel açın."
		return
	var options := _image_options()
	var available := int(OS.get_memory_info().get("available", 0))
	if options.side > Image.MAX_WIDTH or options.padding >= options.side / 2.0 or (available > 0 and options.side * options.side * 128 > available):
		status.text = "Izgara belleğe sığmıyor veya kenar boşluğu çok geniş."
		return
	job_options = options
	next_action = after
	_begin("Görsel işleniyor", Generator.pixelize.bind(source, options.side, 24 if options.panda else options.colors, options.tolerance if options.cutout else -1, options, generator))


func _open_document(doc: Dictionary) -> void:
	if busy:
		status.text = "İşlem devam ediyor. Bitince bölümü tekrar aç."
		return
	work_path = ""
	image_settings = {}
	source = null
	displayed_source = null
	board.fit()
	title.text = doc.name
	preset.select(int(doc.get("difficulty", 0)))
	fields.shuffle.value = 0
	fields.lookahead.value = 8
	fields.blocked_bias.value = 80
	priority_colors = []
	sampling.select(Generator.Sampling.LANCZOS)
	for key in TONE_KEYS:
		fields[key].value = FIELDS[key][1]
	if doc.get("settings") is Dictionary:
		if Codec._integer(doc.settings.get("sampling"), 0, sampling.item_count - 1):
			sampling.select(int(doc.settings.sampling))
		cutout.button_pressed = doc.settings.get("cutout", true) == true
		trim.button_pressed = doc.settings.get("trim", true) == true
		for key in FIELDS:
			if doc.settings.get(key) is float:
				fields[key].value = doc.settings[key]
		if not doc.settings.has("min_units"):
			fields.min_units.value = ceili(fields.units.value * 0.5)
	fields.side.value = maxi(doc.cells.size(), doc.cells[0].size())
	fields.slots.value = doc.slots
	fields.parallel.value = doc.parallel
	fields.visible.value = doc.visible
	fields.columns.value = doc.columns.size()
	if not doc.get("solutions") is Array:
		doc.solutions = []
	_import_specials(doc)
	_display(doc)
	_generate(false)


# Oyun dosyasındaki kesin yerleşim, atölyede sabit olarak açılır.
func _import_specials(doc: Dictionary) -> void:
	var kinds: Array = doc.get("special_types", [])
	var settings: Dictionary = doc.get("special_blocks", {})
	for column in doc.columns:
		for box in column:
			if not box.has("special_type"):
				continue
			var kind: String = box.special_type
			if kind not in kinds:
				kinds.append(kind)
			if not settings.has(kind):
				settings[kind] = {"percent": 0, "limit": 999}
			if kind == "linked_box":
				settings[kind].max_gap = 999
			box.special_fixed = true
	for item in doc.get("boards", []) + doc.get("hammers", []) + doc.get("machines", []):
		item.fixed = true
	if not doc.get("machines", []).is_empty() and "machine" not in kinds:
		kinds.append("machine")
	if not doc.get("boards", []).is_empty() and "board" not in kinds:
		kinds.append("board")
	doc.special_types = kinds
	doc.special_blocks = settings


func _image_ready(doc: Dictionary) -> void:
	var options := job_options
	job_options = {}
	if doc.is_empty():
		status.text = "Kaynak kalmadı. Toleransı azaltın veya arka plan ayırmayı kapatın."
		return
	doc.version = 1
	image_settings = options
	doc.columns = []
	doc.solutions = []
	if options.panda:
		Palette.panda(doc)
	var new_priority := []
	if source == displayed_source:
		doc.special_types = board.doc.get("special_types", [])
		doc.special_blocks = board.doc.get("special_blocks", {})
		doc.manual_specials = _manual_special_placements()
		doc.boards = board.doc.get("boards", []).filter(func(item): return item.get("fixed", false))
		doc.hammers = board.doc.get("hammers", []).filter(func(item): return item.get("fixed", false))
		Palette.restore_locks(doc, board.doc, 4 if options.panda else options.colors)
		doc.machines = []
		for item in board.doc.get("machines", []):
			if not item.get("fixed", false):
				continue
			var machine: Dictionary = item.duplicate(true)
			machine.color = Palette.nearest(doc.palette, board.doc.palette[item.color])
			if machine.y < doc.cells.size() and machine.x < doc.cells[0].size():
				doc.cells[machine.y][machine.x] = -1
			doc.machines.append(machine)
		if priority_colors.size() == board.doc.palette.size():
			new_priority = range(doc.palette.size())
		else:
			for priority in priority_colors:
				var next: int = doc.palette.find(board.doc.palette[priority])
				if next >= 0 and next not in new_priority:
					new_priority.append(next)
	priority_colors = new_priority
	displayed_source = source
	board.fit()
	_display(doc)
	if next_action >= 0:
		_generate(next_action == 1)
		return
	status.text = "Mozaik hazır. Renkleri düzenleyebilir veya kutuları üretebilirsiniz."


func _display(doc: Dictionary, preserve_undo := false) -> void:
	if not preserve_undo:
		previous = {}
	undo_button.disabled = previous.is_empty()
	paint_hint.text = "Kilitle   ·   × Rengi kaldır   ·   Numara ile fırça seç"
	if not doc.has("locks"):
		doc.locks = []
	board.doc = doc
	keep_layout = false
	special_boxes.clear_history()
	_refresh_special_targets()
	_color_caption()
	_update_locks()
	board.history.clear()
	paint_undo.disabled = true
	board.brush = 0
	board.queue_redraw()
	for child in palette.get_children():
		palette.remove_child(child)
		child.queue_free()
	for i in doc.palette.size():
		var cell := _card(palette, 88)
		cell.get_parent().add_theme_stylebox_override("panel", _surface("111927", 6))
		cell.add_theme_constant_override("separation", 3)
		var picker := ColorPickerButton.new()
		picker.custom_minimum_size = Vector2(88, 38)
		picker.tooltip_text = "Rengi düzenle. HEX kodunu renk seçicide girebilirsiniz."
		picker.edit_alpha = false
		picker.color = Color(doc.palette[i])
		picker.get_picker().color_mode = ColorPicker.MODE_RGB
		var hex := LineEdit.new()
		hex.text = doc.palette[i]
		hex.alignment = HORIZONTAL_ALIGNMENT_CENTER
		hex.tooltip_text = "Altı haneli HEX kodunu yazıp Enter tuşuna basın."
		hex.add_theme_font_size_override("font_size", 13)
		hex.text_submitted.connect(func(_text): hex.release_focus())
		hex.focus_exited.connect(func():
			var code := hex.text.strip_edges().trim_prefix("#")
			if code.length() == 6 and code.is_valid_html_color():
				doc.palette[i] = code.to_lower()
				picker.color = Color(code)
				board.queue_redraw()
			hex.text = doc.palette[i])
		picker.color_changed.connect(func(c):
			doc.palette[i] = c.to_html(false)
			hex.text = doc.palette[i]
			board.queue_redraw())
		cell.add_child(picker)
		cell.add_child(hex)
		var line := _row(cell)
		line.add_theme_constant_override("separation", 2)
		var check := Button.new()
		check.toggle_mode = true
		check.button_pressed = i in doc.locks
		check.icon = LOCK if check.button_pressed else UNLOCK
		check.tooltip_text = "Kilidi aç" if check.button_pressed else "Kilitle • Görsel ayarları uygulanırken bu renk ve hücreleri değişmez."
		line.add_child(check)
		var brush := _button(line, str(i + 1), _select_brush.bind(i))
		brush.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		brush.custom_minimum_size.y = 26
		var remove := _button(line, "×", _remove_color.bind(i))
		remove.custom_minimum_size = Vector2(25, 26)
		remove.disabled = doc.palette.size() == 1 or check.button_pressed
		check.toggled.connect(func(on):
			if on:
				doc.locks.append(i)
			else:
				doc.locks.erase(i)
			check.icon = LOCK if on else UNLOCK
			check.tooltip_text = "Kilidi aç" if on else "Kilitle • Görsel ayarları uygulanırken bu renk ve hücreleri değişmez."
			remove.disabled = on or doc.palette.size() == 1
			_update_locks())
		remove.tooltip_text = "Kaldır ve hücreleri en yakın renge boya"
		remove.add_theme_color_override("font_color", Color("ff9b9b"))
	var lines := PackedStringArray()
	for column in doc.columns:
		var parts := PackedStringArray()
		for box in column:
			parts.append("%dx%d" % [box.color + 1, box.remaining])
		lines.append(" ".join(parts))
	boxes.text = "\n".join(lines)
	if special_boxes.visible:
		_show_special_boxes()
	solutions.text = ""
	replay.clear()
	search_depth = 1
	special_boxes.report(SpecialBoxes.Verdict.STALE)
	_summary()


func _remove_color(index: int) -> void:
	var keep := range(board.doc.palette.size())
	keep.erase(index)
	_reduce(keep)


func _update_locks() -> void:
	var count: int = board.doc.locks.size()
	keep_button.disabled = count == 0 or count == board.doc.palette.size()
	keep_button.text = "Yalnız kilitli renkler (%d)" % count


func _keep() -> void:
	var keep: Array = board.doc.locks.duplicate()
	keep.sort()
	_reduce(keep)


func _reduce(keep: Array) -> void:
	if keep.is_empty() or busy:
		return
	var doc: Dictionary = board.doc.duplicate(true)
	if not boxes.text.strip_edges().is_empty():
		var columns := _read_columns()
		if columns.is_empty():
			status.text = "Önce kutu yazımını düzeltin."
			return
		for column in columns:
			for box in column:
				if box.color < 0 or box.color >= doc.palette.size():
					status.text = "Kutu rengini kontrol edin."
					return
		doc.columns = columns
	previous = doc.duplicate(true)
	previous_priority = priority_colors
	priority_colors = []
	for color in previous_priority:
		if color in keep:
			priority_colors.append(keep.find(color))
	var colors := keep.map(func(i): return doc.palette[i])
	Palette.remap_colors(doc, colors, keep)
	_display(doc, true)
	status.text = "Palet %d renge indirildi. Kutuları doğrulayın veya yeniden üretin." % colors.size()


func _undo_palette() -> void:
	if not previous.is_empty():
		priority_colors = previous_priority
		_display(previous)
		_invalidate()


func _summary() -> void:
	var count := 0
	for row in board.doc.cells:
		count += row.size() - row.count(-1)
	summary.text = "Mozaik    ·    %d × %d    ·    %d kaynak    ·    %d renk" % [
		board.doc.cells[0].size(), board.doc.cells.size(), count, board.doc.palette.size()]


func _invalidate() -> void:
	if board.doc.is_empty():
		return
	board.doc.solutions = []
	solutions.text = ""
	replay.clear()
	search_depth = 1
	special_boxes.report(SpecialBoxes.Verdict.STALE)
	_summary()
	status.text = "Değişiklikleri doğrulayın veya kutuları yeniden üretin."


func _on_layout_changed() -> void:
	keep_layout = true
	_refresh_special_targets()
	_invalidate()
	status.text = "Düzen değişti. Görünen sırayı yeniden doğrulayın."


## Sekme kutu metnini izler. Metin değiştiyse yalnızca sabit yerleşimler yeni kutulara taşınır.
func _show_special_boxes() -> void:
	if not special_boxes.visible:
		return
	var doc := board.doc
	if doc.is_empty() or boxes.text.strip_edges().is_empty():
		special_boxes.open(doc if _same_boxes([]) else {})
		return
	var columns := _read_columns()
	if not _same_boxes(columns):
		special_boxes.clear_history()
		if columns.any(func(column): return column.any(func(box): return box.color < 0 or box.color >= doc.palette.size() or box.remaining < 1)) or columns.is_empty():
			special_boxes.open({}, "Kutu metni okunamadı. Üretim adımında kutu sırasını düzeltin.")
			return
		var placed := _place_fixed(columns)
		if placed.is_empty():
			special_boxes.open({}, "Elle konan yerleşimler kutu metnine uymuyor. Metni düzeltin veya kutuları yeniden üretin.")
			return
		doc.columns = placed
		doc.erase("manual_specials")
		keep_layout = false
		_refresh_special_targets()
	special_boxes.open(doc)


func _place_fixed(columns: Array) -> Array:
	var settings := {"special_blocks": board.doc.get("special_blocks", {}).duplicate(true), "manual_placements": _manual_special_placements()}
	for kind in settings.special_blocks:
		settings.special_blocks[kind].percent = 0
	return SpecialBlockRules.apply(columns, settings, board.doc.get("special_types", []), 1, board.doc.cells, board.doc.get("hammers", []))


# Kutu metni ile belgedeki sütunların rengi ve arı sayısı aynı mı?
func _same_boxes(columns: Array) -> bool:
	var own: Array = board.doc.get("columns", [])
	if own.size() != columns.size():
		return false
	for ci in own.size():
		if own[ci].size() != columns[ci].size():
			return false
		for bi in own[ci].size():
			if own[ci][bi].color != columns[ci][bi].color or own[ci][bi].remaining != columns[ci][bi].remaining:
				return false
	return true


func _read_columns() -> Array:
	var columns := []
	for line in boxes.text.split("\n"):
		var column := []
		for token in line.split(" ", false):
			var pair := token.split("x")
			if pair.size() != 2 or not pair[0].is_valid_int() or not pair[1].is_valid_int():
				return []
			column.append({"color": int(pair[0]) - 1, "remaining": int(pair[1])})
		columns.append(column)
	return columns


func _generate(rebuild: bool, keep := keep_layout) -> void:
	if busy or board.doc.is_empty():
		status.text = "Önce bir görsel açın."
		return
	var options := {}
	for key in fields:
		options[key] = int(fields[key].value)
	options.merge(_image_options())
	options.special_types = board.doc.get("special_types", []).duplicate()
	options.special_blocks = board.doc.get("special_blocks", {}).duplicate(true)
	options.manual_placements = _manual_special_placements()
	if options.slots > Image.MAX_WIDTH or options.columns > Image.MAX_WIDTH:
		status.text = "Slot veya sütun sayısı Godot'un görüntü genişliğini aşıyor."
		return
	if source and _image_options() != image_settings:
		_pixelize(int(rebuild))
		return
	var doc := board.doc.duplicate(true)
	doc.name = title.text
	options.priority_colors = priority_colors.duplicate()
	doc.slots = options.slots
	doc.parallel = options.parallel
	if rebuild and options.min_units > options.units:
		status.text = "Minimum birim sayısı azami birim sayısını aşamaz."
		return
	doc.visible = options.visible
	if doc.cells.all(func(row): return row.count(-1) == row.size()):
		status.text = "En az bir kaynak gerekli."
		return
	if not rebuild:
		var typed := _read_columns()
		options.keep_layout = keep and _same_boxes(typed)
		if not options.keep_layout:
			doc.columns = typed
		var issue := _map_problem(doc)
		if not issue.is_empty():
			status.text = issue
			return
		if Codec.decode(doc).is_empty():
			status.text = "Kutu biçimini ve her rengin toplam birim sayısını kontrol edin. Generatör kapasitesi de arı ister."
			return
		options.columns = doc.columns.size()
	verifying_layout = options.get("keep_layout", false)
	generator.search_depth = search_depth
	_begin("Kutular hazırlanıyor" if rebuild else "Kutu sırası doğrulanıyor", generator.generate.bind(doc, options, rebuild))


func _verify_layout() -> void:
	_generate(false, true)
	# Arama başlamadıysa nedeni sekmede de göster.
	if not busy:
		special_boxes.report(SpecialBoxes.Verdict.FAILED, status.text)


func _begin(label: String, work: Callable) -> void:
	busy = true
	job_started = Time.get_ticks_msec()
	panel.process_mode = Node.PROCESS_MODE_DISABLED
	progress_overlay.show()
	cancel_button.disabled = false
	cancel_button.text = "İptal et"
	stage = ""
	journal.clear()
	generator.progress.connect(_progress, CONNECT_DEFERRED)
	_progress(label, 0, 0)
	if worker.start(work) != OK:
		_end_job()
		job_options = {}
		status.text = "Arka plan işlemi başlatılamadı."


func _end_job() -> void:
	busy = false
	progress_overlay.hide()
	panel.process_mode = Node.PROCESS_MODE_INHERIT
	generator = Generator.new()


func _process(_delta: float) -> void:
	if not busy:
		return
	activity_text.text = "%s    ·    %.1f sn" % [stage, (Time.get_ticks_msec() - job_started) / 1000.0]
	if worker.is_started() and not worker.is_alive():
		var result: Variant = worker.wait_to_finish()
		var stopped := generator.cancelled()
		_end_job()
		if stopped or not result is Dictionary:
			job_options = {}
			status.text = "İşlem iptal edildi." if stopped else "İşlem başarısız oldu."
		elif not job_options.is_empty():
			_image_ready(result)
		else:
			_finish(result)


func _exit_tree() -> void:
	if worker.is_started():
		generator.cancel()
		worker.wait_to_finish()


func _progress(label: String, done: int, total: int) -> void:
	if not busy:
		return
	var report := int(10.0 * done / total) if total > 0 else 0
	if stage.get_slice("   •", 0) != label or report > last_report:
		var details := "  ·  %d / %d" % [done, total] if total > 0 else ""
		journal.append_text("%.1f sn    %s%s\n" % [(Time.get_ticks_msec() - job_started) / 1000.0, label, details])
		last_report = report
	stage = label
	meter.indeterminate = total <= 0
	if total > 0:
		stage += "   •   %d / %d" % [done, total]
		meter.value = 100.0 * done / total


func _finish(doc: Dictionary) -> void:
	var kept := verifying_layout
	verifying_layout = false
	if doc.has("generation_error"):
		status.text = str(doc.generation_error)
		if doc.get("search_limited", false) and search_depth < DEEPEST_SEARCH:
			search_depth *= 4
			status.text += " Yeniden denersen %d kat derin aranır." % search_depth
		special_boxes.report(SpecialBoxes.Verdict.FAILED, status.text)
		return
	if doc.is_empty():
		status.text = "Sınır içinde yeterli çözüm bulunamadı. Sütun veya deneme sayısını artırın."
		special_boxes.report(SpecialBoxes.Verdict.FAILED, status.text)
		return
	doc.erase("manual_specials")
	# Görünen düzen doğrulandıysa kutular değişmez, geri alma geçmişi geçerli kalır.
	var steps := special_boxes.history() if kept else []
	_display(doc)
	if kept:
		keep_layout = true
		special_boxes.restore_history(steps)
	doc.difficulty = preset.selected
	var lines := PackedStringArray()
	for order in doc.solutions:
		replay.add_item("Sıra %d" % (lines.size() + 1))
		lines.append("  ".join(order.map(func(col): return str(col + 1))))
	solutions.text = "\n\n".join(lines)
	status.text = "%d sıra tek tek seçimle doğrulandı. Paralel denemede hedef sırası değişebilir." % lines.size()
	if not lines.is_empty():
		special_boxes.report(SpecialBoxes.Verdict.SOLVED, "Doğrulandı · %d çözüm sırası bulundu." % lines.size())


func _map_problem(doc: Dictionary) -> String:
	var boards: Array = doc.get("boards", [])
	var issue := BoardRules.problem(doc.cells, boards, doc.get("hammers", []), doc.columns)
	if issue.is_empty():
		issue = MachineRules.problem(doc.cells, doc.palette.size(), doc.get("machines", []), boards, doc.columns)
	return issue


func _verified(preview = null) -> bool:
	if busy or solutions.text.is_empty() or title.text.strip_edges().is_empty():
		status.text = "Bölüm adını girin ve önce kutuları doğrulayın."
		return false
	board.doc.name = title.text.strip_edges()
	var export := _game_export_doc()
	var issue := _map_problem(export)
	if not issue.is_empty():
		status.text = issue
		return false
	var doc := Codec.decode(export)
	if doc.is_empty() or doc.get("solutions", []).is_empty():
		status.text = "Bölüm verisini, anahtar hücrelerini, benzersiz çift ID’lerini ve çözümü kontrol edin."
		return false
	for index in doc.solutions.size():
		var order = doc.solutions[index]
		var record: bool = preview != null and index == replay.selected
		if record:
			preview.merge(Codec.to_level(doc))
		if not order is Array or not Generator.wins(doc, order, null, preview if record else {}):
			status.text = "Çözüm güncel değil. Kutuları yeniden doğrulayın."
			return false
	return true


func _refresh_special_targets() -> void:
	var kinds: Array = board.doc.get("special_types", [])
	if not board.doc.is_empty() and not "hidden_box" in kinds:
		kinds.append("hidden_box")
		board.doc.special_types = kinds
	if not board.doc.is_empty() and "linked_box" not in kinds:
		kinds.append("linked_box")
	if not board.doc.is_empty() and "hidden_stack" not in kinds:
		kinds.append("hidden_stack")
	if not board.doc.is_empty() and "lock_box" not in kinds:
		kinds.append("lock_box")
	if not board.doc.is_empty() and "board" not in kinds:
		kinds.append("board")
	if not board.doc.is_empty() and "machine" not in kinds:
		kinds.append("machine")
	# Gizli ve bağlı kutuların kendi sekmesi var.
	kinds = kinds.filter(func(kind): return kind not in ["hidden_box", "linked_box"])
	var previous := special_kind.text
	special_kind.clear()
	special_target.clear()
	if kinds.is_empty():
		special_kind.add_item("Tür bulunmuyor")
		special_kind.disabled = true
		special_target.add_item("Önce kutuları üretin")
		special_target.disabled = true
		special_percent.editable = false
		special_limit.editable = false
		special_summary.text = "Henüz özel blok türü eklenmedi."
		_show_special_fields("")
		return
	special_kind.disabled = false
	special_percent.editable = true
	special_limit.editable = true
	for kind in kinds:
		special_kind.add_item(str(kind))
	for ci in board.doc.get("columns", []).size():
		for bi in board.doc.columns[ci].size():
			var box: Dictionary = board.doc.columns[ci][bi]
			special_target.add_item("Sütun %d · Kutu %d · renk %d" % [ci + 1, bi + 1, int(box.get("color", 0)) + 1])
			if box.has("key"):
				special_target.set_item_text(special_target.item_count - 1, "Kilit %d · S%d K%d · Anahtar (%d,%d)" % [box.key.id, ci + 1, bi + 1, box.key.x + 1, box.key.y + 1])
			special_target.set_item_metadata(special_target.item_count - 1, [ci, bi])
	for index in board.doc.get("manual_specials", []).size():
		var placement: Dictionary = board.doc.manual_specials[index]
		special_target.add_item("Sabit · sütun %d · kutu %d · %s" % [int(placement.column) + 1,
			int(placement.box) + 1, str(placement.type)])
		special_target.set_item_metadata(special_target.item_count - 1, ["manual", index])
	for item in board.doc.get("boards", []):
		special_target.add_item("Tahta %d · %d can · %d hücre" % [item.id, item.hp, item.cells.size()])
		special_target.set_item_metadata(special_target.item_count - 1, ["board", item])
	for item in board.doc.get("machines", []):
		special_target.add_item("Generatör %d · renk %d · %d kapasite" % [item.id, item.color + 1, item.capacity])
		special_target.set_item_metadata(special_target.item_count - 1, ["machine", item])
	for item in board.doc.get("hammers", []):
		special_target.add_item("Çekiç · sütun %d · sıra %d → tahta %d" % [item.column + 1, item.row + 1, item.target])
		special_target.set_item_metadata(special_target.item_count - 1, ["hammer", item])
	special_target.disabled = special_target.item_count == 0
	var selected := maxi(0, kinds.find(previous))
	special_kind.select(selected)
	_on_special_kind_changed(selected)


func _manual_special_placements() -> Array:
	var placements: Array = board.doc.get("manual_specials", []).duplicate(true)
	for ci in board.doc.get("columns", []).size():
		for bi in board.doc.columns[ci].size():
			var box: Dictionary = board.doc.columns[ci][bi]
			if box.get("special_fixed", false) and box.has("special_type"):
				placements.append({"column": ci, "box": bi, "color": box.color,
					"remaining": box.remaining, "type": box.special_type})
				if box.has("key"):
					placements.back().key = box.key.duplicate()
				if box.has("stack_size"):
					placements.back().stack_size = box.stack_size
					placements.back().show_count = box.show_count
				if box.has("pair_id"):
					placements.back().pair_id = box.pair_id
	return placements


# Yalnızca seçilen türün alanlarını gösterir. Tür yoksa hepsi gizlenir.
func _show_special_fields(kind: String) -> void:
	for field in [key_x, key_y, key_id]:
		field.visible = kind == "lock_box"
	for control in [stack_min, stack_max, stack_count]:
		control.visible = kind == "hidden_stack"
	for control in [board_paint, board_id, board_hp, hammer_column, hammer_row, board_min, board_max, board_size]:
		control.visible = kind == "board"
	for control in [machine_place, machine_area, machine_id, machine_color, machine_capacity, machine_min, machine_max, machine_reach]:
		control.visible = kind == "machine"


func _on_special_kind_changed(index: int) -> void:
	if index < 0 or index >= special_kind.item_count:
		return
	var kind := special_kind.get_item_text(index)
	var config: Dictionary = board.doc.get("special_blocks", {}).get(kind, {"percent": 0, "limit": 999})
	_loading_special_settings = true
	_show_special_fields(kind)
	if kind == "lock_box":
		key_x.max_value = board.doc.cells[0].size()
		key_y.max_value = board.doc.cells.size()
	machine_min.set_value_no_signal(config.get("min_capacity", 3))
	machine_max.set_value_no_signal(config.get("max_capacity", 8))
	machine_reach.set_value_no_signal(config.get("reach", 2))
	if kind == "machine":
		machine_color.max_value = board.doc.palette.size()
		_select_machine(machine_id.value)
	if (kind != "board" and board.tool == Canvas.Tool.BOARD) or (kind != "machine" and board.tool in [Canvas.Tool.MACHINE, Canvas.Tool.AREA]):
		board.tool = Canvas.Tool.BRUSH
		tool_buttons[0].button_pressed = true
	board_min.set_value_no_signal(config.get("min_hp", 1))
	board_max.set_value_no_signal(config.get("max_hp", 3))
	board_size.set_value_no_signal(config.get("size", 6))
	if kind == "board":
		_select_board(board_id.value)
	stack_min.set_value_no_signal(config.get("min_size", 1))
	stack_max.set_value_no_signal(config.get("max_size", 3))
	stack_count.set_pressed_no_signal(config.get("show_count", true))
	special_percent.value = int(config.get("percent", 0))
	special_limit.value = int(config.get("limit", 999))
	_loading_special_settings = false
	var count := 0
	for column in board.doc.get("columns", []):
		for box in column:
			if box.get("special_type", "") == kind:
				count += 1
	var fixed_count := _manual_special_placements().filter(func(place): return place.type == kind).size()
	if kind == "board":
		var boards: Array = board.doc.get("boards", [])
		special_summary.text = "Tahta · %d toplam, %d sabitlenmiş · %d çekiç" % [boards.size(),
			boards.filter(func(item): return item.get("fixed", false)).size(), board.doc.get("hammers", []).size()]
		return
	if kind == "machine":
		var machines: Array = board.doc.get("machines", [])
		special_summary.text = "Generatör · %d toplam, %d sabitlenmiş · %d ek arı" % [machines.size(),
			machines.filter(func(item): return item.get("fixed", false)).size(),
			machines.reduce(func(sum, item): return sum + item.capacity, 0)]
		return
	special_summary.text = "%s · %d toplam, %d sabitlenmiş" % [kind, count, fixed_count]


func _store_special_settings(_value: float) -> void:
	if _loading_special_settings or special_kind.disabled or special_kind.selected < 0:
		return
	var kind := special_kind.get_item_text(special_kind.selected)
	var settings: Dictionary = board.doc.get("special_blocks", {})
	settings[kind] = {"percent": int(special_percent.value), "limit": int(special_limit.value)}
	if kind == "machine":
		_order_range(machine_min, machine_max, _value)
		settings[kind].merge({"min_capacity": int(machine_min.value), "max_capacity": int(machine_max.value), "reach": int(machine_reach.value)})
	elif kind == "board":
		_order_range(board_min, board_max, _value)
		settings[kind].merge({"min_hp": int(board_min.value), "max_hp": int(board_max.value), "size": int(board_size.value)})
	elif kind == "hidden_stack":
		_order_range(stack_min, stack_max, _value)
		settings[kind].merge({"min_size": int(stack_min.value), "max_size": int(stack_max.value), "show_count": stack_count.button_pressed})
	board.doc.special_blocks = settings
	keep_layout = false
	_invalidate()


# Son değiştirilen sınır diğerini kendine taşır.
func _order_range(low: SpinBox, high: SpinBox, changed: float) -> void:
	if high.value >= low.value:
		return
	if changed == low.value:
		high.set_value_no_signal(low.value)
	else:
		low.set_value_no_signal(high.value)


func _start_area() -> void:
	board.tool = Canvas.Tool.AREA
	if board.current_machine().is_empty():
		status.text = "Önce generatörü mozaiğe yerleştirin."


func _select_machine(id: float) -> void:
	board.machine_id = int(id)
	var item := board.current_machine()
	if not item.is_empty():
		machine_color.set_value_no_signal(item.color + 1)
		machine_capacity.set_value_no_signal(item.capacity)
	board.machine_color = int(machine_color.value) - 1
	board.machine_capacity = int(machine_capacity.value)


func _set_machine() -> void:
	board.machine_color = int(machine_color.value) - 1
	board.machine_capacity = int(machine_capacity.value)
	var item := board.current_machine()
	if item.is_empty():
		return
	item.merge({"color": board.machine_color, "capacity": board.machine_capacity, "fixed": true}, true)
	board.queue_redraw()
	_refresh_special_targets()
	_invalidate()


func _select_board(id: float) -> void:
	board.board_id = int(id)
	var item := BoardRules.find(board.doc.get("boards", []), int(id))
	if not item.is_empty():
		board_hp.set_value_no_signal(item.hp)
	board.board_hp = int(board_hp.value)


func _set_board_hp(value: float) -> void:
	board.board_hp = int(value)
	var item := BoardRules.find(board.doc.get("boards", []), board.board_id)
	if item.is_empty():
		return
	item.hp = int(value)
	item.fixed = true
	board.queue_redraw()
	_refresh_special_targets()
	_invalidate()


func _hammer_add() -> void:
	var item := BoardRules.find(board.doc.get("boards", []), int(board_id.value))
	if item.is_empty():
		status.text = "Önce mozaikte %d numaralı tahtayı boyayın." % board_id.value
		return
	var hammer := {"column": int(hammer_column.value) - 1, "row": int(hammer_row.value) - 1, "target": item.id, "fixed": true}
	var hammers: Array = board.doc.get("hammers", []) + [hammer]
	# Kutu metni elle değişmiş olabilir. Satırı ekrandaki sıraya göre denetle.
	var columns := _read_columns()
	for column in mini(columns.size(), board.doc.columns.size()):
		if columns[column].size() == board.doc.columns[column].size():
			columns[column] = board.doc.columns[column]
	var issue := BoardRules.problem(board.doc.cells, board.doc.boards, hammers, columns)
	if not issue.is_empty():
		status.text = issue
		return
	item.fixed = true
	board.doc.hammers = hammers
	special_boxes.clear_history()
	_refresh_special_targets()
	_invalidate()


func _special_add() -> void:
	if special_kind.text == "machine":
		status.text = "Generatörü yerleştir düğmesini seçip mozaikte bir hücreye tıklayın."
		return
	if special_kind.text == "board":
		_hammer_add()
		return
	if special_target.disabled or special_target.item_count == 0:
		status.text = "Önce kutuları üretin."
		return
	var kind := special_kind.get_item_text(special_kind.selected)
	var target: Array = special_target.get_item_metadata(special_target.selected)
	if target[0] is String:
		status.text = "Kaydedilmiş sabit yerleşimi üretmeden yeniden atayamazsınız."
		return
	if BoardRules.inside_stack(board.doc.columns[target[0]], target[1]):
		status.text = "Önce yığını kaldırın."
		return
	if kind == "hidden_stack" and int(target[1]) == 0:
		status.text = "Gizli yığın başlangıçta ön sıraya yerleştirilemez."
		return
	var box: Dictionary = board.doc.columns[target[0]][target[1]]
	var settings: Dictionary = board.doc.get("special_blocks", {})
	var config: Dictionary = settings.get(kind, {"percent": 0, "limit": 999})
	if box.has("special_type") and box.special_type != kind:
		status.text = "Bu kutuda başka bir özel tür var. Önce onu silin."
		return
	var current_count := 0
	for column in board.doc.columns:
		for current_box in column:
			if current_box.get("special_type", "") == kind:
				current_count += 1
	if box.get("special_type", "") != kind and current_count >= int(config.get("limit", 999)):
		status.text = "Özel blok üst sınırına ulaşıldı."
		return
	if kind == "lock_box":
		var key := {"x": int(key_x.value) - 1, "y": int(key_y.value) - 1, "id": int(key_id.value)}
		for column in board.doc.columns:
			for other in column:
				if is_same(box, other) or not other.has("key"):
					continue
				if other.key.id == key.id or (other.key.x == key.x and other.key.y == key.y):
					status.text = "Her kilit için farklı bir ID ve anahtar hücresi seçin."
					return
		box.key = key
	elif kind == "hidden_stack":
		var room := SpecialBlockRules.stack_room(board.doc.columns[target[0]], target[1], int(stack_max.value),
			BoardRules.rows_in(board.doc.get("hammers", []), target[0]))
		if room < stack_min.value:
			status.text = "Yığın için yeterli ardışık normal kutu yok."
			return
		box.stack_size = room
		box.show_count = stack_count.button_pressed
	settings[kind] = config
	box.special_type = kind
	box.special_fixed = true
	board.doc.special_blocks = settings
	special_boxes.clear_history()
	_refresh_special_targets()
	_invalidate()


func _special_remove() -> void:
	if special_target.disabled or special_target.item_count == 0:
		status.text = "Önce kutuları üretin."
		return
	var target: Array = special_target.get_item_metadata(special_target.selected)
	if target[0] is String and target[0] != "manual":
		# Tahta silinince ona vuran çekiçler de gider.
		if target[0] == "board":
			board.doc.boards = board.doc.boards.filter(func(item): return not is_same(item, target[1]))
			board.doc.hammers = board.doc.get("hammers", []).filter(func(item): return item.target != target[1].id)
		elif target[0] == "machine":
			board.doc.machines = board.doc.machines.filter(func(item): return not is_same(item, target[1]))
		else:
			board.doc.hammers = board.doc.hammers.filter(func(item): return not is_same(item, target[1]))
			special_boxes.clear_history()
		board.queue_redraw()
		_refresh_special_targets()
		_invalidate()
		return
	if target[0] is String:
		var id: Variant = board.doc.manual_specials[target[1]].get("pair_id")
		board.doc.manual_specials.remove_at(int(target[1]))
		if id != null:
			board.doc.manual_specials = board.doc.manual_specials.filter(func(pin): return pin.get("pair_id") != id)
		_refresh_special_targets()
		_invalidate()
		return
	SpecialBlockRules.clear_box(board.doc.columns, Vector2i(target[0], target[1]))
	special_boxes.clear_history()
	_refresh_special_targets()
	_invalidate()


func _special_replay() -> void:
	if special_kind.disabled or special_kind.selected < 0:
		status.text = "Henüz özel blok türü eklenmedi."
		return
	$FirstEncounter.present(special_kind.get_item_text(special_kind.selected), true)


func _publication() -> Dictionary:
	return Codec.decode(_game_export_doc()) if _verified() else {}


func _game_export_doc() -> Dictionary:
	var result: Dictionary = board.doc.duplicate(true)
	result.erase("special_types")
	result.erase("special_blocks")
	result.erase("manual_specials")
	if result.get("settings") is Dictionary:
		result.settings.erase("special_types")
		result.settings.erase("special_blocks")
		result.settings.erase("manual_placements")
	for key in ["boards", "hammers", "machines"]:
		for item in result.get(key, []):
			item.erase("fixed")
		if result.get(key, []).is_empty():
			result.erase(key)
	for column in result.get("columns", []):
		for box in column:
			box.erase("special_fixed")
			if box.get("special_type", "") == "":
				box.erase("special_type")
	return result


func _save_dialog() -> void:
	if _verified():
		_dialog(true, true)


func _save(path: String) -> void:
	if not _verified():
		return
	if path.get_extension().to_lower() != "json":
		path += ".json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		status.text = "Dosya açılamadı."
		return
	file.store_string(JSON.stringify(_game_export_doc(), "\t"))
	file.flush()
	status.text = "Kaydedildi  ·  " + path if file.get_error() == OK else "Kaydetme başarısız."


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
			status.text = "Kayıtlı seçim uygulanamadı. Kutuları yeniden doğrulayın."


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
