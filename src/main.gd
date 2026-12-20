extends Control

const LevelSessionModel = preload("res://src/core/level_session.gd")
const LevelDataModel = preload("res://src/core/level_data.gd")
const GridPathsModel = preload("res://src/core/grid_paths.gd")
const INK := Color("#252336")
const MUTED := Color("#817e91")
const PAPER := Color("#f7f3ec")
const BOX_COLORS := {"red": Color("#ef625f"), "blue": Color("#5289dc")}
const GOLD := Color("#f2bb55")

var session: LevelSession
var level_name := ""
var starting_level: Dictionary = LevelDataModel.PLAYABLE_EXAMPLE
var display_regions: Dictionary = {}
var _font: Font
var _carrier_motion: Dictionary = {}
const CARRIER_STEP_SECONDS := 0.35


func _ready() -> void:
	load_level(starting_level)
	_font = ThemeDB.fallback_font


func load_level(level: Dictionary) -> void:
	level_name = str(level["name"])
	session = LevelDataModel.create_session(level)
	_carrier_motion.clear()
	_layout(size)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_layout(size)
		_reposition_carriers()
		queue_redraw()


func _process(delta: float) -> void:
	_advance_carriers(delta)


func _advance_carriers(delta: float) -> void:
	for carrier in session.carriers:
		var carrier_id: int = carrier["id"]
		if _carrier_motion.has(carrier_id):
			continue
		var exit_cell: Vector2i = session.exits[int(carrier["slot"])]
		var source: Vector2i = carrier["source"]
		var route: Array[Vector2i] = GridPathsModel.route_to_source_neighbor(session.grid, exit_cell, source)
		var slot_rect: Rect2 = display_regions["slots"][int(carrier["slot"])]
		_carrier_motion[carrier_id] = {
			"position": slot_rect.get_center(),
			"segment_start": slot_rect.get_center(),
			"target": _board_cell_center(exit_cell),
			"stage": "exit",
			"from_anchor": "slot",
			"end_cell": exit_cell,
			"source_cell": source,
			"progress": 0.0,
			"slot": int(carrier["slot"]),
			"color": session.boxes.slots[int(carrier["slot"])]["color"],
			"loaded": false,
			"route": route,
			"route_index": 0,
		}

	for carrier_id in _carrier_motion.keys():
		var motion: Dictionary = _carrier_motion[carrier_id]
		var remaining := maxf(delta, 0.0)
		while _carrier_motion.has(carrier_id):
			if motion["stage"] == "blocked":
				break
			var position: Vector2 = motion["position"]
			var target: Vector2 = motion["target"]
			var distance := position.distance_to(target)
			if distance <= 0.001:
				if not motion["loaded"]:
					if motion["stage"] == "exit":
						motion["route_index"] = 1
						var next_cell: Vector2i = motion["route"][1] if motion["route"].size() > 1 else motion["end_cell"]
						_set_motion_destination(motion, next_cell, "source")
					elif motion["route_index"] < motion["route"].size() - 1:
						motion["route_index"] += 1
						_set_motion_destination(motion, motion["route"][motion["route_index"]])
					elif session.collect_source(carrier_id):
						motion["loaded"] = true
						var source_cell: Vector2i = motion["source_cell"]
						motion["route"] = GridPathsModel.route(session.grid, source_cell, session.pit, source_cell)
						if motion["route"].size() < 2:
							motion["stage"] = "blocked"
							continue
						_set_motion_destination(motion, source_cell, "source_cell")
					else:
						_carrier_motion.erase(carrier_id)
						break
				elif motion["stage"] == "source_cell":
					motion["route_index"] = 1
					_set_motion_destination(motion, motion["route"][1], "pit")
				elif motion["route_index"] < motion["route"].size() - 1:
					motion["route_index"] += 1
					_set_motion_destination(motion, motion["route"][motion["route_index"]])
				else:
					session.deliver_to_pit(carrier_id)
					_carrier_motion.erase(carrier_id)
					break
				continue
			if remaining <= 0.0:
				break
			var travel_distance := remaining / CARRIER_STEP_SECONDS * 90.0
			var moved := minf(travel_distance, distance)
			var segment_distance: float = Vector2(motion["segment_start"]).distance_to(target)
			motion["progress"] = minf(float(motion["progress"]) + moved / maxf(segment_distance, 0.001), 1.0)
			motion["position"] = Vector2(motion["segment_start"]).lerp(target, float(motion["progress"]))
			remaining -= moved / 90.0 * CARRIER_STEP_SECONDS
		queue_redraw()


