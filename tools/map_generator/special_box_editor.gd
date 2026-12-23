extends HBoxContainer

## Kutulara yerleşen bütün özel türleri ve çekiçleri görsel olarak düzenler. Bölüm belgesinin kutularını ve
## tür ayarlarını doğrudan kullanır. Yerleşim kuralları SpecialBlockRules içindedir.
signal changed
signal settings_changed
signal production_requested
signal verify_requested
signal tutorial_requested(kind: String)

enum Tool { SELECT, HIDE, LINK, STACK, LOCK, HAMMER, ERASE }
enum Verdict { STALE, SOLVED, FAILED }
const Ui := preload("res://tools/map_generator/ui.gd")
const BoardRules := preload("res://src/core/board_rules.gd")
const BoardView := preload("res://src/board_view.gd")
const KeyPicker := preload("res://tools/map_generator/key_picker.gd")
const Rules := preload("res://src/core/special_block_rules.gd")
const Grid := preload("res://tools/map_generator/special_box_grid.gd")
const NONE := Grid.NONE
## Tool sırasıyla düğme adı ve simgesi.
const TOOLS := [["Seç", "select"], ["Gizli", "hidden"], ["Bağlı", "link"], ["Yığın", "stack"],
	["Kilit", "lock"], ["Çekiç", "hammer"], ["Silgi", "eraser"]]
## Olasılığı ve sınırı burada ayarlanan türler. Çekiçler tahtalarla birlikte üretilir.
const KINDS := {"hidden_box": "Gizli kutu", "linked_box": "Bağlı çift", "hidden_stack": "Gizli yığın", "lock_box": "Kilitli kutu"}
const NAMES := {"hidden_box": "Gizli kutular", "linked_box": "Bağlı çiftler", "hidden_stack": "Gizli yığınlar", "lock_box": "Kilitli kutular", "hammer": "Çekiçler"}
const TITLES := {"hidden_box": "Gizli", "linked_box": "Bağlı", "hidden_stack": "Gizli yığın", "lock_box": "Kilitli"}
const DEFAULTS := {"percent": 0, "limit": 999}
## Türe özgü sayısal ayarlar: ad, en küçük, varsayılan.
const EXTRAS := {"linked_box": {"max_gap": ["Azami sıra farkı", 0, 0]},
	"hidden_stack": {"min_size": ["En az kutu", 1, 1], "max_size": ["En çok kutu", 1, 3]}}
const HISTORY := 100

var doc := {}
var tool := Tool.SELECT
var grid := Grid.new()
var scroll := ScrollContainer.new()
var tool_buttons := []
var brush := CheckBox.new()
var fields := {}
var stack_count := CheckBox.new()
var hammer_target := OptionButton.new()
var stack_panel := VBoxContainer.new()
var stack_size := SpinBox.new()
var stack_show := CheckBox.new()
## Seçili sıranın çekiçleri ve vurdukları tahtalar.
var hammer_panel := VBoxContainer.new()
var key_panel := VBoxContainer.new()
var key_map := KeyPicker.new()
var key_fields := {}
var verdict := Label.new()
var strip := Label.new()
var zoom_label := Label.new()
var line_mode := OptionButton.new()
var game_view := CheckBox.new()
var details := Label.new()
var pin_button: Button
var mate_button: Button
var counts := Label.new()
var search := LineEdit.new()
var filter := OptionButton.new()
var groups := VBoxContainer.new()
var undo_button: Button
var redo_button: Button
var verify_button: Button
var confirm := ConfirmationDialog.new()
var empty := VBoxContainer.new()
var empty_text := Label.new()
var center: Control
var _undo := []
var _redo := []
var _last_tag := ""
var _clearing := ""
var _folded := {}
var _loading := false


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_build_left()
	_build_center()
	_build_right()
	confirm.title = "Tümünü temizle"
	confirm.ok_button_text = "Temizle"
	confirm.cancel_button_text = "Vazgeç"
	confirm.confirmed.connect(func(): clear_kind(_clearing))
	add_child(confirm)
	_refresh()


