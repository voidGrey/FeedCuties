extends Control

signal painted
signal zoom_changed(percent: int)
signal picked(index: int)
## Seçim aracı belgeyi değiştirmez, tıklanan hücreyi bildirir.
signal pressed_cell(cell: Vector2i)

const BoardView := preload("res://src/board_view.gd")
const KEY_TINT := Color("8fc7ff")
enum Tool { BRUSH, ERASE, FILL, REPLACE, PICK, BOARD, MACHINE, AREA, SELECT, CLEAR, KEY }
## Tahta aracının boyadığı tahta. Hücreler sürüklenerek eklenir, sağ tuşla çıkarılır.
var board_id := 1
var board_hp := 1
## Generatör araçlarının düzenlediği makine. MACHINE yerini seçer, AREA besleme alanını boyar.
var machine_id := 1
var machine_color := 0
var machine_capacity := 5
var tool := Tool.BRUSH
var doc := {}
var brush := 0
var zoom := 1.0
var pan := Vector2.ZERO
## Aynı belgeyi gösteren tuvaller bu iki listeyi paylaşır.
var history := []
var future := []
## Seçili nesnenin çerçevelenen hücreleri.
var focus := []
var _last_tag := ""
var _last_step := {}
var last := Vector2i(-1, -1)
var panning := false
var drawing := false


func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = CURSOR_CROSS
	resized.connect(_clamp_pan)


func fit() -> void:
	zoom = 1.0
	pan = Vector2.ZERO
	zoom_changed.emit(100)
	queue_redraw()


func _dimensions() -> Vector2i:
	return Vector2i(doc.cells[0].size(), doc.cells.size())


func _rect() -> Rect2:
	if doc.is_empty():
		return Rect2()
	var dimensions := Vector2(_dimensions())
	var fit_size := (size - Vector2(12, 12)).max(Vector2.ONE) / dimensions
	var extent := dimensions * minf(fit_size.x, fit_size.y) * zoom
	return Rect2((size - extent) / 2 + pan, extent)


func _clamp_pan() -> void:
	var extent := ((_rect().size - size) / 2).max(Vector2.ZERO)
	pan = pan.clamp(-extent, extent)
	queue_redraw()


func magnify(factor: float, focus: Vector2) -> void:
	var old := zoom
	zoom = clampf(zoom * factor, 1, 64)
	var delta := focus - size / 2
	pan = delta - (delta - pan) * zoom / old
	_clamp_pan()
	zoom_changed.emit(roundi(100 * zoom))


