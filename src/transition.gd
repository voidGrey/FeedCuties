extends CanvasLayer
## Sahne değişimini kısa bir kararmanın arkasına saklar.

const SECONDS := 0.16

var _shade := ColorRect.new()
var _tween: Tween
var _swapping := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color("40252f")
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.hide()
	add_child(_shade)


func to_file(path: String) -> void:
	to_node(load(path).instantiate())


func to_node(scene: Node) -> void:
	if _swapping:
		scene.queue_free()
		return
	_swapping = true
	_shade.modulate.a = 0.0
	_fade(1.0).tween_callback(_swap.bind(scene))


## Hemen kapanır ve yeni içeriği yavaşça gösterir. Aynı sahnedeki bölüm değişiminde kullanılır.
func reveal() -> void:
	if _swapping:
		return
	_shade.modulate.a = 1.0
	_fade(0.0, 0.05).tween_callback(_shade.hide)


func _swap(scene: Node) -> void:
	if get_tree().change_scene_to_node(scene) == OK:
		await get_tree().scene_changed
	else:
		scene.queue_free()
	_swapping = false
	reveal()


func _fade(alpha: float, delay := 0.0) -> Tween:
	if _tween:
		_tween.kill()
	_shade.show()
	_tween = create_tween()
	_tween.tween_property(_shade, "modulate:a", alpha, SECONDS).set_delay(delay)
	return _tween
