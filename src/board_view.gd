extends Node2D

## Kapalı hücreleri örten tahta. Kaybedilen can oranında çatlak çizer.
var cells: Array[Rect2] = []
var number := 0
var left := 1
var total := 1


func _init(id: int) -> void:
	number = id
	name = "Board_%d" % id
	# Anahtarların ve kaynakların üzerinde durur.
	z_index = 6


static func tint(id: int) -> Color:
	return Color.from_hsv(fmod(id * 0.618, 1.0), 0.54, 1.0)


func present(rects: Array[Rect2], hp: int, maximum: int) -> void:
	cells = rects
	left = hp
	total = maximum
	queue_redraw()


func _draw() -> void:
	var damage := 1.0 - float(left) / total
	var middle := Vector2.ZERO
	for rect in cells:
		draw_rect(rect, Color("7a4a2b"))
		draw_rect(rect.grow(-maxf(0.5, rect.size.x * 0.05)), Color("c98a50"))
		var grain := maxf(1.0, rect.size.y * 0.06)
		for step in [0.33, 0.68]:
			var y: float = rect.position.y + rect.size.y * step
			draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color("a56a3a"), grain)
		middle += rect.get_center()
	middle /= maxi(1, cells.size())
	if damage > 0:
		for i in cells.size():
			_crack(cells[i], damage, i + number)
	_label(middle)


func _crack(rect: Rect2, damage: float, seed_value: int) -> void:
	var arms := 1 + roundi(damage * 4)
	var center := rect.get_center()
	for arm in arms:
		var angle := seed_value * 1.7 + TAU * arm / arms
		var way := Vector2.from_angle(angle) * rect.size.x * (0.25 + damage * 0.22)
		var bend := center + way * 0.5 + way.orthogonal() * 0.2
		draw_polyline(PackedVector2Array([center, bend, center + way]), Color("4a2634"), maxf(1.0, rect.size.x * 0.07))


# Parçalı tahtada sayı boşluğa değil, merkeze en yakın hücreye yazılır.
func _label(middle: Vector2) -> void:
	if cells.is_empty():
		return
	var anchor := cells[0].get_center()
	for rect in cells:
		if rect.get_center().distance_squared_to(middle) < anchor.distance_squared_to(middle):
			anchor = rect.get_center()
	var ink := Color("38253f")
	var radius := clampf(cells[0].size.x * 0.42, 11.0, 17.0)
	draw_circle(anchor, radius + 2.0, ink, true, -1, true)
	draw_circle(anchor, radius, tint(number), true, -1, true)
	var font_size := roundi(radius * (1.2 if left < 100 else 0.85))
	draw_string(ThemeDB.fallback_font, anchor + Vector2(-radius, font_size * 0.36), str(left),
		HORIZONTAL_ALIGNMENT_CENTER, radius * 2, font_size, ink)
	var tag := "#%d" % number
	var place := anchor + Vector2(-radius * 1.6, -radius - 4.0)
	draw_string_outline(ThemeDB.fallback_font, place, tag, HORIZONTAL_ALIGNMENT_CENTER, radius * 3.2, 11, 5, ink)
	draw_string(ThemeDB.fallback_font, place, tag, HORIZONTAL_ALIGNMENT_CENTER, radius * 3.2, 11, tint(number))


func center() -> Vector2:
	var sum := Vector2.ZERO
	for rect in cells:
		sum += rect.get_center()
	return sum / maxi(1, cells.size())