func _draw() -> void:
	var area := _rect()
	draw_rect(Rect2(Vector2.ZERO, size), Color("101721"))
	if doc.is_empty():
		draw_string(ThemeDB.fallback_font, size / 2 + Vector2(-130, 0),
			"Görseli buraya sürükleyin", HORIZONTAL_ALIGNMENT_CENTER, 260, 18, Color("b5c9df"))
		return
	var dimensions := _dimensions()
	var unit := area.size.x / dimensions.x
	var first := Vector2i((-area.position / unit).floor()).max(Vector2i.ZERO)
	var end := Vector2i(((size - area.position) / unit).ceil()).min(dimensions)
	var gap := 1.0 if unit >= 7 else 0.0
	var colors := []
	for hex in doc.palette:
		colors.append(Color(hex))
	for y in range(first.y, end.y):
		for x in range(first.x, end.x):
			var index: int = doc.cells[y][x]
			var tint: Color = colors[index] if index >= 0 else Color("26334a")
			draw_rect(Rect2(area.position + Vector2(x, y) * unit, Vector2.ONE * (unit - gap)), tint)
	for machine in doc.get("machines", []):
		var tint: Color = colors[machine.color] if machine.color < colors.size() else Color.WHITE
		for pair in machine.area:
			var cell := Rect2(area.position + Vector2(pair[0], pair[1]) * unit, Vector2.ONE * (unit - gap))
			draw_rect(cell.grow(-unit * 0.18), Color("101721"), false, maxf(2.0, unit * 0.16))
			draw_rect(cell.grow(-unit * 0.18), Color.WHITE, false, maxf(1.0, unit * 0.06))
		var body := Rect2(area.position + Vector2(machine.x, machine.y) * unit, Vector2.ONE * unit)
		draw_rect(body, Color.WHITE)
		draw_rect(body.grow(-unit * 0.14), tint)
		var caption := "G%d · %d" % [machine.id, machine.capacity]
		draw_string_outline(ThemeDB.fallback_font, body.position + Vector2(2, 13), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color("101721"))
		draw_string(ThemeDB.fallback_font, body.position + Vector2(2, 13), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	for board in doc.get("boards", []):
		var tint := BoardView.tint(board.id)
		for pair in board.cells:
			var cell := Rect2(area.position + Vector2(pair[0], pair[1]) * unit, Vector2.ONE * (unit - gap))
			draw_rect(cell, Color("8a5430", 0.75))
			draw_rect(cell.grow(-unit * 0.12), tint, false, maxf(1.0, unit * 0.1))
		if not board.cells.is_empty():
			var label := area.position + Vector2(board.cells[0][0], board.cells[0][1]) * unit + Vector2(2, 13)
			var caption := "#%d · %d can" % [board.id, board.hp]
			draw_string_outline(ThemeDB.fallback_font, label, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color("101721"))
			draw_string(ThemeDB.fallback_font, label, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tint)
	for key in keys_of(doc):
		_draw_key(area.position + Vector2(key.x, key.y) * unit, unit, int(key.id))
	for pair in focus:
		draw_rect(Rect2(area.position + Vector2(pair[0], pair[1]) * unit, Vector2.ONE * unit), Color.WHITE, false, 2)


# Kilidin anahtarı, toplanacağı hücrede numarasıyla görünür.
func _draw_key(corner: Vector2, unit: float, id: int) -> void:
	var center := corner + Vector2.ONE * unit / 2
	var radius := clampf(unit * 0.42, 6, 18)
	draw_circle(center, radius + 2, Color("101721"))
	draw_circle(center, radius, KEY_TINT)
	var bow := center - Vector2(radius * 0.3, 0)
	var ink := Color("101721")
	var line := maxf(1.5, radius * 0.2)
	draw_arc(bow, radius * 0.28, 0, TAU, 16, ink, line)
	var tip := center + Vector2(radius * 0.7, 0)
	draw_line(bow + Vector2(radius * 0.28, 0), tip, ink, line)
	draw_line(tip, tip + Vector2(0, radius * 0.35), ink, line)
	var label := center + Vector2(radius + 2, 5)
	var caption := "K%d" % id
	draw_string_outline(ThemeDB.fallback_font, label, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, ink)
	draw_string(ThemeDB.fallback_font, label, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, KEY_TINT)


## Kilitli kutuların anahtarları ve kutunun yeri.
static func keys_of(from: Dictionary) -> Array:
	var result := []
	var columns: Array = from.get("columns", [])
	for ci in columns.size():
		for bi in columns[ci].size():
			var box: Dictionary = columns[ci][bi]
			if box.has("key"):
				result.append({"id": int(box.key.id), "x": int(box.key.x), "y": int(box.key.y),
					"column": ci, "row": bi, "fixed": box.get("special_fixed", false)})
	return result


func _gui_input(event: InputEvent) -> void:
	if doc.is_empty() or not event is InputEventMouse:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			panning = event.pressed
			mouse_default_cursor_shape = CURSOR_DRAG if panning else CURSOR_CROSS
			drawing = false
			accept_event()
			return
		if event.ctrl_pressed and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			magnify(1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8, event.position)
			accept_event()
			return
		if not event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		drawing = false
		if not event.pressed or panning:
			return
	elif event is InputEventMouseMotion:
		if panning:
			pan += event.relative
			_clamp_pan()
			return
		if not drawing or not event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
			return
	var area := _rect()
	if not area.has_point(event.position):
		drawing = false
		return
	var dimensions := _dimensions()
	var p := Vector2i((event.position - area.position) / area.size * Vector2(dimensions)).min(dimensions - Vector2i.ONE)
	var target := -1 if event.button_mask & MOUSE_BUTTON_MASK_RIGHT or tool == Tool.ERASE else brush
	if event is InputEventMouseButton:
		if tool == Tool.PICK and event.button_index == MOUSE_BUTTON_LEFT:
			var index: int = doc.cells[p.y][p.x]
			if index >= 0:
				brush = index
				picked.emit(index)
			return
		if tool in [Tool.SELECT, Tool.KEY]:
			pressed_cell.emit(p)
			return
		if tool == Tool.AREA and current_machine().is_empty():
			return
		last = p
		drawing = tool in [Tool.BRUSH, Tool.ERASE, Tool.BOARD, Tool.MACHINE, Tool.AREA, Tool.CLEAR] or event.button_index == MOUSE_BUTTON_RIGHT
		if not drawing and doc.cells[p.y][p.x] == target:
			return
		remember()
	if drawing:
		var steps := maxi(1, maxi(absi(last.x - p.x), absi(last.y - p.y)))
		for i in steps + 1:
			var cell := Vector2i(Vector2(last).lerp(Vector2(p), float(i) / steps).round())
			var adding: bool = not event.button_mask & MOUSE_BUTTON_MASK_RIGHT
			if tool == Tool.BOARD:
				_paint_board(cell, adding)
			elif tool == Tool.MACHINE:
				_place_machine(cell, adding)
			elif tool == Tool.AREA:
				_paint_area(cell, adding)
			elif tool == Tool.CLEAR:
				_paint_board(cell, false)
				_place_machine(cell, false)
			else:
				doc.cells[cell.y][cell.x] = target
		last = p
		# Sürüklenen generatör, geçtiği hücrelerdeki kaynakları silmesin.
		drawing = tool != Tool.MACHINE
	else:
		_recolor(p, target, tool == Tool.REPLACE)
	painted.emit()
	queue_redraw()


func _recolor(start: Vector2i, target: int, everywhere: bool) -> void:
	var from: int = doc.cells[start.y][start.x]
	if from == target:
		return
	if everywhere:
		for row in doc.cells:
			for x in row.size():
				if row[x] == from:
					row[x] = target
		return
	var pending := [start]
	var bounds := Rect2i(Vector2i.ZERO, _dimensions())
	doc.cells[start.y][start.x] = target
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var pos: Vector2i = cell + direction
			if bounds.has_point(pos) and doc.cells[pos.y][pos.x] == from:
				doc.cells[pos.y][pos.x] = target
				pending.append(pos)


# Hücre tek tahtaya aittir. Boyanan tahta üretimde korunur.
func _paint_board(cell: Vector2i, covered: bool) -> void:
	var boards: Array = doc.get("boards", [])
	var own := {}
	for board in boards:
		board.cells = board.cells.filter(func(pair): return pair[0] != cell.x or pair[1] != cell.y)
		if board.id == board_id:
			own = board
	if covered:
		if own.is_empty():
			own = {"id": board_id, "hp": board_hp, "cells": []}
			boards.append(own)
		own.fixed = true
		own.cells.append([cell.x, cell.y])
	doc.boards = boards.filter(func(board): return not board.cells.is_empty())


func current_machine() -> Dictionary:
	for machine in doc.get("machines", []):
		if machine.id == machine_id:
			return machine
	return {}


# Makine boş hücrede durur. Yerleştiği hücredeki kaynağı kaldırır.
func _place_machine(cell: Vector2i, adding: bool) -> void:
	var machines: Array = doc.get("machines", [])
	if not adding:
		doc.machines = machines.filter(func(machine): return machine.x != cell.x or machine.y != cell.y)
		return
	var machine := current_machine()
	if machine.is_empty():
		machine = {"id": machine_id, "color": machine_color, "capacity": machine_capacity, "area": []}
		machines.append(machine)
	machine.merge({"x": cell.x, "y": cell.y, "fixed": true}, true)
	doc.cells[cell.y][cell.x] = -1
	doc.machines = machines


func _paint_area(cell: Vector2i, adding: bool) -> void:
	var machine := current_machine()
	if machine.is_empty():
		return
	machine.fixed = true
	machine.area = machine.area.filter(func(pair): return pair[0] != cell.x or pair[1] != cell.y)
	if adding:
		machine.area.append([cell.x, cell.y])


func _snapshot() -> Dictionary:
	return {"cells": doc.cells.duplicate(true), "boards": doc.get("boards", []).duplicate(true),
		"hammers": doc.get("hammers", []).duplicate(true), "machines": doc.get("machines", []).duplicate(true), "keys": keys_of(doc)}


## Değişiklikten önce çağrılır. Aynı etiketli art arda değişiklikler tek adım sayılır.
func remember(tag := "") -> void:
	if tag.is_empty() or tag != _last_tag or history.is_empty() or not is_same(history.back(), _last_step):
		_last_step = _snapshot()
		history.append(_last_step)
		if history.size() > 20:
			history.pop_front()
	_last_tag = tag
	future.clear()


func forget() -> void:
	history.clear()
	future.clear()


func undo() -> void:
	_travel(history, future)


func redo() -> void:
	_travel(future, history)


func _travel(from: Array, to: Array) -> void:
	if from.is_empty():
		return
	_last_tag = ""
	to.append(_snapshot())
	var step: Dictionary = from.pop_back()
	for key in step.keys:
		if key.column < doc.columns.size() and key.row < doc.columns[key.column].size():
			var box: Dictionary = doc.columns[key.column][key.row]
			if box.has("key"):
				box.key = {"id": key.id, "x": key.x, "y": key.y}
				box.special_fixed = key.fixed
	for field in ["cells", "boards", "hammers", "machines"]:
		doc[field] = step[field]
	painted.emit()
	queue_redraw()