func _set_motion_destination(motion: Dictionary, cell: Vector2i, stage: String = "") -> void:
	motion["from_anchor"] = "cell"
	motion["from_cell"] = motion["end_cell"]
	motion["end_cell"] = cell
	motion["segment_start"] = motion["position"]
	motion["target"] = _board_cell_center(cell)
	motion["progress"] = 0.0
	if not stage.is_empty():
		motion["stage"] = stage


func _board_cell_center(coordinate: Vector2i) -> Vector2:
	return _board_cell_rect(coordinate.x, coordinate.y).get_center()


func _reposition_carriers() -> void:
	for motion in _carrier_motion.values():
		var start: Vector2 = display_regions["slots"][int(motion["slot"])].get_center() if motion["from_anchor"] == "slot" else _board_cell_center(motion["from_cell"])
		var target := _board_cell_center(motion["end_cell"])
		motion["segment_start"] = start
		motion["target"] = target
		motion["position"] = start.lerp(target, float(motion["progress"]))


func _board_cell_rect(column_index: int, row_index: int = 0) -> Rect2:
	var board: Rect2 = display_regions["board"]
	var columns := 0
	for row in session.grid:
		columns = maxi(columns, row.size())
	var rows := session.grid.size()
	var board_content_top := board.position.y + 58.0
	var board_content_height := maxf(board.end.y - board_content_top - 5.0, 1.0)
	var cell_size: float = minf((board.size.x - 10.0) / maxf(float(columns), 1.0), board_content_height / maxf(float(rows), 1.0))
	var left := board.position.x + (board.size.x - cell_size * columns) * 0.5
	var top := board_content_top + (board_content_height - cell_size * rows) * 0.5
	return Rect2(left + cell_size * column_index, top + cell_size * row_index, cell_size, cell_size)


func _input(event: InputEvent) -> void:
	if session.outcome != LevelSessionModel.Outcome.Result.CONTINUE:
		return
	var position := Vector2(-1.0, -1.0)
	if event is InputEventScreenTouch and event.pressed:
		position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		position = event.position
	if position.x < 0.0:
		return

	for column_index in range(session.boxes.columns.size()):
		var rect: Rect2 = display_regions["boxes"][column_index]
		if rect.has_point(position) and session.select_column(column_index):
			queue_redraw()
			return


func _layout(view_size: Vector2) -> void:
	var margin := clampf(view_size.x * 0.075, 20.0, 30.0)
	var width := view_size.x - margin * 2.0
	var compact := view_size.y < 700.0
	var header_height := 80.0 if compact else 94.0
	var board_y := header_height + 12.0
	var transition_h := 28.0
	var slot_h := 62.0
	var bottom_h := 40.0
	var box_h := 62.0 if compact else 70.0
	var box_gap_y := 4.0
	var max_column_depth := 1
	for column in session.boxes.columns:
		max_column_depth = maxi(max_column_depth, column.size())
	var stack_height := max_column_depth * box_h + maxi(max_column_depth - 1, 0) * box_gap_y
	var boxes_y := view_size.y - bottom_h - 12.0 - stack_height
	var slots_y := boxes_y - 14.0 - slot_h
	var board_h := maxf(72.0, slots_y - board_y - transition_h - 16.0)
	var transition_y := board_y + board_h + 8.0
	var slot_rects: Array[Rect2] = []
	var slot_gap := 8.0
	var slot_width := (width - slot_gap * maxi(session.boxes.slots.size() - 1, 0)) / maxf(float(session.boxes.slots.size()), 1.0)
	for slot_index in range(session.boxes.slots.size()):
		slot_rects.append(Rect2(margin + slot_index * (slot_width + slot_gap), slots_y, slot_width, slot_h))
	var box_rects: Array[Rect2] = []
	var box_stacks: Array[Array] = []
	var box_gap := 10.0
	var box_width := (width - box_gap * maxi(session.boxes.columns.size() - 1, 0)) / maxf(float(session.boxes.columns.size()), 1.0)
	for column_index in range(session.boxes.columns.size()):
		var top_rect := Rect2(margin + column_index * (box_width + box_gap), boxes_y, box_width, box_h)
		box_rects.append(top_rect)
		var stack_rects: Array[Rect2] = []
		for box_index in range(session.boxes.columns[column_index].size()):
			stack_rects.append(Rect2(top_rect.position + Vector2(0.0, box_index * (box_h + box_gap_y)), top_rect.size))
		box_stacks.append(stack_rects)
	display_regions = {
		"board": Rect2(margin, board_y, width, board_h),
		"transition": Rect2(margin, transition_y, width, transition_h),
		"slots": slot_rects,
		"boxes": box_rects,
		"box_stacks": box_stacks,
		"bottom_strip": Rect2(margin, view_size.y - bottom_h, width, bottom_h),
	}


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	_draw_header()
	_draw_board(display_regions.get("board", Rect2()))
	for slot_index in range(session.boxes.slots.size()):
		_draw_slot(display_regions["slots"][slot_index], slot_index)
	for column_index in range(session.boxes.columns.size()):
		for box_index in range(session.boxes.columns[column_index].size()):
			_draw_box(display_regions["box_stacks"][column_index][box_index], column_index, box_index)
	_draw_carriers()
	_draw_outcome()


