extends Control

## İlk bölümde temel kuralları oyunu durdurmadan üç adımda anlatır.
## İlk adım kutu seçilince, sonrakiler düğmeyle geçilir.
signal step_changed(step: int)
signal finished

const STEPS := [
	["Bir kutuya dokun", "Kutu boş bir slota geçer ve arılarını yola çıkarır.", ""],
	["Arılar kendi rengini toplar", "Yalnızca yolu açık karelere ulaşırlar. Kutudaki sayı bitince slot boşalır.", "Devam"],
	["Slotlara dikkat et", "Bütün slotlar dolar ve arılar gidecek kare bulamazsa kilitlenirsin. Önce yol açan renkleri seç.", "Anladım"],
]
const SHADE := Color(0.13, 0.07, 0.17, 0.5)

var step := -1
var _focus := Rect2()
var _pulse := 0.0
@onready var _panel: PanelContainer = $Panel
@onready var _hand: TextureRect = $Hand


func _ready() -> void:
	$Panel/Rows/Next.pressed.connect(advance)
	hide()


func start() -> void:
	step = -1
	show()
	advance()


func box_selected() -> void:
	if visible and step == 0:
		advance()


func advance() -> void:
	step += 1
	if step >= STEPS.size():
		stop()
		finished.emit()
		return
	$Panel/Rows/Title.text = STEPS[step][0]
	$Panel/Rows/Text.text = STEPS[step][1]
	$Panel/Rows/Next.text = STEPS[step][2]
	$Panel/Rows/Next.visible = not STEPS[step][2].is_empty()
	_panel.pivot_offset = _panel.size / 2
	_panel.create_tween().tween_property(_panel, "scale", Vector2.ONE, 0.25) \
		.from(Vector2.ONE * 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	step_changed.emit(step)


func stop() -> void:
	step = -1
	hide()


## Boş alan verilirse karartma ve el işareti görünmez.
func focus(area: Rect2, top: float) -> void:
	_focus = area
	_panel.position.y = top
	_panel.reset_size()
	_hand.visible = step == 0
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse = fmod(_pulse + delta, 1.0)
	if _hand.visible:
		var press := absf(sin(PI * _pulse))
		_hand.position = _focus.get_center() + Vector2(-6, 2 + 14 * press)
	queue_redraw()


func _draw() -> void:
	if not _focus.has_area():
		return
	var hole := _focus.grow(6)
	draw_rect(Rect2(0, 0, size.x, hole.position.y), SHADE)
	draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), SHADE)
	draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), SHADE)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), SHADE)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color("ffda70")
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(14)
	draw_style_box(ring, hole.grow(2 + 3 * sin(PI * _pulse)))
