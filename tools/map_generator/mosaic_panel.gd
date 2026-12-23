extends VBoxContainer

## Mozaiğin tuvali ve boyama araçları.
const Ui := preload("res://tools/map_generator/ui.gd")
const Canvas := preload("res://tools/map_generator/canvas.gd")
const TOOLS := [
	["Fırça", "brush", "Sürükleyerek boya. Sağ tık siler."],
	["Silgi", "eraser", "Sürükleyerek hücreleri boşalt."],
	["Doldur", "fill", "Aynı renkteki bitişik alanı doldur."],
	["Değiştir", "replace", "Tıklanan rengi tüm mozaikte fırça rengiyle değiştir."],
	["Damlalık", "pick", "Hücrenin rengini fırçaya al."],
]
var board := Canvas.new()
var summary := Label.new()
var tool_buttons := []
var undo_button: Button
var redo_button: Button
var _zoom := Label.new()


func _init() -> void:
	add_theme_constant_override("separation", 9)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := Ui.row(self, 8)
	summary.text = "Mozaik"
	summary.clip_text = true
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(summary)
	_zoom.text = "%100"
	top.add_child(_zoom)
	Ui.tool_button(top, "", "fit", board.fit).tooltip_text = "Görünümü sığdır"
	undo_button = Ui.tool_button(top, "", "undo", board.undo)
	undo_button.tooltip_text = "Geri al (Ctrl+Z)"
	redo_button = Ui.tool_button(top, "", "redo", board.redo)
	redo_button.tooltip_text = "Yinele (Ctrl+Y)"
	var tools := HFlowContainer.new()
	add_child(tools)
	var group := ButtonGroup.new()
	for i in TOOLS.size():
		var button := Ui.tool_button(tools, TOOLS[i][0], TOOLS[i][1], func(): board.tool = i)
		button.toggle_mode = true
		button.button_group = group
		button.tooltip_text = "%s\nKısayol: %d" % [TOOLS[i][2], i + 1]
		tool_buttons.append(button)
	tool_buttons[0].button_pressed = true
	board.tooltip_text = "Ctrl + tekerlek ile yakınlaştır. Orta tuşu basılı tutup sürükle."
	board.zoom_changed.connect(func(percent): _zoom.text = "%%%d" % percent)
	board.custom_minimum_size.y = 160
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(board)
	refresh()


func refresh() -> void:
	undo_button.disabled = board.history.is_empty()
	redo_button.disabled = board.future.is_empty()
	if board.doc.is_empty():
		return
	var count := 0
	for row in board.doc.cells:
		count += row.size() - row.count(-1)
	summary.text = "%d × %d    ·    %d kaynak    ·    %d renk" % [
		board.doc.cells[0].size(), board.doc.cells.size(), count, board.doc.palette.size()]


func select_brush(index: int) -> void:
	board.brush = index
	choose_tool(Canvas.Tool.BRUSH)


func choose_tool(index: int) -> void:
	board.tool = index as Canvas.Tool
	tool_buttons[index].button_pressed = true


func handle_key(event: InputEventKey) -> bool:
	if event.ctrl_pressed:
		if event.keycode == KEY_Z and not event.shift_pressed:
			board.undo()
		elif event.keycode in [KEY_Y, KEY_Z]:
			board.redo()
		else:
			return false
		return true
	var index := Ui.digit(event)
	if index < 0 or index >= TOOLS.size():
		return false
	choose_tool(index)
	return true
