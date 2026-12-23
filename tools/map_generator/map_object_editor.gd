extends HBoxContainer

## Tahta ve generatörleri harita üzerinde düzenler. Bölüm belgesini doğrudan kullanır.
## Hücre boyama ve geri alma geçmişi canvas.gd içindedir. Çekiçler ve kilitler kutu sütunlarında eklenir,
## kilitlerin anahtarları burada da görünür ve taşınır.
signal changed
signal settings_changed
signal verify_requested
signal rebuild_requested
signal tutorial_requested(kind: String)
## Kilidin kutusunu Özel kutular sekmesinde açar.
signal box_requested(at: Vector2i)

const Ui := preload("res://tools/map_generator/ui.gd")
const Canvas := preload("res://tools/map_generator/canvas.gd")
const BoardView := preload("res://src/board_view.gd")
const Rules := preload("res://src/core/special_block_rules.gd")
const LOCK := "lock_box"
const NAMES := {"board": "Tahta", "machine": "Generatör"}
const LISTS := {"board": "boards", "machine": "machines"}
const LIMIT := 999
## Tür başına otomatik üretim ayarları: anahtar, etiket, varsayılan, en az, en çok.
const SETTINGS := {
	"board": [["percent", "Olasılık", 0, 0, 100], ["limit", "Toplam sınır", 999, 0, 999],
		["min_hp", "En az can", 1, 1, 999], ["max_hp", "En çok can", 3, 1, 999], ["size", "En çok hücre", 6, 1, 999]],
	"machine": [["percent", "Olasılık", 0, 0, 100], ["limit", "Toplam sınır", 999, 0, 999],
		["min_capacity", "En az kapasite", 3, 1, 999], ["max_capacity", "En çok kapasite", 8, 1, 999], ["reach", "Alan uzaklığı", 2, 1, 999]],
}
const RANGES := {"min_hp": "max_hp", "min_capacity": "max_capacity"}
const TOOLS := [
	[Canvas.Tool.SELECT, "Seç", "select", "Haritadaki nesneyi seçer, belgeyi değiştirmez."],
	[Canvas.Tool.BOARD, "Tahta", "board", "Seçili tahtayı boyar. Seçim yoksa yeni tahta açar. Sağ tuş hücreyi çıkarır."],
	[Canvas.Tool.MACHINE, "Generatör", "machine", "Seçili generatörü taşır. Seçim yoksa yenisini koyar. Hücredeki kaynak kalkar."],
	[Canvas.Tool.AREA, "Besleme alanı", "area", "Seçili generatörün yenileyeceği hücreleri boyar. Sağ tuş çıkarır."],
	[Canvas.Tool.CLEAR, "Silgi", "eraser", "Hücredeki tahtayı veya generatörü kaldırır."],
	[Canvas.Tool.KEY, "Anahtar", "lock", "Seçili kilidin anahtarını tıklanan hücreye taşır."],
]

var doc := {}
var canvas := Canvas.new()
var kind := ""
var id := 0
## Haritanın sorununu metin olarak döndürür. Boş metin geçerli demektir.
var problem_of := Callable()
var fields := {}
var tool_buttons := {}
var new_buttons := {}
var strip := Label.new()
var zoom_label := Label.new()
var heading := Label.new()
var details := Label.new()
var hp := SpinBox.new()
var color := OptionButton.new()
var capacity := SpinBox.new()
var hp_row: Control
var color_row: Control
var capacity_row: Control
var pin_button: Button
var delete_button: Button
var box_button: Button
var undo_button: Button
var redo_button: Button
var verify_button: Button
var rebuild_button: Button
var list := VBoxContainer.new()
var confirm := ConfirmationDialog.new()
var _clearing := ""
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
	choose_tool(Canvas.Tool.SELECT)


