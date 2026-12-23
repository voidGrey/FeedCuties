extends RefCounted
## Ekranların ortak kısa hareketleri.

const PRESS_SCALE := Vector2(0.94, 0.94)


## Kökün altındaki düğmeler basılınca hafifçe küçülür.
static func bind_presses(root: Node) -> void:
	for button: BaseButton in root.find_children("*", "BaseButton", true, false):
		if button is CheckButton or button.has_meta("press_motion"):
			continue
		button.set_meta("press_motion", true)
		button.pivot_offset_ratio = Vector2(0.5, 0.5)
		button.button_down.connect(_scale.bind(button, PRESS_SCALE, 0.06))
		button.button_up.connect(_scale.bind(button, Vector2.ONE, 0.22))


## Pencere kartını yerinde büyüterek açar.
static func pop(card: Control) -> void:
	card.pivot_offset_ratio = Vector2(0.5, 0.5)
	card.scale = Vector2(0.86, 0.86)
	_scale(card, Vector2.ONE, 0.26)


static func fade_in(item: CanvasItem) -> void:
	item.modulate.a = 0.0
	_tween(item).tween_property(item, "modulate:a", 1.0, 0.18)


static func _scale(control: Control, target: Vector2, seconds: float) -> void:
	if control.has_meta("scale_tween"):
		control.get_meta("scale_tween").kill()
	var tween := _tween(control)
	control.set_meta("scale_tween", tween)
	tween.tween_property(control, "scale", target, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Pencereler oyun duraklamışken de hareket etmeli.
static func _tween(node: Node) -> Tween:
	return node.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
