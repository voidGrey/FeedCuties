extends Node2D

var number: int
var is_lock: bool


func _init(id: int, padlock: bool) -> void:
	number = id
	is_lock = padlock
	z_index = 5


func _draw() -> void:
	var ink := Color("38253f")
	var tint := Color.from_hsv(fmod(number * 0.618, 1.0), 0.54, 1.0)
	if is_lock:
		for width in [9, 4]:
			draw_arc(Vector2(0, -7), 8, PI, TAU, 24, ink if width == 9 else Color.WHITE, width, true)
		draw_rect(Rect2(-16, -8, 32, 24), ink)
		draw_rect(Rect2(-13, -5, 26, 18), tint)
	else:
		for width in [9, 4]:
			draw_polyline(PackedVector2Array([Vector2(7, 3), Vector2(18, -8), Vector2(21, -5)]), ink if width == 9 else Color("ffdf71"), width, true)
		draw_circle(Vector2(0, 4), 15, ink, true, -1, true)
		draw_circle(Vector2(0, 4), 12, tint, true, -1, true)
	draw_string(ThemeDB.fallback_font, Vector2(-14, 9), str(number), HORIZONTAL_ALIGNMENT_CENTER, 28, 14 if number < 100 else 11, ink)
