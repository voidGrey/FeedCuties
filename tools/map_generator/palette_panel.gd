extends VBoxContainer

## Bölümün renkleri: ton düzenleme, kilitleme, fırça seçimi ve renk azaltma.
signal brush_selected(index: int)
signal colors_changed
signal reduce_requested(keep: Array)
signal undo_requested

const Ui := preload("res://tools/map_generator/ui.gd")
const LOCK := preload("res://tools/map_generator/lock.svg")
const UNLOCK := preload("res://tools/map_generator/unlock.svg")
const HINT := "Numara fırçayı seçer. Kilitli renk, görsel yeniden işlenirken korunur."
var doc := {}
var undo_button: Button
var keep_button: Button
var hint := Label.new()
var swatches := HFlowContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 9)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var actions := Ui.row(self, 8)
	Ui.label(actions, "Palet", 18).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_button = Ui.button(actions, "Geri al", undo_requested.emit)
	undo_button.tooltip_text = "Son renk azaltmayı geri alır."
	undo_button.disabled = true
	hint.text = HINT
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	add_child(hint)
	var area := Ui.scroll(self)
	area.custom_minimum_size.y = 125
	swatches.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swatches.add_theme_constant_override("h_separation", 8)
	swatches.add_theme_constant_override("v_separation", 8)
	area.add_child(swatches)
	keep_button = Ui.button(self, "Yalnız kilitli renkler", _keep)
	keep_button.disabled = true
	keep_button.tooltip_text = "Diğer hücreleri en yakın kilitli renge taşır."


func present(next: Dictionary, can_undo: bool) -> void:
	doc = next
	undo_button.disabled = not can_undo
	hint.text = HINT
	_update_locks()
	for child in swatches.get_children():
		swatches.remove_child(child)
		child.queue_free()
	for i in doc.palette.size():
		_swatch(i)


func show_brush(index: int) -> void:
	hint.text = "Fırça %d   ·   #%s   ·   Sağ tık siler" % [index + 1, doc.palette[index]]


func _swatch(i: int) -> void:
	var cell := Ui.card(swatches, 88)
	cell.get_parent().add_theme_stylebox_override("panel", Ui.surface("111927", 6))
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
			colors_changed.emit()
		hex.text = doc.palette[i])
	picker.color_changed.connect(func(tint):
		doc.palette[i] = tint.to_html(false)
		hex.text = doc.palette[i]
		colors_changed.emit())
	cell.add_child(picker)
	cell.add_child(hex)
	var line := Ui.row(cell, 2)
	var check := Button.new()
	check.toggle_mode = true
	check.button_pressed = i in doc.locks
	line.add_child(check)
	var brush := Ui.button(line, str(i + 1), brush_selected.emit.bind(i))
	brush.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brush.custom_minimum_size.y = 26
	brush.tooltip_text = "Bu renkle boya"
	var remove := Ui.button(line, "×", _remove.bind(i))
	remove.custom_minimum_size = Vector2(25, 26)
	remove.tooltip_text = "Kaldır ve hücreleri en yakın renge boya"
	remove.add_theme_color_override("font_color", Color("ff9b9b"))
	var reflect := func(on: bool):
		check.icon = LOCK if on else UNLOCK
		check.tooltip_text = "Kilidi aç" if on else "Kilitle • Görsel ayarları uygulanırken bu renk ve hücreleri değişmez."
		remove.disabled = on or doc.palette.size() == 1
	reflect.call(check.button_pressed)
	check.toggled.connect(func(on):
		if on:
			doc.locks.append(i)
		else:
			doc.locks.erase(i)
		reflect.call(on)
		_update_locks())


func _update_locks() -> void:
	var count: int = doc.locks.size()
	keep_button.disabled = count == 0 or count == doc.palette.size()
	keep_button.text = "Yalnız kilitli renkler (%d)" % count


func _remove(index: int) -> void:
	var keep := range(doc.palette.size())
	keep.erase(index)
	reduce_requested.emit(keep)


func _keep() -> void:
	var keep: Array = doc.locks.duplicate()
	keep.sort()
	reduce_requested.emit(keep)
