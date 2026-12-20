extends Control

const LevelSessionModel = preload("res://src/core/level_session.gd")
const INK := Color("#252336")
const MUTED := Color("#817e91")
const PAPER := Color("#f7f3ec")
const RED := Color("#ef625f")
const BLUE := Color("#5289dc")
const GOLD := Color("#f2bb55")

var session: LevelSession
var display_regions: Dictionary = {}
var _font: Font


func _ready() -> void:
	session = LevelSessionModel.new(
		[[null, null, {"color": "red"}, {"color": "blue"}]],
		Vector2i(0, 0),
		[[{"color": "red", "remaining": 1}], [{"color": "blue", "remaining": 1}]],
		1,
		[Vector2i(1, 0)],
		1
	)
	_font = ThemeDB.fallback_font
	_layout(size)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_layout(size)
		queue_redraw()


func _layout(view_size: Vector2) -> void:
	var margin := clampf(view_size.x * 0.075, 20.0, 30.0)
	var width := view_size.x - margin * 2.0
	var compact := view_size.y < 700.0
	var header_height := 94.0 if compact else 118.0
	var board_y := header_height + 24.0
	var board_h := minf(view_size.y * 0.37, 248.0)
	var slots_y := board_y + board_h + 18.0
	var slot_h := 66.0
	var boxes_y := slots_y + slot_h + 24.0
	var box_h := minf(106.0, maxf(82.0, view_size.y - boxes_y - 36.0))
	display_regions = {
		"board": Rect2(margin, board_y, width, board_h),
		"slot": Rect2(margin, slots_y, width, slot_h),
		"red_box": Rect2(margin + width * 0.16, boxes_y, width * 0.28, box_h),
		"blue_box": Rect2(margin + width * 0.56, boxes_y, width * 0.28, box_h),
	}


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	_draw_header()
	_draw_board(display_regions.get("board", Rect2()))
	_draw_slot(display_regions.get("slot", Rect2()))
	_draw_box(display_regions.get("red_box", Rect2()), 0)
	_draw_box(display_regions.get("blue_box", Rect2()), 1)


func _draw_header() -> void:
	var margin := clampf(size.x * 0.075, 20.0, 30.0)
	_draw_text(Vector2(margin, 37), "FEED CUTIES", 12, MUTED)
	_draw_text(Vector2(margin, 70), "İlk lokma", 28, INK)
	draw_circle(Vector2(size.x - margin - 8, 46), 7, GOLD)
	_draw_text(Vector2(size.x - margin - 29, 76), "01", 11, MUTED)


func _draw_board(rect: Rect2) -> void:
	draw_rect(rect, Color("#e9e2d8"))
	var cell_width := rect.size.x / 4.0
	for index in range(4):
		var cell := Rect2(rect.position.x + cell_width * index + 5.0, rect.position.y + 13.0, cell_width - 10.0, rect.size.y - 26.0)
		var color := Color("#f8f5f0")
		var cell_value: Variant = session.grid[0][index]
		var coordinate := Vector2i(index, 0)
		if coordinate == session.pit:
			color = Color("#e0b86a")
		elif cell_value is Dictionary and cell_value.get("color") == "red":
			color = Color("#f4cfcb")
		elif cell_value is Dictionary and cell_value.get("color") == "blue":
			color = Color("#cad9f0")
		draw_rect(cell, color)
		var label := "ÇUKUR" if coordinate == session.pit else "ÇIKIŞ" if session.exits.has(coordinate) else "BOŞ"
		if cell_value is Dictionary:
			label = "KIRMIZI" if cell_value.get("color") == "red" else "MAVİ"
		if coordinate == session.pit:
			draw_circle(cell.get_center(), minf(cell.size.x, cell.size.y) * 0.17, Color("#625544"))
		elif cell_value is Dictionary:
			var source_color: Color = RED if cell_value.get("color") == "red" else BLUE
			draw_circle(Vector2(cell.get_center().x, cell.position.y + cell.size.y * 0.38), minf(cell.size.x, cell.size.y) * 0.14, source_color)
		_draw_text(Vector2(cell.get_center().x, cell.end.y - 14.0), label, 12, INK, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_slot(rect: Rect2) -> void:
	_draw_text(Vector2(rect.position.x, rect.position.y + 13.0), "BEKLEME YUVASI", 10, MUTED)
	var slot_rect := Rect2(rect.position.x, rect.position.y + 20.0, rect.size.x, rect.size.y - 20.0)
	draw_rect(slot_rect, Color("#fffdfa"))
	draw_rect(slot_rect, Color("#ded7ce"), false, 1.5)
	draw_circle(Vector2(slot_rect.position.x + 19.0, slot_rect.get_center().y), 4.0, GOLD)
	var empty_slots := session.boxes.slots.count(null)
	_draw_text(Vector2(slot_rect.position.x + 34.0, slot_rect.get_center().y + 4.0), "%d boş slot" % empty_slots, 12, INK)


func _draw_box(rect: Rect2, column_index: int) -> void:
	var presentation: Dictionary = _box_presentation(column_index)
	var color: Color = RED if presentation["color"] == "red" else BLUE
	draw_rect(rect, color)
	draw_circle(Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.36), 17.0, Color.WHITE)
	_draw_text(Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.36 + 5.0), str(presentation["remaining"]), 14, color, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_text(Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.70), presentation["label"], 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_text(Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.88), "%d kişi" % int(presentation["remaining"]), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func _box_presentation(column_index: int) -> Dictionary:
	var box: Dictionary = session.boxes.columns[column_index][0]
	var color: String = box.get("color", "red")
	return {
		"color": color,
		"label": "KIRMIZI" if color == "red" else "MAVİ",
		"remaining": int(box.get("remaining", 0)),
	}


func _draw_text(position: Vector2, value: String, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if _font != null:
		var width := 0.0
		if alignment == HORIZONTAL_ALIGNMENT_CENTER:
			width = _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		draw_string(_font, position - Vector2(width * 0.5, 0.0), value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
