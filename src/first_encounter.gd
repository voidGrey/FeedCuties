extends CanvasLayer

signal answered(kind: String, workshop: bool)

@onready var _title: Label = $Panel/VBox/Title
@onready var _description: Label = $Panel/VBox/Description
@onready var _example: Control = $Panel/VBox/Example
@onready var _confirm: Button = $Panel/VBox/Confirm

var _resume_after_close := false
var _kind := ""
var _workshop := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_confirm.pressed.connect(_confirm_explanation)
	hide()


func present(kind: String, workshop := false) -> void:
	if visible:
		return
	_title.text = "Gizli Kutu" if kind == "hidden_box" else kind.capitalize()
	_description.text = "Paket rengi ve arı sayısını gizler. Ön sıraya gelince açılır." if kind == "hidden_box" else "Bu kutu özel bir özellik taşıyor. Kutunun üstündeki işarete dikkat et."
	if kind == "linked_box":
		_title.text = "Bağlı Kutular"
		_description.text = "İkisi de öne gelince birine dokun. İki boş yuva gerekir. Son arı çıkınca iki yuva birlikte açılır."
		var block: TextureRect = _example.get_node("Block")
		block.position.x -= 45
		var mate := TextureRect.new()
		mate.name = "Mate"
		mate.texture = block.texture
		mate.expand_mode = block.expand_mode
		mate.size = block.size
		mate.position.x = 90
		block.add_child(mate)
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(-30, 36), Vector2(12, 36)])
		line.width = 7
		mate.add_child(line)
	_kind = kind
	_workshop = workshop
	_resume_after_close = not get_tree().paused
	get_tree().paused = true
	show()
	_example.get_node("AnimationPlayer").play("bounce")
	if kind == "hidden_box":
		_show_hidden_example()
	_confirm.grab_focus()


func _confirm_explanation() -> void:
	_example.get_node("AnimationPlayer").stop()
	if _kind == "linked_box":
		_example.get_node("Block/Mate").free()
		_example.get_node("Block").position.x += 45
	if _kind == "hidden_box":
		_example.get_node("Block/Package").queue_free()
		_example.get_node("Block/RevealCount").queue_free()
	hide()
	if _resume_after_close:
		get_tree().paused = false
	answered.emit(_kind, _workshop)


func _exit_tree() -> void:
	if visible and _resume_after_close:
		get_tree().paused = false
func _show_hidden_example() -> void:
	var block: Control = _example.get_node("Block")
	var count := Label.new()
	count.name = "RevealCount"
	count.text = "5"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.add_theme_font_size_override("font_size", 28)
	block.add_child(count)
	count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var package := TextureRect.new()
	package.name = "Package"
	package.texture = preload("res://art/hidden_box_gift.png")
	package.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	package.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	block.add_child(package)
	package.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := package.create_tween().set_loops().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_interval(1.0)
	tween.tween_property(package, "scale:y", 0.0, 0.5)
	tween.tween_interval(1.2)
	tween.tween_property(package, "scale:y", 1.0, 0.1)