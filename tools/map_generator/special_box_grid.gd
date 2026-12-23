extends Control

## Kutu sütunlarını çizer. Belgeyi değiştirmez, tıklamayı ve üzerine gelmeyi bildirir.
signal clicked(at: Vector2i)
signal opened(at: Vector2i)
signal hovered(at: Vector2i)
signal zoomed(percent: int)

enum Lines { SELECTED, ALL, OFF }
const NONE := Vector2i(-1, -1)
const HEADER := 30.0
const BASE := 118.0
const BoardView := preload("res://src/board_view.gd")
const HAMMER := preload("res://art/hammer.svg")
const PARCEL := preload("res://art/hidden_box_gift.png")
const TAGS := {"hidden_box": "GİZLİ", "linked_box": "BAĞLI", "hidden_stack": "YIĞIN", "lock_box": "KİLİT"}
const SHADES := {"hidden_box": Color("e39ad8"), "linked_box": Color("ffcf5c"), "hidden_stack": Color("c5a1ff"), "lock_box": Color("8fc7ff")}

var columns := []
var hammers := []
var palette := []
var unit := BASE
var selected := NONE
var pending := NONE
## Etiketin üzerine gelince vurgulanan kutular.
var marked := []
var lines := Lines.SELECTED
var game_view := false
## Boş metin uygun hedef demektir. Yalnızca ilk uç seçiliyken kullanılır.
var problem_at := Callable()
var numbers := {}
var mates := {}
## Yığının içindeki kutular ve yığını başlatan kutu.
var stacked := {}
## Açıkken sütun sonundaki boş sıra da tıklanabilir. Çekiç aracı kullanır.
var tail := false:
	set(value):
		tail = value
		_resize()
var _flash := NONE
var _flash_left := 0.0
var _hover := NONE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(_set_hover.bind(NONE))
	for bar in [_scroll().get_h_scroll_bar(), _scroll().get_v_scroll_bar()]:
		bar.value_changed.connect(func(_value): queue_redraw())
	_scroll().resized.connect(queue_redraw)
	set_process(false)


func _scroll() -> ScrollContainer:
	return get_parent()


## Çift numaraları sütun ve sıra düzenini izler.
func present(next_columns: Array, next_palette: Array, next_hammers: Array = []) -> void:
	columns = next_columns
	hammers = next_hammers
	palette = next_palette
	numbers = {}
	mates = {}
	stacked = {}
	var first := {}
	for ci in columns.size():
		for bi in columns[ci].size():
			for inner in range(bi, mini(columns[ci].size(), bi + int(columns[ci][bi].get("stack_size", 0)))):
				stacked[Vector2i(ci, inner)] = Vector2i(ci, bi)
			var id: Variant = columns[ci][bi].get("pair_id")
			if id == null:
				continue
			var at := Vector2i(ci, bi)
			if first.has(id):
				mates[at] = first[id]
				mates[first[id]] = at
			else:
				first[id] = at
				numbers[id] = numbers.size() + 1
	_resize()


func has_box(at: Vector2i) -> bool:
	return at.x >= 0 and at.x < columns.size() and at.y >= 0 and at.y < columns[at.x].size()


## Çekiç, son kutunun arkasındaki boş sıraya da konabilir.
func has_slot(at: Vector2i) -> bool:
	return has_box(at) or (at.x >= 0 and at.x < columns.size() and at.y == columns[at.x].size())


func hammers_at(at: Vector2i) -> Array:
	return hammers.filter(func(item): return item.column == at.x and item.row == at.y)


func cell_size() -> Vector2:
	return Vector2(unit, unit * 0.56)


func cell_rect(at: Vector2i) -> Rect2:
	return Rect2(Vector2(at) * cell_size() + Vector2(0, HEADER), cell_size()).grow(-3)


## Kaydırılan alanın, sabit başlığın altında kalan görünür kısmı.
func view() -> Rect2:
	var from := Vector2(_scroll().scroll_horizontal, _scroll().scroll_vertical + HEADER)
	return Rect2(from, (_scroll().size - Vector2(0, HEADER)).max(Vector2.ZERO))


func box_at(point: Vector2) -> Vector2i:
	if point.y < _scroll().scroll_vertical + HEADER:
		return NONE
	var at := Vector2i(((point - Vector2(0, HEADER)) / cell_size()).floor())
	return at if has_box(at) or (has_slot(at) and (tail or not hammers_at(at).is_empty())) else NONE


func zoom(next: float) -> void:
	var middle := (view().get_center() - Vector2(0, HEADER)) / cell_size()
	unit = clampf(next, 54, 260)
	_resize()
	zoomed.emit(roundi(unit / BASE * 100))
	_scroll_to.call_deferred(middle)


