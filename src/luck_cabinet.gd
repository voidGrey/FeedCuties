extends Control
## Şans makinesinin kendisi: gövde, yüz, kol, pencereler ve takılı parçalar.
## Sonucu dışarıdan alır, yalnızca canlandırır. 340×286 ölçüsünde çizilir, sahibi ölçekler.

signal pulled

const Art := preload("res://src/luck_art.gd")
const Reel := preload("res://src/luck_reel.gd")
const FRAME := Vector2(340, 286)
const GLASS := Rect2(44, 110, 232, 92)
const FACE := Vector2(160, 58)
const SOCKETS := 3
const PULL := 0.2

var reels: Array[Reel] = []
## Durma aralarını kısaltır. Oyuncu ekrana dokununca açılır.
var hurry := false
var _body := TextureRect.new()
var _lever := TextureRect.new()
var _face := Control.new()
var _sockets: Array[Panel] = []
var _mood := "calm"
var _time := 0.0
var _blink := 2.0
var _look := Vector2.ZERO
var _turning := false


func _init() -> void:
	custom_minimum_size = FRAME
	size = FRAME


func _ready() -> void:
	_lever.texture = preload("res://art/luck/lever.svg")
	_lever.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lever.position = Vector2(281, 96)
	_lever.size = Vector2(48, 108)
	_lever.pivot_offset = Vector2(24, 96)
	_lever.gui_input.connect(_on_lever_input)
	_lever.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	add_child(_lever)
	_body.texture = preload("res://art/luck/machine.svg")
	_body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_body.size = Vector2(320, 286)
	_body.pivot_offset = Vector2(160, 276)
	_body.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_body)
	var glass := Panel.new()
	glass.position = GLASS.position
	glass.size = GLASS.size
	glass.add_theme_stylebox_override("panel", _box(Color("6b3f4c"), 18, Color("563657"), 4))
	glass.mouse_filter = MOUSE_FILTER_IGNORE
	glass.name = "Glass"
	_body.add_child(glass)
	for i in SOCKETS:
		var socket := Panel.new()
		socket.size = Vector2(38, 38)
		socket.position = Vector2(160 + (i - 1) * 48 - 19, 210)
		socket.pivot_offset = socket.size / 2
		socket.add_theme_stylebox_override("panel", _box(Color("8f5533"), 19, Color("6d3d27"), 3))
		socket.mouse_filter = MOUSE_FILTER_IGNORE
		_body.add_child(socket)
		_sockets.append(socket)
	_face.position = FACE
	_face.draw.connect(_draw_face)
	_body.add_child(_face)


func setup(windows: int, parts: Array, pool: Array) -> void:
	if reels.size() != windows:
		for reel in reels:
			reel.free()
		reels.clear()
		var gap := 7.0
		var width := (GLASS.size.x - 16 - gap * (windows - 1)) / windows
		for i in windows:
			var reel := Reel.new()
			reel.position = Vector2(8 + i * (width + gap), 8)
			reel.size = Vector2(width, GLASS.size.y - 16)
			reel.add_theme_stylebox_override("panel", _box(Color("fff8ea"), 12, Color("d9b99a"), 2))
			reel.show_picture(pool[i % pool.size()])
			reel.passed.connect(_on_passed)
			_body.get_node("Glass").add_child(reel)
			reels.append(reel)
	for i in SOCKETS:
		var id: String = parts[i] if i < parts.size() else ""
		if _sockets[i].get_meta("part", "") == id:
			continue
		_sockets[i].set_meta("part", id)
		for old in _sockets[i].get_children():
			old.free()
		if not id.is_empty():
			var icon := Art.picture(Art.icon(id), 32)
			icon.position = Vector2(3, 3)
			icon.size = Vector2(32, 32)
			_sockets[i].add_child(icon)
			_bounce(_sockets[i], 1.7)