func _build_left() -> void:
	var left := Ui.side(self, 236)
	Ui.label(left, "Araçlar", 18)
	var group := ButtonGroup.new()
	var tips := ["Kutuyu seçer, belgeyi değiştirmez.", "Seçili kutuyu veya tıklayacağın kutuyu gizler.",
		"İlk ucu, ardından komşu sütundaki eşini seç.", "Bu kutudan başlayan gizli yığın kurar. Boyut sınırları Gizli yığın ayarındadır.",
		"Kutuyu kilitler ve anahtarını boş bir kaynağa koyar. Yerini sağdaki haritadan değiştir.",
		"Tıklanan kutunun önüne çekiç koyar. Vuracağı tahtayı aşağıdan seç.",
		"Yalnızca niteliği siler. Çiftte iki ucu da temizler. Niteliksiz kutuda önündeki son çekici kaldırır."]
	var tools := GridContainer.new()
	tools.columns = 2
	left.add_child(tools)
	for i in Tool.size():
		var button := Ui.tool_button(tools, TOOLS[i][0], TOOLS[i][1], choose_tool.bind(i))
		button.toggle_mode = true
		button.button_group = group
		button.tooltip_text = "%s\nKısayol: %d" % [tips[i], i + 1]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tool_buttons.append(button)
	tool_buttons[0].button_pressed = true
	hammer_target.tooltip_text = "Çekicin vuracağı tahta"
	hammer_target.fit_to_longest_item = false
	hammer_target.clip_text = true
	hammer_target.hide()
	left.add_child(hammer_target)
	brush.text = "Fırça · art arda uygula"
	brush.tooltip_text = "Kapalıyken araç bir kez uygulanır. Esc önce bekleyen çifti, sonra fırçayı kapatır."
	brush.toggled.connect(func(on):
		if not on:
			_set_tool(Tool.SELECT))
	left.add_child(brush)
	var steps := HBoxContainer.new()
	left.add_child(steps)
	undo_button = Ui.tool_button(steps, "Geri al", "undo", undo)
	redo_button = Ui.tool_button(steps, "Yinele", "redo", redo)
	undo_button.tooltip_text = "Ctrl+Z"
	redo_button.tooltip_text = "Ctrl+Y"
	for button in [undo_button, redo_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for kind in KINDS:
		var block := Ui.fold(left, KINDS[kind], true)
		var entries := [["percent", "Olasılık", 100, 0], ["limit", "Toplam sınır", 999, 0]]
		for key in EXTRAS.get(kind, {}):
			entries.append([key, EXTRAS[kind][key][0], 999, EXTRAS[kind][key][1]])
		for entry in entries:
			var row := HBoxContainer.new()
			block.add_child(row)
			Ui.label(row, entry[1], 14).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var field := SpinBox.new()
			field.min_value = entry[3]
			field.max_value = entry[2]
			field.suffix = "%" if entry[0] == "percent" else ""
			field.value_changed.connect(_store.bind(kind, entry[0]))
			row.add_child(field)
			fields[kind + "." + entry[0]] = field
		if kind == "hidden_stack":
			stack_count.text = "Kalan sayıyı göster"
			stack_count.toggled.connect(_store_count)
			block.add_child(stack_count)
		Ui.button(block, "Otomatikleri yenile", refresh_auto.bind(kind)).tooltip_text = "Yalnızca bu türün otomatik yerleşimlerini yeniden dağıtır. Elle konanlar yerinde kalır."
		Ui.button(block, "Otomatikleri sabitle", pin_kind.bind(kind)).tooltip_text = "Üretim ve kayıt sabitlenen yerleşimleri korur."
		Ui.button(block, "Tümünü temizle…", ask_clear.bind(kind))
		Ui.button(block, "İlk karşılaşmayı göster", tutorial_requested.emit.bind(kind))


func _build_center() -> void:
	center = VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(center)
	var bar := HFlowContainer.new()
	center.add_child(bar)
	Ui.button(bar, "−", func(): grid.zoom(grid.unit / 1.2))
	zoom_label.text = "%100"
	zoom_label.custom_minimum_size.x = 48
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(zoom_label)
	Ui.button(bar, "+", func(): grid.zoom(grid.unit * 1.2))
	Ui.button(bar, "Genişliğe sığdır", grid.fit)
	for caption in ["Çizgi · seçili çift", "Çizgi · tümü", "Çizgi · kapalı"]:
		line_mode.add_item(caption)
	line_mode.item_selected.connect(func(index):
		grid.lines = index
		grid.queue_redraw())
	bar.add_child(line_mode)
	game_view.text = "Oyundaki görünüm"
	game_view.tooltip_text = "Gizli kutuları oyuncunun gördüğü paketle gösterir."
	game_view.toggled.connect(func(on):
		grid.game_view = on
		grid.queue_redraw())
	bar.add_child(game_view)
	strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	strip.custom_minimum_size.y = 64
	strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip.add_theme_stylebox_override("normal", Ui.surface("1c2534", 8))
	center.add_child(strip)
	var proof := HBoxContainer.new()
	proof.add_theme_constant_override("separation", 10)
	center.add_child(proof)
	verify_button = Ui.button(proof, "Yeniden çözüm ara ve doğrula", verify_requested.emit, true)
	verify_button.tooltip_text = "Görünen düzeni değiştirmeden çözüm arar. Otomatik yerleşimler yeniden dağıtılmaz. Ctrl+Enter"
	verify_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	verdict.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	verdict.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	verdict.add_theme_font_size_override("font_size", 14)
	proof.add_child(verdict)
	report(Verdict.STALE)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(scroll)
	scroll.add_child(grid)
	grid.zoomed.connect(func(percent): zoom_label.text = "%%%d" % percent)
	grid.clicked.connect(use_box)
	grid.opened.connect(_open_mate)
	grid.hovered.connect(_hover)
	grid.problem_at = pair_problem
	empty.alignment = BoxContainer.ALIGNMENT_CENTER
	empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(empty)
	empty_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty.add_child(empty_text)
	Ui.button(empty, "Üretim adımına git", production_requested.emit).size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _build_right() -> void:
	var right := Ui.side(self, 264)
	Ui.label(right, "Seçili kutu", 18)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(details)
	var actions := HBoxContainer.new()
	right.add_child(actions)
	pin_button = Ui.button(actions, "Sabitle", pin_selected)
	mate_button = Ui.button(actions, "Eşine git", func(): _open_mate(grid.selected))
	right.add_child(stack_panel)
	stack_size.prefix = "Yığındaki kutu"
	stack_size.min_value = 1
	stack_size.max_value = 999
	stack_size.value_changed.connect(func(_value): _store_stack())
	stack_panel.add_child(stack_size)
	stack_show.text = "Kalan sayıyı göster"
	stack_show.toggled.connect(func(_on): _store_stack())
	stack_panel.add_child(stack_show)
	right.add_child(hammer_panel)
	right.add_child(key_panel)
	Ui.label(key_panel, "Anahtarın yeri için haritaya tıkla", 13)
	key_map.picked.connect(func(cell): set_key({"x": cell.x, "y": cell.y}))
	key_panel.add_child(key_map)
	for entry in [["x", "Anahtar sütunu"], ["y", "Anahtar satırı"], ["id", "Çift ID"]]:
		var field := SpinBox.new()
		field.prefix = entry[1]
		field.min_value = 1
		field.max_value = 999
		field.value_changed.connect(func(value): set_key({entry[0]: int(value) - (0 if entry[0] == "id" else 1)}))
		key_panel.add_child(field)
		key_fields[entry[0]] = field
	counts.add_theme_font_size_override("font_size", 14)
	right.add_child(counts)
	search.placeholder_text = "Ara · 3,5 veya çift 2"
	search.tooltip_text = "Sütun ve kutu numarası ya da tek başına çift numarası yaz, Enter'a bas."
	search.text_submitted.connect(find)
	right.add_child(search)
	filter.add_item("Tür · tümü")
	filter.set_item_metadata(0, "")
	for kind in NAMES:
		filter.add_item("Tür · " + NAMES[kind].to_lower())
		filter.set_item_metadata(filter.item_count - 1, kind)
	filter.item_selected.connect(func(_index): _list())
	right.add_child(filter)
	groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(groups)


## Belgeyi gösterir. `reason` boş belgede kullanıcıya ne yapacağını söyler.
func open(next: Dictionary, reason := "") -> void:
	doc = next
	_cancel_pending()
	grid.selected = NONE
	var ready: bool = reason.is_empty() and doc.get("columns", []).any(func(column): return not column.is_empty())
	empty.visible = not ready
	scroll.visible = ready
	empty_text.text = reason if not reason.is_empty() else "Henüz kutu yok. Önce üretim adımında kutuları üret."
	_refresh()
	_guide()


func is_empty() -> bool:
	return empty.visible


func clear_history() -> void:
	_undo.clear()
	_redo.clear()
	_last_tag = ""
	if is_node_ready():
		_buttons()


## Aynı düzen doğrulanıp yeniden gösterildiğinde geçmişi taşır.
func history() -> Array:
	return [_undo.duplicate(), _redo.duplicate()]


func restore_history(steps: Array) -> void:
	_undo = steps[0]
	_redo = steps[1]
	_buttons()


func columns() -> Array:
	return [] if is_empty() else doc.columns


func config(kind: String) -> Dictionary:
	return doc.get("special_blocks", {}).get(kind, DEFAULTS)


func hammers() -> Array:
	return [] if is_empty() else doc.get("hammers", [])


## Çözümün durumu. Metin boşsa duruma uygun kısa açıklama yazılır.
func report(state: Verdict, text := "") -> void:
	verdict.text = text if not text.is_empty() else "Bu düzen henüz doğrulanmadı."
	verdict.add_theme_color_override("font_color", Color(["ffcf5c", "5df2a5", "ffb4a2"][state]))


## Bağlı çiftin iki ucu tek yerleşim sayılır.
func total(kind: String, fixed_only := false) -> int:
	var count := 0
	if kind == "hammer":
		return hammers().filter(func(item): return not fixed_only or item.get("fixed", false)).size()
	for column in columns():
		for box in column:
			if box.get("special_type", "") == kind and (not fixed_only or box.get("special_fixed", false)):
				count += 1
	return count >> 1 if kind == "linked_box" else count


# --- Araçlar

func choose_tool(next: int) -> void:
	var target := grid.selected
	_set_tool(next)
	# Fırça kapalıyken araç, seçili kutuya bir kez uygulanır.
	if next != Tool.SELECT and not brush.button_pressed and target != NONE:
		use_box(target)


func _set_tool(next: int) -> void:
	_cancel_pending()
	tool = next as Tool
	if not tool_buttons.is_empty():
		tool_buttons[next].set_pressed_no_signal(true)
		for i in tool_buttons.size():
			tool_buttons[i].set_pressed_no_signal(i == next)
	hammer_target.visible = tool == Tool.HAMMER
	grid.tail = tool == Tool.HAMMER
	_guide()


func use_box(at: Vector2i) -> void:
	if not grid.has_box(at):
		_use_end(at)
		return
	match tool:
		Tool.SELECT:
			_select(at)
		Tool.HIDE:
			_once(_hide(at))
		Tool.STACK:
			_once(_stack(at))
		Tool.LOCK:
			_once(_lock(at))
		Tool.HAMMER:
			_once(_hammer(at))
		Tool.ERASE:
			_once(_erase(at))
		Tool.LINK:
			_link(at)


# Sütun sonunda yalnızca çekiç durabilir.
func _use_end(at: Vector2i) -> void:
	if not grid.has_slot(at):
		return
	if tool == Tool.HAMMER:
		_once(_hammer(at))
	elif not grid.hammers_at(at).is_empty():
		if tool == Tool.ERASE:
			remove_hammer(grid.hammers_at(at).back())
			_once(true)
		else:
			_select(at)


# Başarısız tıklama aracı kapatmaz, kullanıcı başka bir kutu deneyebilir.
func _once(done: bool) -> void:
	if done and not brush.button_pressed:
		_set_tool(Tool.SELECT)


func _hide(at: Vector2i) -> bool:
	var box: Dictionary = columns()[at.x][at.y]
	var issue := Rules.hide_problem(columns(), at)
	var known: bool = box.get("special_type", "") == "hidden_box"
	if issue.is_empty() and known and box.get("special_fixed", false):
		issue = "Bu kutu zaten elle gizlenmiş."
	if issue.is_empty() and not known:
		issue = _full("hidden_box")
	if not issue.is_empty():
		return _refuse(issue)
	_edit(func():
		_ensure("hidden_box")
		box.special_type = "hidden_box"
		box.special_fixed = true)
	_select(at)
	return true


# Aynı türden otomatik yerleşime tıklamak onu sabitler.
func _keep(at: Vector2i, kind: String) -> bool:
	if columns()[at.x][at.y].get("special_fixed", false):
		return _refuse("%s zaten elle konmuş. Ayrıntısı sağ panelde." % KINDS[kind])
	_select(at)
	pin_selected()
	return true


func _stack(at: Vector2i) -> bool:
	var box: Dictionary = columns()[at.x][at.y]
	if box.get("special_type", "") == "hidden_stack":
		return _keep(at, "hidden_stack")
	var splits := BoardRules.rows_in(hammers(), at.x)
	var issue := Rules.stack_problem(columns(), at, _setting("hidden_stack", "min_size"), splits)
	if issue.is_empty():
		issue = _full("hidden_stack")
	if not issue.is_empty():
		return _refuse(issue)
	_edit(func():
		_ensure("hidden_stack")
		box.stack_size = Rules.stack_room(columns()[at.x], at.y, _setting("hidden_stack", "max_size"), splits)
		box.show_count = config("hidden_stack").get("show_count", true)
		box.special_type = "hidden_stack"
		box.special_fixed = true)
	_select(at)
	return true


func _lock(at: Vector2i) -> bool:
	var box: Dictionary = columns()[at.x][at.y]
	if box.get("special_type", "") == "lock_box":
		return _keep(at, "lock_box")
	var issue := Rules.lock_problem(columns(), at)
	if issue.is_empty():
		issue = _full("lock_box")
	var key := Rules.free_key(columns(), doc.cells)
	if issue.is_empty() and key.is_empty():
		issue = "Anahtar için boş kaynak hücresi kalmadı."
	if not issue.is_empty():
		return _refuse(issue)
	_edit(func():
		_ensure("lock_box")
		box.key = key
		box.special_type = "lock_box"
		box.special_fixed = true)
	_select(at)
	return true


## Çekiç, `at` kutusu ön sıraya gelince çalışır. Sütun sonu son kutudan sonrasıdır.
func _hammer(at: Vector2i) -> bool:
	if hammer_target.item_count == 0 or hammer_target.selected < 0:
		return _refuse("Vurulacak tahta yok. Önce Harita nesneleri sekmesinde bir tahta boyayın.")
	var item := {"column": at.x, "row": at.y, "target": int(hammer_target.get_selected_metadata()), "fixed": true}
	var issue := BoardRules.problem(doc.cells, doc.get("boards", []), hammers() + [item], columns())
	if not issue.is_empty():
		return _refuse(issue)
	_edit(func():
		# Üretim, çekici sabit olan tahtayı da korumalı.
		BoardRules.find(doc.boards, item.target).fixed = true
		doc.hammers = hammers() + [item])
	_aim_missing(item.target)
	_select(at)
	return true


# Canı kadar çekici olan tahtadan sonra çekici eksik ilk tahtaya geçer.
func _aim_missing(target: int) -> void:
	if _missing(BoardRules.find(doc.boards, target)) > 0:
		return
	for i in hammer_target.item_count:
		if _missing(BoardRules.find(doc.boards, hammer_target.get_item_metadata(i))) > 0:
			hammer_target.select(i)
			return


func _missing(board: Dictionary) -> int:
	return int(board.hp) - hammers().filter(func(item): return item.target == board.id).size()


## Yerleşmiş çekicin vuracağı tahtayı değiştirir. Çekiç ve yeni tahtası üretimde korunur.
func retarget_hammer(item: Dictionary, target: int) -> void:
	if int(item.target) == target:
		return
	_edit(func():
		item.target = target
		item.fixed = true
		BoardRules.find(doc.boards, target).fixed = true)


func remove_hammer(item: Dictionary) -> void:
	_edit(func(): doc.hammers = hammers().filter(func(other): return not is_same(other, item)))


# Seçili yığının boyutunu ve sayacını değiştirir.
func _store_stack() -> void:
	var at := grid.selected
	if _loading or not grid.has_box(at) or not columns()[at.x][at.y].has("stack_size"):
		return
	var box: Dictionary = columns()[at.x][at.y]
	var bare: Array = columns()[at.x].duplicate()
	bare[at.y] = {}
	var room := Rules.stack_room(bare, at.y, 999, BoardRules.rows_in(hammers(), at.x))
	if stack_size.value > room:
		_details()
		_refuse("Bu yığına en çok %d kutu sığar." % room)
		return
	_edit(func():
		_ensure("hidden_stack")
		box.stack_size = int(stack_size.value)
		box.show_count = stack_show.button_pressed
		box.special_fixed = true, "stack%s" % at)


## Seçili kilidin anahtarında yalnızca verilen alanları değiştirir.
func set_key(change: Dictionary) -> void:
	var at := grid.selected
	if _loading or not grid.has_box(at) or not columns()[at.x][at.y].has("key"):
		return
	var box: Dictionary = columns()[at.x][at.y]
	var key := {"id": int(box.key.id), "x": int(box.key.x), "y": int(box.key.y)}
	key.merge(change, true)
	var issue := Rules.key_problem(columns(), doc.cells, doc.get("machines", []), at, key)
	if not issue.is_empty():
		_details()
		_refuse(issue)
		return
	_edit(func():
		_ensure("lock_box")
		box.key = key
		box.special_fixed = true, "key%s" % at)


func _link(at: Vector2i) -> void:
	if grid.pending == at:
		_cancel_pending()
		_guide()
		return
	var issue := pair_problem(at)
	if issue.is_empty() and grid.pending == NONE:
		issue = _full("linked_box")
	if not issue.is_empty():
		_refuse(issue)
		return
	if grid.pending == NONE:
		grid.pending = at
		grid.queue_redraw()
		_guide()
		return
	var ends := [grid.pending, at]
	grid.pending = NONE
	_edit(func():
		_ensure("linked_box")
		var id := "manual-%d" % Time.get_ticks_usec()
		for end in ends:
			columns()[end.x][end.y].merge({"special_type": "linked_box", "special_fixed": true, "pair_id": id}, true))
	_select(at)
	_once(true)


## İlk uç beklerken eş adayını, beklemiyorken yeni ilk ucu denetler.
func pair_problem(at: Vector2i) -> String:
	if grid.pending == NONE:
		return Rules.pair_problem(columns(), at)
	return Rules.pair_problem(columns(), grid.pending, at, int(config("linked_box").get("max_gap", 0)))


func _erase(at: Vector2i) -> bool:
	if not columns()[at.x][at.y].has("special_type"):
		var own := grid.hammers_at(at)
		if not own.is_empty():
			remove_hammer(own.back())
			return true
		return _refuse("Bu kutuda silinecek nitelik yok.")
	remove(at)
	return true


func remove(at: Vector2i) -> void:
	_edit(func(): Rules.clear_box(columns(), at))


func _full(kind: String) -> String:
	if total(kind) < int(config(kind).get("limit", 999)):
		return ""
	return "%s sınırı dolu. Sınırı artırın veya bir yerleşimi silin." % KINDS[kind]


func _refuse(issue: String) -> bool:
	strip.text = issue if grid.pending == NONE else "%s\n%s" % [_first_end(), issue]
	strip.add_theme_color_override("font_color", Color("ffb4a2"))
	return false


## Esc önce bekleyen çifti, ardından fırçayı veya aracı bırakır.
func cancel() -> bool:
	if grid.pending != NONE:
		_cancel_pending()
		_guide()
		return true
	if brush.button_pressed or tool != Tool.SELECT:
		brush.set_pressed_no_signal(false)
		_set_tool(Tool.SELECT)
		return true
	return false


func _cancel_pending() -> void:
	grid.pending = NONE
	grid.queue_redraw()


func handle_key(event: InputEventKey) -> bool:
	if event.keycode == KEY_ESCAPE:
		return cancel()
	if event.ctrl_pressed and event.keycode == KEY_Z and not event.shift_pressed:
		undo()
		return true
	if event.ctrl_pressed and (event.keycode == KEY_Y or event.keycode == KEY_Z):
		redo()
		return true
	var index := Ui.digit(event)
	if index >= 0 and index < TOOLS.size() and not is_empty():
		choose_tool(index)
		return true
	return false


# --- Toplu işlemler ve ayarlar

func pin_selected() -> void:
	var at := grid.selected
	if not grid.has_box(at):
		return
	_edit(func():
		for end in [at, grid.mates.get(at, at)]:
			columns()[end.x][end.y].special_fixed = true
		_ensure(columns()[at.x][at.y].special_type))


func pin_kind(kind: String) -> void:
	if total(kind) == total(kind, true):
		_refuse("Sabitlenecek otomatik yerleşim yok.")
		return
	_edit(func():
		_ensure(kind)
		for column in columns():
			for box in column:
				if box.get("special_type", "") == kind:
					box.special_fixed = true)


## Seçilen türün otomatiklerini yeniden dağıtır. Diğer türler geçici olarak sabit sayılır.
func refresh_auto(kind: String, seed_value := 0) -> bool:
	if is_empty():
		return false
	var draft: Array = columns().duplicate(true)
	var held := []
	var blocks := {}
	var types: Array = doc.get("special_types", []).duplicate()
	for known in KINDS:
		if known not in types:
			types.append(known)
	for other in types:
		blocks[other] = {"percent": 0, "limit": 2147483647, "max_gap": 2147483647}
	blocks[kind] = config(kind)
	for ci in draft.size():
		for bi in draft[ci].size():
			var box: Dictionary = draft[ci][bi]
			if box.has("special_type") and box.special_type != kind and not box.get("special_fixed", false):
				box.special_fixed = true
				held.append(Vector2i(ci, bi))
	var result := Rules.apply(draft, {"special_blocks": blocks}, types,
		seed_value if seed_value > 0 else randi(), doc.cells, doc.get("hammers", []))
	if result.is_empty():
		return _refuse("Otomatikler yenilenemedi. Sabit yerleşimleri ve sınırı kontrol edin. Mevcut düzen korundu.")
	for at in held:
		result[at.x][at.y].erase("special_fixed")
	_edit(func():
		_ensure(kind)
		doc.columns = result)
	strip.text = "%s · %d otomatik yerleşim." % [KINDS[kind], total(kind) - total(kind, true)]
	return true


func ask_clear(kind: String) -> void:
	if total(kind) == 0:
		_refuse("Temizlenecek yerleşim yok.")
		return
	_clearing = kind
	confirm.dialog_text = "%s · %d yerleşim silinecek. Kutular yerinde kalır." % [KINDS[kind], total(kind)]
	confirm.popup_centered()


func clear_kind(kind: String) -> void:
	_edit(func():
		for ci in columns().size():
			for bi in columns()[ci].size():
				if columns()[ci][bi].get("special_type", "") == kind:
					Rules.clear_box(columns(), Vector2i(ci, bi)))


func _ensure(kind: String) -> void:
	var blocks: Dictionary = doc.get("special_blocks", {})
	if not blocks.has(kind):
		blocks[kind] = DEFAULTS.duplicate()
	doc.special_blocks = blocks


func _setting(kind: String, key: String) -> int:
	return int(config(kind).get(key, DEFAULTS[key] if DEFAULTS.has(key) else EXTRAS[kind][key][2]))


func _store_count(on: bool) -> void:
	if _loading or doc.is_empty():
		return
	_remember("hidden_stack.show_count")
	_ensure("hidden_stack")
	doc.special_blocks.hidden_stack.show_count = on
	_refresh()
	settings_changed.emit()


func _store(value: float, kind: String, key: String) -> void:
	if _loading or doc.is_empty():
		return
	var field: SpinBox = fields[kind + "." + key]
	var issue := ""
	if key == "limit" and value < total(kind, true):
		issue = "Sınır, elle konan %d yerleşimin altına inemez." % total(kind, true)
	elif key == "max_gap" and _widest_pair() > value:
		issue = "Sabit çiftlerin sıra farkı bu sınırı aşıyor."
	if not issue.is_empty():
		field.set_value_no_signal(_setting(kind, key))
		_refuse(issue)
		return
	_remember(kind + "." + key)
	_ensure(kind)
	doc.special_blocks[kind][key] = int(value)
	# Elle değiştirilen ayar artık zorluk hazır ayarına ait değildir.
	doc.special_blocks[kind].erase("auto")
	# Son değiştirilen yığın sınırı diğerini kendine taşır.
	if key == "min_size" and _setting(kind, "max_size") < value:
		doc.special_blocks[kind].max_size = int(value)
	elif key == "max_size" and _setting(kind, "min_size") > value:
		doc.special_blocks[kind].min_size = int(value)
	_guide()
	_refresh()
	settings_changed.emit()


func _widest_pair() -> int:
	var widest := 0
	for at in grid.mates:
		if columns()[at.x][at.y].get("special_fixed", false):
			widest = maxi(widest, absi(at.y - grid.mates[at].y))
	return widest


# --- Geçmiş

func _snapshot() -> Dictionary:
	var blocks := {}
	for kind in KINDS:
		if doc.get("special_blocks", {}).has(kind):
			blocks[kind] = doc.special_blocks[kind].duplicate()
	return {"columns": doc.get("columns", []).duplicate(true), "blocks": blocks, "hammers": doc.get("hammers", []).duplicate(true)}


# Aynı ayarın art arda değişimi tek adımda geri alınır.
func _remember(tag := "") -> void:
	if tag.is_empty() or tag != _last_tag:
		_undo.append(_snapshot())
		if _undo.size() > HISTORY:
			_undo.pop_front()
	_last_tag = tag
	_redo.clear()


func _edit(action: Callable, tag := "") -> void:
	_remember(tag)
	action.call()
	_refresh()
	_guide()
	changed.emit()


func undo() -> void:
	_travel(_undo, _redo)


func redo() -> void:
	_travel(_redo, _undo)


func _travel(from: Array, to: Array) -> void:
	if from.is_empty():
		return
	to.append(_snapshot())
	var state: Dictionary = from.pop_back()
	_last_tag = ""
	doc.columns = state.columns
	# Tahta bu arada haritadan silinmiş olabilir.
	doc.hammers = state.hammers.filter(func(item): return not BoardRules.find(doc.get("boards", []), item.target).is_empty())
	var blocks: Dictionary = doc.get("special_blocks", {})
	for kind in KINDS:
		blocks.erase(kind)
	blocks.merge(state.blocks)
	doc.special_blocks = blocks
	_cancel_pending()
	_refresh()
	_guide()
	changed.emit()


# --- Görünüm

func _select(at: Vector2i) -> void:
	grid.selected = at
	grid.queue_redraw()
	_details()
	_guide()


func go_to(at: Vector2i) -> void:
	_select(at)
	grid.focus_box(at)


func _open_mate(at: Vector2i) -> void:
	if grid.mates.has(at):
		go_to(grid.mates[at])


func find(query: String) -> bool:
	var values := []
	for part in RegEx.create_from_string("\\d+").search_all(query):
		values.append(part.get_string().to_int())
	if values.size() == 2:
		var at := Vector2i(values[0] - 1, values[1] - 1)
		if grid.has_box(at):
			go_to(at)
			return true
	elif values.size() == 1:
		for at in grid.mates:
			if grid.numbers[columns()[at.x][at.y].pair_id] == values[0]:
				go_to(at)
				return true
	return _refuse("“%s” bulunamadı. Sütun,kutu veya çift numarası yazın." % query)


func _hover(at: Vector2i) -> void:
	if grid.pending == NONE:
		return
	_guide()
	if at != NONE and at != grid.pending:
		var issue := pair_problem(at)
		strip.text = "%s\n%s · %s" % [_first_end(), _place(at), "uygun eş" if issue.is_empty() else issue]


func _first_end() -> String:
	var box: Dictionary = columns()[grid.pending.x][grid.pending.y]
	return "İlk uç · %s · renk %d · %d arı" % [_place(grid.pending), box.color + 1, box.remaining]


# Bekleyen ilk uç, sütunlar kaydırılsa da bu şeritte kalır.
func _guide() -> void:
	strip.add_theme_color_override("font_color", Color("cedded"))
	if grid.pending != NONE:
		strip.text = _first_end() + "\nYeşil çerçeveli bir eş seç, Esc ile vazgeç."
		return
	strip.text = ["Kutuya tıkla. Çift tıklama bağlı kutunun eşine gider.", "Gizlenecek kutuya tıkla.",
		"Çiftin ilk ucuna tıkla.", "Yığının başlayacağı kutuya tıkla. Ön sıra seçilemez.", "Kilitlenecek kutuya tıkla.",
		"Çekicin önüne konacağı kutuya veya sütun sonuna tıkla." if hammer_target.item_count > 0 else "Vurulacak tahta yok. Önce Harita nesneleri sekmesinde bir tahta boyayın.",
		"Niteliği silinecek kutuya tıkla."][tool]


func _place(at: Vector2i) -> String:
	return "Sütun %d · Kutu %d" % [at.x + 1, at.y + 1]


func _refresh() -> void:
	grid.present(columns(), doc.get("palette", []), hammers())
	_fill_targets()
	if not grid.has_box(grid.selected) and grid.hammers_at(grid.selected).is_empty():
		grid.selected = NONE
	grid.marked = []
	_loading = true
	for kind in KINDS:
		for key in DEFAULTS.keys() + EXTRAS.get(kind, {}).keys():
			fields[kind + "." + key].value = _setting(kind, key)
	stack_count.button_pressed = config("hidden_stack").get("show_count", true)
	_loading = false
	_details()
	_buttons()
	_list()


func _fill_targets() -> void:
	var before: Variant = hammer_target.get_selected_metadata() if hammer_target.selected >= 0 else null
	_fill_boards(hammer_target, before)
	hammer_target.disabled = hammer_target.item_count == 0


func _fill_boards(choice: OptionButton, target: Variant) -> void:
	choice.clear()
	for board in doc.get("boards", []):
		choice.add_item("Tahta %d · %d / %d çekiç" % [board.id, board.hp - _missing(board), board.hp])
		choice.set_item_icon(choice.item_count - 1, Ui.swatch(BoardView.tint(board.id)))
		choice.set_item_metadata(choice.item_count - 1, int(board.id))
		if target != null and int(board.id) == target:
			choice.select(choice.item_count - 1)


func _buttons() -> void:
	undo_button.disabled = _undo.is_empty()
	redo_button.disabled = _redo.is_empty()
	verify_button.disabled = is_empty()


func _details() -> void:
	var at := grid.selected
	var box: Dictionary = columns()[at.x][at.y] if grid.has_box(at) else {}
	_show_hammers(at)
	pin_button.disabled = not box.has("special_type") or box.get("special_fixed", false)
	mate_button.disabled = not grid.mates.has(at)
	stack_panel.visible = box.has("stack_size")
	key_panel.visible = box.has("key")
	_loading = true
	if box.has("stack_size"):
		stack_size.value = box.stack_size
		stack_show.button_pressed = box.show_count
	if box.has("key"):
		key_fields.x.max_value = doc.cells[0].size()
		key_fields.y.max_value = doc.cells.size()
		key_fields.x.value = box.key.x + 1
		key_fields.y.value = box.key.y + 1
		key_fields.id.value = box.key.id
		key_map.present(doc, box.key)
	_loading = false
	if box.is_empty():
		details.text = "Seçim yok." if at == NONE else "Sütun %d · sütun sonu" % (at.x + 1)
		return
	details.text = "%s\nRenk %d · %d arı" % [_place(at), box.color + 1, box.remaining]
	if box.has("special_type"):
		details.text += "\n%s · %s" % [TITLES.get(box.special_type, box.special_type), "elle" if box.get("special_fixed", false) else "otomatik"]
	if grid.mates.has(at):
		details.text += "\nÇift %d · eşi %s" % [grid.numbers[box.pair_id], _place(grid.mates[at])]
	if grid.stacked.has(at) and grid.stacked[at] != at:
		details.text += "\n%s kutusundaki yığının içinde" % _place(grid.stacked[at])


func _show_hammers(at: Vector2i) -> void:
	for child in hammer_panel.get_children():
		hammer_panel.remove_child(child)
		child.queue_free()
	var own := grid.hammers_at(at)
	hammer_panel.visible = not own.is_empty()
	if own.is_empty():
		return
	Ui.label(hammer_panel, "Öndeki çekicin vuracağı tahta" if own.size() == 1 else "Öndeki çekiçlerin vuracağı tahtalar", 13)
	for item in own:
		var row := Ui.row(hammer_panel, 4)
		var choice := OptionButton.new()
		choice.fit_to_longest_item = false
		choice.clip_text = true
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_fill_boards(choice, int(item.target))
		choice.item_selected.connect(func(index): retarget_hammer(item, choice.get_item_metadata(index)))
		row.add_child(choice)
		var close := Ui.button(row, "×", remove_hammer.bind(item))
		close.custom_minimum_size = Vector2(28, 28)
		close.tooltip_text = "Çekici kaldır"


func _list() -> void:
	for child in groups.get_children():
		groups.remove_child(child)
		child.queue_free()
	var found := {}
	for ci in columns().size():
		for bi in columns()[ci].size():
			var at := Vector2i(ci, bi)
			var kind: String = columns()[ci][bi].get("special_type", "")
			# Çift, listede ilk ucuyla bir kez yer alır.
			if not kind.is_empty() and not (grid.mates.has(at) and grid.mates[at] < at):
				found.get_or_add(kind, []).append(at)
	var lines := PackedStringArray()
	for kind in NAMES:
		if total(kind) > 0:
			lines.append("%s · %d elle, %d otomatik" % [NAMES[kind], total(kind, true), total(kind) - total(kind, true)])
	counts.text = "Henüz özel kutu yok." if lines.is_empty() else "\n".join(lines)
	var wanted: String = filter.get_selected_metadata() if filter.selected >= 0 else ""
	for kind in found:
		if not wanted.is_empty() and kind != wanted:
			continue
		var group := Ui.fold(groups, "%s (%d)" % [NAMES.get(kind, kind), found[kind].size()], _folded.get(kind, false))
		group.get_parent().folding_changed.connect(func(on): _folded[kind] = on)
		for at in found[kind]:
			_entry(group, at)
	if hammers().is_empty() or wanted not in ["", "hammer"]:
		return
	var tools := Ui.fold(groups, "%s (%d)" % [NAMES.hammer, hammers().size()], _folded.get("hammer", false))
	tools.get_parent().folding_changed.connect(func(on): _folded["hammer"] = on)
	for item in hammers():
		_hammer_entry(tools, item)


func _hammer_entry(parent: Control, item: Dictionary) -> void:
	var at := Vector2i(item.column, item.row)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	var button := Ui.button(row, "S%d K%d → tahta %d" % [at.x + 1, at.y + 1, item.target], func():
		go_to(at))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 28
	button.mouse_entered.connect(_mark.bind([at]))
	button.mouse_exited.connect(_mark.bind([]))
	Ui.label(row, "elle" if item.get("fixed", false) else "oto", 13)
	var close := Ui.button(row, "×", remove_hammer.bind(item))
	close.custom_minimum_size = Vector2(28, 28)
	close.tooltip_text = "Çekici kaldır"


func _entry(parent: Control, at: Vector2i) -> void:
	var ends := [at, grid.mates[at]] if grid.mates.has(at) else [at]
	var box: Dictionary = columns()[at.x][at.y]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.set_meta("ends", ends)
	parent.add_child(row)
	if ends.size() > 1:
		Ui.label(row, "%d" % grid.numbers[box.pair_id], 14)
	for end in ends:
		var button := Ui.button(row, "S%d K%d" % [end.x + 1, end.y + 1], go_to.bind(end))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 28
		button.mouse_entered.connect(_mark.bind(ends))
		button.mouse_exited.connect(_mark.bind([]))
	Ui.label(row, "elle" if box.get("special_fixed", false) else "oto", 13)
	var close := Ui.button(row, "×", remove.bind(at))
	close.custom_minimum_size = Vector2(28, 28)
	close.tooltip_text = "Yalnızca niteliği kaldır"


func _mark(ends: Array) -> void:
	grid.marked = ends
	grid.queue_redraw()