func fit() -> void:
	if not columns.is_empty():
		zoom((_scroll().size.x - _scroll().get_v_scroll_bar().get_combined_minimum_size().x - 2) / columns.size())


## Kutuyu ortalar ve kısa süre vurgular.
func focus_box(at: Vector2i) -> void:
	_flash = at
	_flash_left = 1.0
	set_process(true)
	_scroll_to(Vector2(at) + Vector2(0.5, 0.5))
	queue_redraw()


func _scroll_to(cell: Vector2) -> void:
	var point := cell * cell_size() + Vector2(0, HEADER) - view().size / 2 - Vector2(0, HEADER)
	_scroll().scroll_horizontal = maxi(0, roundi(point.x))
	_scroll().scroll_vertical = maxi(0, roundi(point.y))


func _process(delta: float) -> void:
	_flash_left -= delta
	if _flash_left <= 0:
		_flash = NONE
		set_process(false)
	queue_redraw()


func _resize() -> void:
	var rows: int = columns.reduce(func(most, column): return maxi(most, column.size()), 0)
	if tail or hammers.any(func(item): return item.row >= rows):
		rows += 1
	custom_minimum_size = Vector2(columns.size(), rows) * cell_size() + Vector2(0, HEADER)
	queue_redraw()


func _set_hover(at: Vector2i) -> void:
	if at == _hover:
		return
	_hover = at
	hovered.emit(at)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(box_at(event.position))
		return
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.ctrl_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom(unit * (1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.15))
		accept_event()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		var at := box_at(event.position)
		if at != NONE:
			if event.double_click:
				opened.emit(at)
			else:
				clicked.emit(at)
		accept_event()


func _draw() -> void:
	var seen := view()
	var size_now := cell_size()
	var from := Vector2i((seen.position / size_now).floor()) - Vector2i(0, 1)
	var to := Vector2i((seen.end / size_now).ceil())
	for ci in range(maxi(0, from.x), mini(columns.size(), to.x + 1)):
		for bi in range(maxi(0, from.y), mini(columns[ci].size(), to.y + 1)):
			_draw_box(Vector2i(ci, bi))
		var end := Vector2i(ci, columns[ci].size())
		if tail or not hammers_at(end).is_empty():
			_draw_end(end)
	_draw_lines()
	for at in mates:
		if seen.intersects(cell_rect(at)) and not seen.intersects(cell_rect(mates[at])):
			_draw_arrow(at, mates[at])
	_draw_header(seen)


func _text(point: Vector2, caption: String, font_size: int, tint: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(), point, caption, align, width, font_size, tint, TextServer.JUSTIFICATION_NONE)