func _build_left() -> void:
	var left := Ui.side(self, 236)
	Ui.label(left, "Araçlar", 18)
	var tools := GridContainer.new()
	tools.columns = 2
	left.add_child(tools)
	var group := ButtonGroup.new()
	for entry in TOOLS:
		var button := Ui.tool_button(tools, entry[1], entry[2], choose_tool.bind(entry[0]))
		button.toggle_mode = true
		button.button_group = group
		button.tooltip_text = "%s\nKısayol: %d" % [entry[3], tool_buttons.size() + 1]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tool_buttons[entry[0]] = button
	var fresh := _pair(left)
	for key in NAMES:
		new_buttons[key] = Ui.button(fresh, "+ " + NAMES[key], start_new.bind(key))
		new_buttons[key].tooltip_text = "Sıradaki boş numarayla yeni %s ekler." % NAMES[key].to_lower()
	var steps := _pair(left)
	undo_button = Ui.tool_button(steps, "Geri al", "undo", canvas.undo)
	redo_button = Ui.tool_button(steps, "Yinele", "redo", canvas.redo)
	undo_button.tooltip_text = "Ctrl+Z"
	redo_button.tooltip_text = "Ctrl+Y"
	for button in new_buttons.values() + [undo_button, redo_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	verify_button = Ui.button(left, "Görünen sırayı doğrula", verify_requested.emit, true)
	verify_button.tooltip_text = "Nesneleri ve kutuları yerinden oynatmadan çözüm arar. Ctrl+Enter"
	rebuild_button = Ui.button(left, "Kutuları üret ve doğrula", rebuild_requested.emit)
	rebuild_button.tooltip_text = "Otomatik tahta, çekiç ve generatörleri kutularla birlikte yeniden üretir. Elle konanlar korunur."
	for key in SETTINGS:
		var block := Ui.fold(left, NAMES[key] + " · otomatik üretim", true)
		for entry in SETTINGS[key]:
			var field := SpinBox.new()
			field.min_value = entry[3]
			field.max_value = entry[4]
			field.suffix = "%" if entry[0] == "percent" else ""
			field.value_changed.connect(_store.bind(key, entry[0]))
			_field(block, entry[1], field)
			fields[key + "." + entry[0]] = field
		Ui.button(block, "Otomatikleri sabitle", pin_kind.bind(key)).tooltip_text = "Üretim ve kayıt sabitlenen nesneleri korur."
		Ui.button(block, "Tümünü temizle…", ask_clear.bind(key))
		Ui.button(block, "İlk karşılaşmayı göster", tutorial_requested.emit.bind(key))


func _build_center() -> void:
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(center)
	var bar := HFlowContainer.new()
	center.add_child(bar)
	Ui.button(bar, "−", func(): canvas.magnify(0.8, canvas.size / 2))
	zoom_label.text = "%100"
	zoom_label.custom_minimum_size.x = 48
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(zoom_label)
	Ui.button(bar, "+", func(): canvas.magnify(1.25, canvas.size / 2))
	Ui.button(bar, "Sığdır", canvas.fit)
	strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	strip.custom_minimum_size.y = 64
	strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip.add_theme_stylebox_override("normal", Ui.surface("1c2534", 8))
	center.add_child(strip)
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.custom_minimum_size.y = 160
	canvas.tooltip_text = "Ctrl + tekerlek ile yakınlaştır. Orta tuşu basılı tutup sürükle."
	canvas.zoom_changed.connect(func(percent): zoom_label.text = "%%%d" % percent)
	canvas.pressed_cell.connect(select_at)
	canvas.painted.connect(_after_paint)
	center.add_child(canvas)


func _build_right() -> void:
	var right := Ui.side(self, 264)
	heading.add_theme_font_size_override("font_size", 18)
	right.add_child(heading)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(details)
	for field in [hp, capacity]:
		field.min_value = 1
		field.max_value = LIMIT
	hp.value_changed.connect(func(value): _edit_selected("hp", int(value)))
	capacity.value_changed.connect(func(value): _edit_selected("capacity", int(value)))
	color.item_selected.connect(func(index): _edit_selected("color", index))
	color.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row = _field(right, "Can", hp)
	color_row = _field(right, "Renk", color)
	capacity_row = _field(right, "Kapasite", capacity)
	var actions := _pair(right)
	pin_button = Ui.button(actions, "Sabitle", pin_selected)
	delete_button = Ui.button(actions, "Sil", func(): remove(kind, id))
	box_button = Ui.button(right, "Kutusuna git", func():
		var lock := selected()
		box_requested.emit(Vector2i(lock.column, lock.row)))
	box_button.tooltip_text = "Kilitli kutuyu Özel kutular sekmesinde açar."
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(list)


## Belgeyi gösterir. Aynı belge yeniden açılırsa seçim korunur.
func open(next: Dictionary) -> void:
	doc = next
	canvas.doc = next
	refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	if selected().is_empty():
		if canvas.tool in [Canvas.Tool.AREA, Canvas.Tool.KEY]:
			_set_tool(Canvas.Tool.SELECT)
		if canvas.tool == Canvas.Tool.SELECT or doc.is_empty():
			kind = ""
	for button in tool_buttons.values() + new_buttons.values() + [verify_button, rebuild_button]:
		button.disabled = doc.is_empty()
	undo_button.disabled = canvas.history.is_empty()
	redo_button.disabled = canvas.future.is_empty()
	_loading = true
	for key in SETTINGS:
		for entry in SETTINGS[key]:
			var field: SpinBox = fields[key + "." + entry[0]]
			field.editable = not doc.is_empty()
			field.value = config(key).get(entry[0], entry[2])
	_loading = false
	_details()
	_list()
	_guide()
	canvas.queue_redraw()


func items(of: String) -> Array:
	if of == LOCK:
		return Canvas.keys_of(doc)
	return doc.get(LISTS[of], [])


func selected() -> Dictionary:
	if kind.is_empty():
		return {}
	for item in items(kind):
		if item.id == id:
			return item
	return {}


func config(of: String) -> Dictionary:
	return doc.get("special_blocks", {}).get(of, {})


func _full(of: String) -> bool:
	return items(of).size() >= int(config(of).get("limit", LIMIT))


# --- Araçlar ve seçim

func choose_tool(next: int) -> void:
	# Araç başka türe aitse yeni nesneye geçer. Besleme alanı seçili generatör ister.
	if next == Canvas.Tool.BOARD and kind != "board":
		_aim("board")
	elif next == Canvas.Tool.MACHINE and kind != "machine":
		_aim("machine")
	elif next == Canvas.Tool.AREA and (kind != "machine" or selected().is_empty()):
		_set_tool(Canvas.Tool.SELECT)
		if items("machine").size() == 1:
			select("machine", items("machine")[0].id)
		else:
			_refuse("Önce listeden veya haritadan bir generatör seç.")
			return
	elif next == Canvas.Tool.KEY and (kind != LOCK or selected().is_empty()):
		_set_tool(Canvas.Tool.SELECT)
		if items(LOCK).size() != 1:
			_refuse("Kilit yok. Özel kutular sekmesinde Kilit aracıyla ekle." if items(LOCK).is_empty() else "Önce listeden veya haritadan bir anahtar seç.")
			return
		select(LOCK, items(LOCK)[0].id)
	_set_tool(next)
	refresh()


func _set_tool(next: int) -> void:
	canvas.tool = next as Canvas.Tool
	for key in tool_buttons:
		tool_buttons[key].set_pressed_no_signal(key == next)


## Sıradaki boş numaraya geçer. Nesne, haritaya ilk tıklamada oluşur.
func start_new(of: String) -> void:
	if _full(of):
		_refuse("%s sınırı dolu. Sınırı artır veya birini sil." % NAMES[of])
		return
	_aim(of)
	_set_tool(Canvas.Tool.BOARD if of == "board" else Canvas.Tool.MACHINE)
	refresh()


func _aim(of: String) -> void:
	var used := items(of).map(func(item): return int(item.id))
	kind = of
	id = 1
	while id in used:
		id += 1


func select(of: String, item_id: int) -> void:
	kind = of
	id = item_id
	if (canvas.tool == Canvas.Tool.BOARD and of != "board") or (canvas.tool in [Canvas.Tool.MACHINE, Canvas.Tool.AREA] and of != "machine") \
			or (canvas.tool == Canvas.Tool.KEY and of != LOCK):
		_set_tool(Canvas.Tool.SELECT)
	refresh()


func select_at(cell: Vector2i) -> void:
	for key in items(LOCK):
		if key.x == cell.x and key.y == cell.y:
			# Seçili anahtara yeniden tıklamak altındaki tahtayı seçer.
			if canvas.tool == Canvas.Tool.KEY or kind != LOCK or id != key.id:
				select(LOCK, key.id)
				return
	if canvas.tool == Canvas.Tool.KEY:
		move_key(cell)
		return
	for item in items("machine"):
		if item.x == cell.x and item.y == cell.y:
			select("machine", item.id)
			return
	for item in items("board"):
		if [cell.x, cell.y] in item.cells:
			select("board", item.id)
			return
	kind = ""
	refresh()


## Seçili kilidin anahtarını taşır. Taşınan yerleşim sonraki üretimde korunur.
func move_key(cell: Vector2i) -> void:
	var lock := selected()
	var at := Vector2i(lock.column, lock.row)
	var key := {"id": lock.id, "x": cell.x, "y": cell.y}
	var issue := Rules.key_problem(doc.columns, doc.cells, doc.get("machines", []), at, key)
	if not issue.is_empty():
		_refuse(issue)
		return
	_edit_lock(at, func(box): box.key = key)


func _edit_lock(at: Vector2i, action: Callable) -> void:
	_edit(func():
		var blocks: Dictionary = doc.get("special_blocks", {})
		blocks.get_or_add(LOCK, {"percent": 0, "limit": LIMIT})
		doc.special_blocks = blocks
		var box: Dictionary = doc.columns[at.x][at.y]
		action.call(box)
		box.special_fixed = true)


## Esc aracı bırakır, araç yoksa seçimi kaldırır.
func cancel() -> bool:
	if canvas.tool != Canvas.Tool.SELECT:
		_set_tool(Canvas.Tool.SELECT)
		if selected().is_empty():
			kind = ""
	elif not kind.is_empty():
		kind = ""
	else:
		return false
	refresh()
	return true


func handle_key(event: InputEventKey) -> bool:
	if event.keycode == KEY_ESCAPE:
		return cancel()
	if event.keycode == KEY_DELETE and LISTS.has(kind) and not selected().is_empty():
		remove(kind, id)
		return true
	if event.ctrl_pressed and event.keycode == KEY_Z and not event.shift_pressed:
		canvas.undo()
		return true
	if event.ctrl_pressed and event.keycode in [KEY_Y, KEY_Z]:
		canvas.redo()
		return true
	var index := Ui.digit(event)
	if index >= 0 and index < TOOLS.size() and not doc.is_empty():
		choose_tool(TOOLS[index][0])
		return true
	return false


func _after_paint() -> void:
	# Yeni generatörün ardından beslenecek hücreler seçilir.
	if canvas.tool == Canvas.Tool.MACHINE and not selected().is_empty() and selected().area.is_empty():
		_set_tool(Canvas.Tool.AREA)
	changed.emit()


# --- Düzenleme

func _edit(action: Callable, tag := "") -> void:
	canvas.remember(tag)
	action.call()
	changed.emit()


func _edit_selected(key: String, value: int) -> void:
	if _loading or doc.is_empty():
		return
	# Yerleştirilmemiş nesnenin değerleri tuvalde bekler.
	canvas.set({"hp": "board_hp", "color": "machine_color", "capacity": "machine_capacity"}[key], value)
	var item := selected()
	if item.is_empty():
		return
	_edit(func(): item.merge({key: value, "fixed": true}, true), "%s.%d.%s" % [kind, id, key])


func remove(of: String, item_id: int) -> void:
	_edit(func(): doc[LISTS[of]] = items(of).filter(func(item): return item.id != item_id))


func pin_selected() -> void:
	var item := selected()
	if item.is_empty():
		return
	if kind == LOCK:
		_edit_lock(Vector2i(item.column, item.row), func(_box): pass)
	else:
		_edit(func(): item.fixed = true)


func pin_kind(of: String) -> void:
	if items(of).all(func(item): return item.get("fixed", false)):
		_refuse("Sabitlenecek otomatik nesne yok.")
		return
	_edit(func():
		var ids := []
		for item in items(of):
			item.fixed = true
			ids.append(item.id)
		if of == "board":
			for hammer in doc.get("hammers", []):
				if hammer.target in ids:
					hammer.fixed = true)


func ask_clear(of: String) -> void:
	if items(of).is_empty():
		_refuse("Temizlenecek nesne yok.")
		return
	_clearing = of
	confirm.dialog_text = "%s · %d nesne silinecek." % [NAMES[of], items(of).size()]
	if of == "board":
		confirm.dialog_text += " Çekiçleri de silinir."
	confirm.popup_centered()


func clear_kind(of: String) -> void:
	_edit(func(): doc[LISTS[of]] = [])


func _store(value: float, of: String, key: String) -> void:
	if _loading or doc.is_empty():
		return
	var pinned := items(of).filter(func(item): return item.get("fixed", false)).size()
	if key == "limit" and value < pinned:
		refresh()
		_refuse("Sınır, elle konan %d nesnenin altına inemez." % pinned)
		return
	var blocks: Dictionary = doc.get("special_blocks", {})
	var own := {}
	for entry in SETTINGS[of]:
		own[entry[0]] = int(config(of).get(entry[0], entry[2]))
	own[key] = int(value)
	# Son değiştirilen sınır diğerini kendine taşır.
	for low in RANGES:
		var high: String = RANGES[low]
		if own.has(low) and own[low] > own[high]:
			own[high if key == low else low] = own[key]
	blocks[of] = own
	doc.special_blocks = blocks
	refresh()
	settings_changed.emit()


# --- Görünüm

func _refuse(issue: String) -> void:
	strip.text = issue
	strip.add_theme_color_override("font_color", Color("ffb4a2"))


func _guide() -> void:
	strip.add_theme_color_override("font_color", Color("cedded"))
	if doc.is_empty():
		strip.text = "Önce bir görsel veya bölüm aç."
		return
	var label := "%s %d" % [NAMES.get(kind, "Anahtar"), id]
	match canvas.tool:
		Canvas.Tool.BOARD:
			strip.text = "%s · Kapatılacak hücreleri sürükleyerek boya. Sağ tuş çıkarır." % label
		Canvas.Tool.MACHINE:
			strip.text = "%s · Duracağı hücreye tıkla. O hücredeki kaynak kalkar." % label
		Canvas.Tool.AREA:
			strip.text = "%s · Yenileyeceği hücreleri boya. Yalnızca kendi rengini besler." % label
		Canvas.Tool.CLEAR:
			strip.text = "Kaldırılacak tahta hücresine veya generatöre tıkla."
		Canvas.Tool.KEY:
			strip.text = "%s · Taşınacağı hücreye tıkla." % label
		_:
			strip.text = "Nesneye tıklayarak seç veya + ile yeni bir nesne ekle."
	var issue: String = problem_of.call(doc) if problem_of.is_valid() else ""
	if not issue.is_empty():
		strip.text += "\n" + issue
		strip.add_theme_color_override("font_color", Color("ffcf5c"))


func _details() -> void:
	var item := selected()
	var known := not item.is_empty()
	hp_row.visible = kind == "board"
	color_row.visible = kind == "machine"
	capacity_row.visible = kind == "machine"
	pin_button.disabled = not known or item.get("fixed", false)
	delete_button.disabled = not known
	delete_button.visible = kind != LOCK
	box_button.visible = kind == LOCK
	canvas.focus = []
	if kind.is_empty():
		heading.text = "Seçili nesne"
		details.text = "Seçim yok."
		return
	if kind == LOCK:
		if known:
			_lock_details(item)
		return
	heading.text = "%s %d" % [NAMES[kind], id]
	_loading = true
	if kind == "board":
		canvas.board_id = id
		canvas.board_hp = int(item.get("hp", canvas.board_hp))
		hp.value = canvas.board_hp
	else:
		canvas.machine_id = id
		canvas.machine_color = clampi(int(item.get("color", canvas.machine_color)), 0, doc.palette.size() - 1)
		canvas.machine_capacity = int(item.get("capacity", canvas.machine_capacity))
		capacity.value = canvas.machine_capacity
		color.clear()
		for i in doc.palette.size():
			color.add_icon_item(Ui.swatch(Color(doc.palette[i])), "%d   #%s" % [i + 1, doc.palette[i]])
		color.select(canvas.machine_color)
	_loading = false
	if not known:
		details.text = "Henüz yerleştirilmedi."
		return
	var origin := "elle" if item.get("fixed", false) else "otomatik"
	if kind == "board":
		canvas.focus = item.cells
		details.text = "%d hücre · %s\nÇekiç %d / %d\nÇekiçler Özel kutular sekmesinde eklenir." % [item.cells.size(), origin, _hammers(id), item.hp]
	else:
		canvas.focus = item.area + [[item.x, item.y]]
		details.text = "Sütun %d · Satır %d · %s\nBesleme alanı %d hücre\nKutularda %d ek arı gerekir." % [item.x + 1, item.y + 1, origin, item.area.size(), item.capacity]


func _lock_details(key: Dictionary) -> void:
	canvas.focus = [[key.x, key.y]]
	heading.text = "Anahtar %d" % key.id
	details.text = "Sütun %d · Satır %d · %s\nSütun %d · Kutu %d kilidini açar." % [key.x + 1, key.y + 1,
		"elle" if key.fixed else "otomatik", key.column + 1, key.row + 1]
	if items("board").any(func(board): return [key.x, key.y] in board.cells):
		details.text += "\nTahtanın altında. Tahta kırılmadan alınamaz."


func _hammers(board: int) -> int:
	return doc.get("hammers", []).filter(func(hammer): return hammer.target == board).size()


func _list() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	for of in NAMES:
		Ui.label(list, "%s (%d)" % [NAMES[of], items(of).size()], 16)
		for item in items(of):
			_entry(of, item)
		if items(of).is_empty():
			Ui.label(list, "Yok", 14)
	Ui.label(list, "Kilit ve anahtar (%d)" % items(LOCK).size(), 16)
	for key in items(LOCK):
		var row := Ui.row(list, 4)
		var button := Ui.button(row, "%d · kutu S%d K%d" % [key.id, key.column + 1, key.row + 1], select.bind(LOCK, key.id))
		button.icon = Ui.icon("lock")
		button.toggle_mode = true
		button.set_pressed_no_signal(kind == LOCK and key.id == id)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(row, "elle" if key.fixed else "oto", 13)
	if items(LOCK).is_empty():
		Ui.label(list, "Yok", 14)


func _entry(of: String, item: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	list.add_child(row)
	var caption := "%d · %d can · çekiç %d/%d" % [item.id, item.hp, _hammers(item.id), item.hp] if of == "board" \
		else "%d · %d kapasite" % [item.id, item.capacity]
	var button := Ui.button(row, caption, select.bind(of, int(item.id)))
	button.icon = Ui.swatch(BoardView.tint(item.id) if of == "board" else Color(doc.palette[item.color]))
	button.toggle_mode = true
	button.set_pressed_no_signal(of == kind and item.id == id)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if of == "board" and _hammers(item.id) < item.hp:
		button.add_theme_color_override("font_color", Color("ffcf5c"))
		button.tooltip_text = "Tahtayı kıracak çekiç eksik."
	Ui.label(row, "elle" if item.get("fixed", false) else "oto", 13)
	var close := Ui.button(row, "×", remove.bind(of, int(item.id)))
	close.custom_minimum_size = Vector2(28, 28)
	close.tooltip_text = "Nesneyi sil"


# --- Küçük arayüz parçaları

func _field(parent: Control, caption: String, field: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	Ui.label(row, caption, 14).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	return row


func _pair(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	return row
