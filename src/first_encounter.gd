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
	if kind == "lock_box":
		_title.text = "Kilit ve Anahtar"
		_description.text = "Arılarla anahtarın yolunu aç. Anahtar aynı numaralı kilide uçar ve kutuyu serbest bırakır."
		_show_key_path()
	if kind == "board":
		_title.text = "Çekiç ve Tahta"
		_description.text = "Çekiç öne gelince kendi rengindeki tahtaya vurur. Can bitince tahta kalkar ve altındakiler açılır."
		_show_strike()
	if kind == "machine":
		_title.text = "Kaynak Generatörü"
		_description.text = "Çevrili alanda kendi rengi toplanınca aynı yere yenisini fırlatır. Üstündeki sayı bitince kaybolur."
		_show_refill()
	if kind == "hidden_stack":
		_title.text = "Gizli Kutu Yığını"
		_description.text = "Öndeki kutuyu al. Paket her seferinde bir kutu çıkarır. Son kutu çıkınca paket kaybolur."
		_show_stack()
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
	if _kind == "lock_box":
		_example.get_node("Block/Path").free()
		_example.get_node("Block").self_modulate = Color.WHITE
	if _kind == "board":
		_example.get_node("Block").modulate = _example.get_node("Block/Strike").get_child(0).modulate
		_example.get_node("Block/Strike").free()
		_example.get_node("Block").self_modulate = Color.WHITE
	if _kind == "machine":
		_example.get_node("Block").modulate = _example.get_node("Block/Refill").get_child(0).modulate
		_example.get_node("Block/Refill").free()
		_example.get_node("Block").self_modulate = Color.WHITE
	if _kind == "hidden_stack":
		_example.get_node("Block/Stack").free()
		_example.get_node("Block").position.x -= 45
		_example.get_node("Block").self_modulate = Color.WHITE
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

func _show_stack() -> void:
	var block: TextureRect = _example.get_node("Block")
	block.position.x += 45
	var stack := TextureRect.new()
	stack.name = "Stack"
	stack.texture = preload("res://art/hidden_box_gift.png")
	stack.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stack.size = block.size
	stack.position.x = -90
	block.add_child(stack)
	var count := Label.new()
	count.text = "×2"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.add_theme_color_override("font_outline_color", Color.BLACK)
	count.add_theme_constant_override("outline_size", 5)
	count.size = stack.size
	stack.add_child(count)
	var tween := stack.create_tween().set_loops().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for left in [1, 0]:
		tween.tween_interval(0.7)
		tween.tween_property(block, "self_modulate:a", 0.0, 0.2)
		tween.tween_property(count, "text", "×%d" % left, 0)
		if left == 0:
			tween.tween_callback(stack.hide)
		tween.tween_property(block, "self_modulate:a", 1.0, 0.3)
	tween.tween_interval(0.7)
	tween.tween_property(count, "text", "×2", 0)
	tween.tween_callback(stack.show)


func _show_refill() -> void:
	var block: TextureRect = _example.get_node("Block")
	block.self_modulate = Color.TRANSPARENT
	var orange := block.modulate
	block.modulate = Color.WHITE
	var scene := Node2D.new()
	scene.name = "Refill"
	scene.position = block.size / 2
	block.add_child(scene)
	var source := Sprite2D.new()
	source.texture = block.texture
	source.modulate = orange
	source.scale = Vector2.ONE * 38 / block.texture.get_width()
	source.position = Vector2(48, 0)
	scene.add_child(source)
	var machine := preload("res://src/machine_view.gd").new(1)
	scene.add_child(machine)
	var body := Rect2(-70, -20, 40, 40)
	var area: Array[Rect2] = [Rect2(26, -22, 44, 44)]
	var show_left := func(left: int):
		machine.present(body, orange, left, area)
	show_left.call(2)
	var tween := scene.create_tween().set_loops()
	for left in [1, 0]:
		tween.tween_interval(0.5)
		tween.tween_property(source, "position:y", 46.0, 0.3)
		tween.parallel().tween_property(source, "modulate:a", 0.0, 0.3)
		tween.tween_callback(func():
			source.position = Vector2(-50, 0)
			source.modulate.a = 1.0
			show_left.call(left))
		tween.tween_property(source, "position", Vector2(48, 0), 0.35)
	tween.tween_property(machine, "scale", Vector2.ZERO, 0.2)
	tween.tween_interval(0.7)
	tween.tween_callback(func():
		machine.scale = Vector2.ONE
		show_left.call(2))


func _show_strike() -> void:
	var block: TextureRect = _example.get_node("Block")
	block.self_modulate = Color.TRANSPARENT
	# Tahta ve çekiç kendi renkleriyle görünsün.
	var orange := block.modulate
	block.modulate = Color.WHITE
	var strike := Node2D.new()
	strike.name = "Strike"
	strike.position = block.size / 2
	block.add_child(strike)
	var source := Sprite2D.new()
	source.texture = block.texture
	source.scale = Vector2.ONE * 40 / block.texture.get_width()
	source.position.x = 52
	source.modulate = orange
	strike.add_child(source)
	var board := preload("res://src/board_view.gd").new(1)
	strike.add_child(board)
	var rects: Array[Rect2] = [Rect2(30, -22, 44, 44)]
	board.present(rects, 2, 2)
	var hammer := Sprite2D.new()
	hammer.texture = preload("res://art/hammer.svg")
	hammer.scale = Vector2.ONE * 52 / hammer.texture.get_width()
	hammer.z_index = 7
	strike.add_child(hammer)
	var tween := strike.create_tween().set_loops()
	for left in [1, 0]:
		tween.tween_callback(func():
			hammer.position = Vector2(-72, 0)
			hammer.rotation = 0
			hammer.show())
		tween.tween_interval(0.35)
		tween.tween_property(hammer, "position", Vector2(38, -14), 0.4)
		tween.parallel().tween_property(hammer, "rotation", -0.8, 0.4)
		tween.tween_property(hammer, "rotation", 0.6, 0.12)
		tween.tween_callback(func():
			hammer.hide()
			board.visible = left > 0
			board.present(rects, maxi(left, 1), 2))
	tween.tween_interval(0.8)
	tween.tween_callback(func():
		board.show()
		board.present(rects, 2, 2))


func _show_key_path() -> void:
	var block: TextureRect = _example.get_node("Block")
	block.self_modulate = Color.TRANSPARENT
	var path := Node2D.new()
	path.name = "Path"
	path.position = block.size / 2
	block.add_child(path)
	var obstacle := Sprite2D.new()
	obstacle.texture = block.texture
	obstacle.scale = Vector2.ONE * 42 / block.texture.get_width()
	path.add_child(obstacle)
	var key := preload("res://src/key_badge.gd").new(1, false)
	var lock := preload("res://src/key_badge.gd").new(1, true)
	path.add_child(key)
	path.add_child(lock)
	lock.position.x = 72
	key.position.x = -72
	var tween := path.create_tween().set_loops()
	tween.tween_interval(0.5)
	tween.tween_property(obstacle, "modulate:a", 0.0, 0.35)
	tween.tween_property(key, "position:x", 72.0, 0.6)
	tween.tween_property(path, "modulate:a", 0.0, 0.25)
	tween.tween_callback(func():
		key.position.x = -72
		obstacle.modulate.a = 1.0
		path.modulate.a = 1.0)