func _draw_end(at: Vector2i) -> void:
	var rect := cell_rect(at)
	draw_rect(rect, Color("111927"))
	draw_rect(rect, Color("435675"), false, 1)
	_text(Vector2(rect.position.x, rect.end.y - 8), "sütun sonu", 12, Color("acbfd7"), rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_hammers(at, rect.grow(-5))
	if at == selected:
		draw_rect(rect.grow(2), Color.WHITE, false, 2)
	if at == _hover:
		draw_rect(rect, Color(1, 1, 1, 0.08))
	if at in marked:
		draw_rect(rect.grow(2), Color("ffcf5c"), false, 4)
	if at == _flash:
		draw_rect(rect, Color(1, 1, 1, 0.55 * absf(sin(_flash_left * TAU))))


# Kutunun önünde çalışan çekiçler, hedef tahtanın rengi ve numarasıyla gösterilir.
func _draw_hammers(at: Vector2i, area: Rect2) -> void:
	var own := hammers_at(at)
	if own.is_empty():
		return
	var side := clampf(unit * 0.15, 12, 24)
	var band := Rect2(area.position, Vector2(area.size.x, side))
	draw_rect(band, Color("10141de6"))
	draw_texture_rect(HAMMER, Rect2(band.position, Vector2.ONE * side), false)
	var caption := "#%d" % own[0].target
	if own.size() > 1:
		caption += " +%d" % (own.size() - 1)
	_text(band.position + Vector2(side + 1, side - 3), caption, roundi(side * 0.75), BoardView.tint(own[0].target), band.size.x - side - 1)


func _draw_box(at: Vector2i) -> void:
	var box: Dictionary = columns[at.x][at.y]
	var rect := cell_rect(at)
	var kind: String = box.get("special_type", "")
	var tint := Color(palette[box.color])
	var small := clampi(roundi(unit * 0.105), 9, 18)
	var veiled := game_view and (kind == "hidden_box" or stacked.has(at))
	draw_rect(rect, Color("111927"))
	var swatch := Rect2(rect.position + Vector2(5, 5), Vector2.ONE * (rect.size.y - 10))
	if veiled:
		draw_texture_rect(PARCEL, swatch, false)
	else:
		draw_rect(swatch, tint)
		var ink := Color("10141d") if tint.get_luminance() > 0.45 else Color.WHITE
		_text(swatch.position + Vector2(0, swatch.size.y * 0.5 + small * 0.6), str(int(box.remaining)), roundi(small * 1.5), ink, swatch.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var left := swatch.end.x + 6
	var room := rect.end.x - left - 3
	_text(Vector2(left, rect.position.y + 4 + small), "S%d K%d" % [at.x + 1, at.y + 1], small, Color("acbfd7"), room)
	_text(Vector2(left, rect.position.y + 8 + small * 2), "?" if veiled else "renk %d" % (box.color + 1), small, Color("cedded"), room)
	if stacked.has(at) and stacked[at] != at:
		_text(Vector2(left, rect.end.y - 5), "yığında", small, SHADES.hidden_stack, room)
		draw_rect(Rect2(rect.position, Vector2(3, rect.size.y)), SHADES.hidden_stack)
	if not kind.is_empty():
		var shade: Color = SHADES.get(kind, Color("83e9cc"))
		var tag: String = TAGS.get(kind, kind)
		if box.has("pair_id"):
			tag = "ÇİFT %d" % numbers.get(box.pair_id, 0)
		elif kind == "hidden_stack":
			tag = "YIĞIN %d" % box.get("stack_size", 1)
		elif box.has("key"):
			tag = "KİLİT %d" % box.key.id
		_text(Vector2(left, rect.end.y - 5), tag, small, shade, room)
		var fixed: bool = box.get("special_fixed", false)
		# Elle konan düz, otomatik konan kesik çizgiyle çevrilir.
		if fixed:
			draw_rect(rect, shade, false, 2)
		else:
			for edge in [[rect.position, Vector2(rect.end.x, rect.position.y)], [Vector2(rect.end.x, rect.position.y), rect.end],
					[rect.end, Vector2(rect.position.x, rect.end.y)], [Vector2(rect.position.x, rect.end.y), rect.position]]:
				draw_dashed_line(edge[0], edge[1], shade, 2, 6)
		var strip := Rect2(swatch.position.x, swatch.end.y - small - 3, swatch.size.x, small + 3)
		draw_rect(strip, Color("10141dd8"))
		_text(Vector2(strip.position.x, strip.end.y - 3), "ELLE" if fixed else "OTO", small, shade, strip.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_hammers(at, swatch)
	if pending != NONE and at != pending:
		if problem_at.call(at).is_empty():
			draw_rect(rect.grow(1), Color("5df2a5"), false, 3)
		else:
			draw_rect(rect, Color("10141dc0"))
	if at == selected or at == pending:
		draw_rect(rect.grow(2), Color.WHITE, false, 2)
	if at == _hover:
		draw_rect(rect, Color(1, 1, 1, 0.08))
	if at in marked:
		draw_rect(rect.grow(2), Color("ffcf5c"), false, 4)
	if at == _flash:
		draw_rect(rect, Color(1, 1, 1, 0.55 * absf(sin(_flash_left * TAU))))


func _draw_lines() -> void:
	if lines == Lines.OFF:
		return
	for at in mates:
		var mate: Vector2i = mates[at]
		if mate < at or (lines == Lines.SELECTED and selected != at and selected != mate):
			continue
		var color := Color.from_hsv(fmod(numbers[columns[at.x][at.y].pair_id] * 0.618, 1.0), 0.55, 1.0)
		draw_line(cell_rect(at).get_center(), cell_rect(mate).get_center(), Color("10141d"), 6, true)
		draw_line(cell_rect(at).get_center(), cell_rect(mate).get_center(), color, 3, true)


func _draw_arrow(at: Vector2i, mate: Vector2i) -> void:
	var rect := cell_rect(at).intersection(view())
	var way := (cell_rect(mate).get_center() - cell_rect(at).get_center()).normalized()
	var center := rect.position + Vector2(rect.size.x - 13, rect.size.y / 2)
	draw_circle(center, 10, Color("ffcf5c"))
	var side := way.orthogonal() * 4
	draw_line(center - way * 7, center, Color("10141d"), 3)
	draw_colored_polygon(PackedVector2Array([center + way * 8, center + side, center - side]), Color("10141d"))


func _draw_header(seen: Rect2) -> void:
	var top := seen.position.y - HEADER
	draw_rect(Rect2(seen.position.x, top, maxf(seen.size.x, size.x), HEADER), Color("303b50"))
	for ci in columns.size():
		var caption := "Sütun %d · %d" % [ci + 1, columns[ci].size()] if unit >= 90 else "S%d" % (ci + 1)
		_text(Vector2(ci * unit, top + 20), caption, 13, Color("cedded"), unit, HORIZONTAL_ALIGNMENT_CENTER)