## Kolu çeker, pencereleri sırayla durdurur. Son pencere duruncaya kadar bekletir.
func spin(shown: Array, golden: Array, pool: Array) -> void:
	hurry = false
	_turning = true
	mood("spin")
	Feedback.play("lever")
	Feedback.vibrate(25)
	var pull := create_tween()
	# Kol dar ekranda taşmasın diye yana değil aşağı iner.
	pull.tween_property(_lever, "rotation", PULL, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pull.parallel().tween_property(_lever, "scale", Vector2(1.1, 0.5), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pull.tween_property(_lever, "rotation", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	pull.parallel().tween_property(_lever, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_squash(0.05)
	await get_tree().create_timer(0.12).timeout
	for reel in reels:
		reel.start(pool)
	await _pause(0.65)
	for i in reels.size():
		var slow := i == reels.size() - 1 and _close_to_joker(shown, i) and not hurry
		if slow:
			mood("wow")
		await reels[i].stop(shown[i], golden[i], slow)
		Feedback.play("reel", 1.0 + 0.12 * i)
		Feedback.vibrate(35 if golden[i] else 15)
		_squash(0.02)
		if i < reels.size() - 1:
			await _pause(0.12)
	_turning = false
	mood("calm")


## calm, spin, happy, wow veya sad.
func mood(value: String) -> void:
	_mood = value
	_face.queue_redraw()


## Pencerenin ekrandaki ortası.
func reel_center(i: int) -> Vector2:
	return reels[i].get_global_transform() * (reels[i].size / 2)


func socket_center(i: int) -> Vector2:
	return _sockets[i].get_global_transform() * (_sockets[i].size / 2)


func hop() -> void:
	_squash(0.09)


func shake(strength := 7.0) -> void:
	var tween := create_tween()
	for i in 12:
		tween.tween_property(_body, "position:x", (1 if i % 2 else -1) * strength * (1.0 - i / 12.0), 0.04)
	tween.tween_property(_body, "position:x", 0.0, 0.04)


# Son pencereden önce aynı joker geldiyse sonuç merak edilir.
func _close_to_joker(shown: Array, last: int) -> bool:
	for kind in Art.JokerBar.ICONS:
		var before := shown.slice(0, last).count(kind)
		if before == 1 or before == 2:
			return true
	return false


func _pause(seconds: float) -> void:
	var left := seconds
	while left > 0 and not hurry:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _squash(amount: float) -> void:
	_body.scale = Vector2(1 + amount, 1 - amount)
	create_tween().tween_property(_body, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _bounce(item: Control, from: float) -> void:
	item.scale = Vector2.ONE * from
	create_tween().tween_property(item, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_passed() -> void:
	Feedback.play("tick")


func _on_lever_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pulled.emit()


static func _box(color: Color, corner: int, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_corner_radius_all(corner)
	box.set_border_width_all(width)
	return box


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.8, 4.2)
	_look = Vector2(0, 5) if _turning else Vector2(sin(_time * 0.7) * 3, 0)
	if not _turning:
		_body.rotation = sin(_time * 1.6) * 0.006
	_face.queue_redraw()


func _draw_face() -> void:
	var ink := Color("321e38")
	var bob := Vector2(0, sin(_time * 2.2) * 1.2)
	for side in [-1, 1]:
		var eye := bob + Vector2(side * 22, -2)
		if _mood == "happy":
			_face.draw_arc(eye + Vector2(0, 4), 8, PI * 1.12, PI * 1.88, 12, ink, 4.5, true)
		elif _mood == "sad":
			_face.draw_arc(eye + Vector2(0, -4), 7, PI * 0.15, PI * 0.85, 12, ink, 4, true)
		elif _blink < 0:
			_face.draw_line(eye - Vector2(7, 0), eye + Vector2(7, 0), ink, 4, true)
		else:
			var reach := 11.0 if _mood == "wow" else 8.5
			_face.draw_circle(eye + _look * 0.4, reach, ink, true, -1, true)
			_face.draw_circle(eye + _look * 0.4 + Vector2(-2.6, -3.2) + _look * 0.3, reach * 0.36, Color.WHITE, true, -1, true)
			_face.draw_circle(eye + _look * 0.4 + Vector2(2.8, 3), reach * 0.17, Color.WHITE, true, -1, true)
		_face.draw_set_transform(bob + Vector2(side * 38, 9), 0, Vector2(1.5, 1))
		_face.draw_circle(Vector2.ZERO, 4.6, Color("ff827e"), true, -1, true)
		_face.draw_set_transform(Vector2.ZERO)
	var mouth := bob + Vector2(0, 7)
	match _mood:
		"wow", "spin":
			_face.draw_circle(mouth + Vector2(0, 2), 6.0 if _mood == "wow" else 3.6, ink, true, -1, true)
			_face.draw_circle(mouth + Vector2(0, 4), 3.0 if _mood == "wow" else 1.4, Color("ff827e"), true, -1, true)
		"happy":
			var lips := PackedVector2Array()
			for i in 13:
				lips.append(mouth + Vector2.from_angle(PI * i / 12) * Vector2(10, 11) + Vector2(0, -2))
			_face.draw_colored_polygon(lips, ink)
			_face.draw_circle(mouth + Vector2(0, 4.5), 3.6, Color("ff827e"), true, -1, true)
		"sad":
			_face.draw_arc(mouth + Vector2(0, 7), 6, PI * 1.2, PI * 1.8, 10, ink, 3.4, true)
		_:
			_face.draw_arc(mouth - Vector2(0, 4), 7, PI * 0.15, PI * 0.85, 12, ink, 3.6, true)
