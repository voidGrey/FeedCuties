extends Control

## Mozaiği küçük gösterir ve tıklanan hücreyi bildirir. Seçili kilidin anahtarını yerleştirmek içindir.
signal picked(cell: Vector2i)

const BoardView := preload("res://src/board_view.gd")
var doc := {}
var key := {}


func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_CROSS
	resized.connect(_fit)


func present(next: Dictionary, selected: Dictionary) -> void:
	doc = next
	key = selected
	_fit()
	queue_redraw()


# Yükseklik mozaiğin oranını izler, uzun görsellerde panelin tamamını kaplamaz.
func _fit() -> void:
	if not doc.is_empty():
		custom_minimum_size.y = clampf(size.x * doc.cells.size() / doc.cells[0].size(), 60, 260)
	queue_redraw()


func area() -> Rect2:
	var grid := Vector2(doc.cells[0].size(), doc.cells.size())
	var extent := grid * minf(size.x / grid.x, size.y / grid.y)
	return Rect2((size - extent) / 2, extent)


func _gui_input(event: InputEvent) -> void:
	if doc.is_empty() or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if area().has_point(event.position):
		picked.emit(Vector2i((event.position - area().position) / area().size.x * doc.cells[0].size()))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("101721"))
	if doc.is_empty():
		return
	var from := area().position
	var unit: float = area().size.x / doc.cells[0].size()
	for y in doc.cells.size():
		for x in doc.cells[y].size():
			if doc.cells[y][x] >= 0:
				draw_rect(Rect2(from + Vector2(x, y) * unit, Vector2.ONE * unit), Color(doc.palette[doc.cells[y][x]]))
	for board in doc.get("boards", []):
		for pair in board.cells:
			draw_rect(Rect2(from + Vector2(pair[0], pair[1]) * unit, Vector2.ONE * unit), Color(BoardView.tint(board.id), 0.55))
	for machine in doc.get("machines", []):
		draw_rect(Rect2(from + Vector2(machine.x, machine.y) * unit, Vector2.ONE * unit), Color.WHITE)
	var mark := maxf(3, unit * 0.4)
	for column in doc.columns:
		for box in column:
			if box.has("key"):
				var center: Vector2 = from + (Vector2(box.key.x, box.key.y) + Vector2(0.5, 0.5)) * unit
				draw_circle(center, mark + 1.5, Color("10141d"))
				draw_circle(center, mark, Color("8fc7ff"))
	if not key.is_empty():
		var center: Vector2 = from + (Vector2(key.x, key.y) + Vector2(0.5, 0.5)) * unit
		draw_arc(center, mark + 5, 0, TAU, 32, Color("10141d"), 5, true)
		draw_arc(center, mark + 5, 0, TAU, 32, Color("ffcf5c"), 2.5, true)
