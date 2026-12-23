extends Node2D

## Kaynak generatörünü, kalan kapasitesini ve besleme alanının sınırını çizer.
var number := 0
var body := Rect2()
var tint := Color.WHITE
var left := 0
var area: Array[Rect2] = []


func _init(id: int) -> void:
	number = id
	name = "Machine_%d" % id
	z_index = 4


func present(rect: Rect2, color: Color, capacity: int, feeding: Array[Rect2]) -> void:
	position = rect.get_center()
	body = Rect2(-rect.size / 2, rect.size)
	tint = color
	left = capacity
	area = feeding
	queue_redraw()


func _draw() -> void:
	var ink := Color("38253f")
	_outline(ink)
	# Küçük hücrelerde de sayının okunması için gövde hücreden biraz taşar.
	var side := clampf(body.size.x * 1.15, 22.0, 46.0)
	var face := Rect2(-side / 2, -side / 2, side, side)
	var frame := StyleBoxFlat.new()
	frame.bg_color = ink
	frame.set_corner_radius_all(roundi(side * 0.28))
	draw_style_box(frame, face)
	frame = frame.duplicate()
	frame.bg_color = tint
	draw_style_box(frame, face.grow(-maxf(2.0, side * 0.08)))
	draw_circle(Vector2.ZERO, side * 0.33, Color("fff4da"), true, -1, true)
	var font_size := roundi(side * (0.44 if left < 100 else 0.32))
	draw_string(ThemeDB.fallback_font, Vector2(-side / 2, font_size * 0.36), str(left),
		HORIZONTAL_ALIGNMENT_CENTER, side, font_size, ink)


# Komşusu alanda olmayan kenarları çizer.
func _outline(ink: Color) -> void:
	var centers := {}
	for rect in area:
		centers[(rect.get_center() - position).round()] = true
	for rect in area:
		var own := Rect2(rect.position - position, rect.size)
		for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var next: Vector2 = own.get_center() + way * rect.size.x
			if centers.keys().any(func(other): return other.distance_to(next) < rect.size.x * 0.4):
				continue
			var side: Vector2 = way.orthogonal() * rect.size.x / 2
			var edge: Vector2 = own.get_center() + way * (rect.size.x / 2 - 1.0)
			draw_line(edge - side, edge + side, ink, 4.0)
			draw_line(edge - side, edge + side, tint.lightened(0.45), 2.0)
