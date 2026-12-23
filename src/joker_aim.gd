extends Control

## Jokerin hedefini seçtirir. Oyun bu sırada bekler. Basılı tutup gezdirmek hedefi gösterir,
## bırakmak seçer. Hedefin ne olduğuna sahne karar verir.
signal aimed(point: Vector2)
signal cancelled

const Motion := preload("res://src/motion.gd")
const Jokers := preload("res://src/core/jokers.gd")
const SHADE := Color(0.13, 0.07, 0.17, 0.6)

var kind := ""
var _region := Rect2()
var _targets: Array[Rect2] = []
## Noktadaki hedefi {cells: [[Rect2, Color], ...], frame: Rect2} olarak verir. Geçersizse boştur.
var _preview := Callable()
var _shown := {}
var _pressed := false
@onready var _card := $Card


func _ready() -> void:
	$Card/Rows/Cancel.pressed.connect(cancel)
	hide()


## `targets` baştan işaretlenen seçeneklerdir. `card_top` yönergenin yeridir.
func open(joker: String, region: Rect2, targets: Array[Rect2], card_top: float, preview: Callable) -> void:
	kind = joker
	_region = region
	_targets = targets
	_preview = preview
	_shown = {}
	_pressed = false
	$Card/Rows/Title.text = Jokers.TITLES[kind]
	$Card/Rows/Text.text = Jokers.HINTS[kind]
	show()
	_card.reset_size()
	_card.position = Vector2((size.x - _card.size.x) / 2, card_top)
	Motion.fade_in(self)
	Motion.pop(_card)
	queue_redraw()


func close() -> void:
	hide()
	_preview = Callable()


func cancel() -> void:
	if visible:
		close()
		cancelled.emit()


func say(text: String) -> void:
	$Card/Rows/Text.text = text


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pressed = event.pressed
		if event.pressed:
			_point_at(event.position)
		else:
			_release(event.position)
	elif event is InputEventMouseMotion and _pressed:
		_point_at(event.position)


func _point_at(point: Vector2) -> void:
	_shown = _preview.call(point)
	queue_redraw()


func _release(point: Vector2) -> void:
	_point_at(point)
	if not _shown.is_empty():
		aimed.emit(point)
	elif _region.has_point(point):
		Feedback.play("deny")
		Feedback.vibrate(35)


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, _region.position.y), SHADE)
	draw_rect(Rect2(0, _region.end.y, size.x, size.y - _region.end.y), SHADE)
	draw_rect(Rect2(0, _region.position.y, _region.position.x, _region.size.y), SHADE)
	draw_rect(Rect2(_region.end.x, _region.position.y, size.x - _region.end.x, _region.size.y), SHADE)
	if not _shown.is_empty() and kind == "color":
		draw_rect(_region, SHADE)
	for item in _shown.get("cells", []):
		draw_rect(item[0], item[1])
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color("ffda70")
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(10)
	for target in _targets:
		draw_style_box(ring, target.grow(3))
	if _shown.has("frame"):
		draw_style_box(ring, _shown.frame.grow(4))