func _draw_outcome() -> void:
	var message := _outcome_message()
	if message.is_empty():
		return
	var board: Rect2 = display_regions.get("board", Rect2())
	var font_size := clampi(int(size.x * 0.07), 20, 26)
	draw_rect(Rect2(board.position.x, board.position.y, board.size.x, 48.0), Color("#f7f3ec", 0.92))
	_draw_text(Vector2(board.get_center().x, board.position.y + 32.0), message, font_size, INK, HORIZONTAL_ALIGNMENT_CENTER)


func _outcome_message() -> String:
	if session.outcome == LevelSessionModel.Outcome.Result.WIN:
		return "Kazandın"
	if session.outcome == LevelSessionModel.Outcome.Result.LOSS:
		return "Kilitlendin"
	return ""


func _outcome_message_width() -> float:
	var message := _outcome_message()
	if message.is_empty() or _font == null:
		return 0.0
	var font_size := clampi(int(size.x * 0.07), 20, 26)
	return _font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x


func _draw_header() -> void:
	var margin := clampf(size.x * 0.075, 20.0, 30.0)
	_draw_text(Vector2(margin, 37), "FEED CUTIES", 12, MUTED)
	_draw_text(Vector2(margin, 70), level_name, 28, INK)
	draw_circle(Vector2(size.x - margin - 8, 46), 7, GOLD)
	_draw_text(Vector2(size.x - margin - 29, 76), "01", 11, MUTED)


