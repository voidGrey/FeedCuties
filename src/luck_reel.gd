extends Panel
## Makinenin bir penceresi. Resim şeridini döndürür ve istenen resimde yaylanarak durur.

signal passed

const Art := preload("res://src/luck_art.gd")
## Saniyede geçen resim sayısı.
const SPEED := 17.0
const STRIP := 12
const SIDE_SHARE := 0.92

var picture := "strawberry"
var golden := false
## Durduktan sonra resmin zıplaması için ölçek.
var bounce := 1.0:
	set(value):
		bounce = value
		queue_redraw()
var _strip: Array[String] = []
var _at := 0.0
var _speed := 0.0
var _tween: Tween
var _time := 0.0
var _seen := 0


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE


func show_picture(id: String) -> void:
	picture = id
	golden = false
	_strip = [id]
	_at = 0.0
	_speed = 0.0
	queue_redraw()


func start(pool: Array) -> void:
	golden = false
	_strip = [picture]
	for i in STRIP - 1:
		_strip.append(pool.pick_random())
	_at = 0.0
	_speed = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	# Dönmeden önce kısa bir geri gerilme.
	_tween.tween_property(self, "_at", -0.22, 0.09)
	_tween.tween_property(self, "_speed", SPEED, 0.12)


## `slow` son pencerede beklentiyi uzatır. Bittiğinde resim yerindedir.
func stop(id: String, shiny: bool, slow := false) -> void:
	if _tween:
		_tween.kill()
	_speed = 0.0
	picture = id
	var distance := 9 if slow else 3
	var target := floori(_at) + distance
	_strip[posmod(target, _strip.size())] = id
	_tween = create_tween()
	if slow:
		_tween.tween_property(self, "_at", float(target), 1.25).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(self, "_at", float(target), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _tween.finished
	golden = shiny
	pop(0.16)


func pop(amount := 0.3) -> void:
	var tween := create_tween()
	tween.tween_property(self, "bounce", 1.0, 0.3).from(1.0 + amount).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	if _speed > 0 or (_tween and _tween.is_running()):
		_at += _speed * delta
		if floori(_at) != _seen:
			_seen = floori(_at)
			passed.emit()
		queue_redraw()
	elif golden:
		queue_redraw()


func _draw() -> void:
	if _strip.is_empty():
		return
	var side := minf(size.x, size.y) * SIDE_SHARE
	if golden:
		draw_rect(Rect2(Vector2.ZERO, size), Color("fff0b0"))
		draw_set_transform(size / 2, _time * 0.9)
		draw_texture_rect(Art.GLOW, Rect2(Vector2.ONE * -size.y, Vector2.ONE * size.y * 2), false, Color("ffb300"))
		draw_set_transform(Vector2.ZERO)
	var first := floori(_at)
	for step in [-1, 0, 1, 2]:
		var index: int = first + step
		var center := Vector2(size.x / 2, size.y / 2 + (_at - index) * size.y)
		var stretch := Vector2(1, 1.0 + _speed * 0.012) * (bounce if index == roundi(_at) else 1.0)
		var texture := Art.icon(_strip[posmod(index, _strip.size())])
		draw_texture_rect(texture, Rect2(center - Vector2.ONE * side / 2 * stretch, Vector2.ONE * side * stretch), false,
			Color(1, 1, 1, 0.75) if _speed > SPEED * 0.5 else Color.WHITE)
	# Pencerenin üstünden vuran gölge, şeridi yuvarlak gösterir.
	for i in 6:
		var shade := Color(0.35, 0.2, 0.28, 0.13 * (1.0 - i / 6.0))
		draw_rect(Rect2(0, i * 2.5, size.x, 2.5), shade)
		draw_rect(Rect2(0, size.y - (i + 1) * 2.5, size.x, 2.5), shade)
	if golden:
		for i in 4:
			var phase := fposmod(_time * 0.8 + i * 0.27, 1.0)
			var spot := size * Vector2([0.2, 0.8, 0.3, 0.74][i], [0.25, 0.3, 0.8, 0.72][i])
			_sparkle(spot, 7.0 * sin(phase * PI))


func _sparkle(center: Vector2, reach: float) -> void:
	if reach < 0.6:
		return
	var points := PackedVector2Array()
	for i in 8:
		points.append(center + Vector2.from_angle(i * TAU / 8) * (reach if i % 2 == 0 else reach * 0.32))
	draw_colored_polygon(points, Color.WHITE)