func _draw_board(rect: Rect2) -> void:
	draw_rect(rect, Color("#e9e2d8"))
	for row_index in range(session.grid.size()):
		for column_index in range(session.grid[row_index].size()):
			var cell := _board_cell_rect(column_index, row_index)
			var coordinate := Vector2i(column_index, row_index)
			var cell_value: Variant = session.grid[row_index][column_index]
			var color := Color("#f8f5f0")
			if coordinate == session.pit:
				color = Color("#e0b86a")
			elif cell_value is Dictionary and cell_value.get("color") == "red":
				color = Color("#f4cfcb")
			elif cell_value is Dictionary and cell_value.get("color") == "blue":
				color = Color("#cad9f0")
			draw_rect(cell, color)
			var label := "ÇUKUR" if coordinate == session.pit else "ÇIKIŞ" if session.exits.has(coordinate) else "BOŞ"
			if cell_value is Dictionary:
				label = _color_label(str(cell_value.get("color", "")))
			elif cell_value != null:
				label = "ENGEL"
			if coordinate == session.pit:
				draw_circle(cell.get_center(), minf(cell.size.x, cell.size.y) * 0.17, Color("#625544"))
			elif cell_value is Dictionary:
				var source_color: Color = _presentation_color(str(cell_value.get("color", "")))
				draw_circle(Vector2(cell.get_center().x, cell.position.y + cell.size.y * 0.38), minf(cell.size.x, cell.size.y) * 0.14, source_color)
			_draw_text(Vector2(cell.get_center().x, cell.end.y - 14.0), label, 12, INK, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_carriers() -> void:
	var cell_size: float = minf(_board_cell_rect(0).size.x, _board_cell_rect(0).size.y)
	for motion in _carrier_motion.values():
		var carrier_color: Color = _presentation_color(motion["color"])
		draw_circle(motion["position"], cell_size * 0.12, carrier_color)
		if motion["loaded"]:
			draw_circle(motion["position"], cell_size * 0.045, GOLD)


func _draw_slot(rect: Rect2, slot_index: int) -> void:
	_draw_text(Vector2(rect.position.x, rect.position.y + 13.0), "SLOT %d" % (slot_index + 1), 10, MUTED)
	var slot_rect := Rect2(rect.position.x, rect.position.y + 20.0, rect.size.x, rect.size.y - 20.0)
	draw_rect(slot_rect, Color("#fffdfa"))
	draw_rect(slot_rect, Color("#ded7ce"), false, 1.5)
	var slot_presentation: Dictionary = _slot_presentation(slot_index)
	if slot_presentation["occupied"]:
		var color: Color = _presentation_color(slot_presentation["color"])
		draw_circle(Vector2(slot_rect.position.x + slot_rect.size.x * 0.3, slot_rect.get_center().y), 7.0, color)
		_draw_text(Vector2(slot_rect.position.x + slot_rect.size.x * 0.66, slot_rect.get_center().y + 4.0), str(slot_presentation["remaining"]), 12, INK, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		draw_circle(slot_rect.get_center(), 4.0, GOLD)


func _draw_box(rect: Rect2, column_index: int, box_index: int = 0) -> void:
	var presentation: Dictionary = _box_presentation(column_index, box_index)
	if presentation["color"].is_empty():
		draw_rect(rect, Color("#e9e2d8"))
		return
	var color: Color = _presentation_color(presentation["color"])
	var faded := box_index > 0
	draw_rect(rect, color.darkened(0.45) if faded else color)
	var badge_center := Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.34)
	draw_circle(badge_center, 12.0, Color.WHITE)
	var count_color := color.darkened(0.2) if faded else color
	_draw_text(Vector2(badge_center.x, badge_center.y + 4.0), str(presentation["remaining"]), 12, count_color, HORIZONTAL_ALIGNMENT_CENTER)
	var name_color := Color(1, 1, 1, 0.66) if faded else Color.WHITE
	_draw_text(Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.84), presentation["label"], 9, name_color, HORIZONTAL_ALIGNMENT_CENTER)


func _box_presentation(column_index: int, box_index: int = 0) -> Dictionary:
	if column_index < 0 or column_index >= session.boxes.columns.size() or box_index < 0 or box_index >= session.boxes.columns[column_index].size():
		return {"color": "", "label": "", "remaining": 0}
	var box: Dictionary = session.boxes.columns[column_index][box_index]
	var color: String = box.get("color", "red")
	return {
		"color": color,
		"label": _color_label(color),
		"remaining": int(box.get("remaining", 0)),
	}


func _slot_presentation(slot_index: int = 0) -> Dictionary:
	if slot_index < 0 or slot_index >= session.boxes.slots.size():
		return {"occupied": false, "color": "", "label": "", "remaining": 0}
	var box: Variant = session.boxes.slots[slot_index]
	if box is Dictionary:
		var color := str(box.get("color", ""))
		return {"occupied": true, "color": color, "label": _color_label(color), "remaining": int(box.get("remaining", 0))}
	return {"occupied": false, "color": "", "label": "", "remaining": 0}


func _presentation_color(color: String) -> Color:
	return BOX_COLORS.get(color, MUTED)


func _color_label(color: String) -> String:
	return {"red": "KIRMIZI", "blue": "MAVİ"}.get(color, color.to_upper())


func _draw_text(position: Vector2, value: String, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if _font != null:
		var width := 0.0
		if alignment == HORIZONTAL_ALIGNMENT_CENTER:
			width = _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		draw_string(_font, position - Vector2(width * 0.5, 0.0), value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
