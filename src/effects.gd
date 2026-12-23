extends Node2D

## Oyun olaylarının kısa süreli görsel tepkileri. Kuralları ve yerleşimi değiştirmez.
const CUBE := preload("res://art/cube.png")
## Konfeti parçalarının en küçük ve en büyük kenarı.
const CONFETTI_SIDES := Vector2(9, 17)


## Büyüyerek kaybolan kare.
func pop(center: Vector2, side: float, color: Color, texture: Texture2D = CUBE) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.self_modulate = color
	sprite.position = center
	sprite.scale = Vector2.ONE * side / texture.get_width()
	add_child(sprite)
	var tween := sprite.create_tween().set_parallel()
	tween.tween_property(sprite, "scale", sprite.scale * 1.5, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.22)
	tween.chain().tween_callback(sprite.queue_free)


## Dağılan kırıklar.
func burst(center: Vector2, colors: Array, amount := 14) -> void:
	var bits := _particles(center, colors, amount)
	bits.lifetime = 0.6
	bits.spread = 180.0
	bits.initial_velocity_min = 60.0
	bits.initial_velocity_max = 170.0
	bits.gravity = Vector2(0, 420)
	bits.scale_amount_min = 3.0
	bits.scale_amount_max = 7.0
	bits.emitting = true


## Yukarı fırlayıp süzülen konfeti. `lean` yatay yönü, `shape` parçaların biçimini verir.
func confetti(from: Vector2, colors: Array, lean: float, shape: Texture2D) -> void:
	var bits := _particles(from, colors, 70)
	bits.texture = shape
	bits.lifetime = 2.6
	bits.direction = Vector2(lean, -1.0)
	bits.spread = 28.0
	bits.initial_velocity_min = 260.0
	bits.initial_velocity_max = 520.0
	bits.damping_min = 60.0
	bits.damping_max = 140.0
	bits.gravity = Vector2(0, 330)
	bits.scale_amount_min = CONFETTI_SIDES.x / shape.get_width()
	bits.scale_amount_max = CONFETTI_SIDES.y / shape.get_width()
	bits.emitting = true


func bump(node: CanvasItem, base: Vector2, amount := 0.25) -> void:
	_replace_tween(node, "bump").tween_property(node, "scale", base, 0.18).from(base * (1.0 + amount))


## Geçersiz seçimde kutunun başını sallaması.
func wiggle(node: Node2D) -> void:
	var tween := _replace_tween(node, "wiggle")
	for angle in [0.12, -0.1, 0.06, 0.0]:
		tween.tween_property(node, "rotation", angle, 0.055)


func shake(node: Node2D, strength := 5.0) -> void:
	var tween := _replace_tween(node, "shake")
	for i in 5:
		var side := 1.0 if i % 2 else -1.0
		tween.tween_property(node, "position", Vector2(side, side * 0.4) * strength * (1.0 - i / 5.0), 0.04)
	tween.tween_property(node, "position", Vector2.ZERO, 0.04)


func clear() -> void:
	for child in get_children():
		child.free()


func _particles(center: Vector2, colors: Array, amount: int) -> CPUParticles2D:
	var bits := CPUParticles2D.new()
	bits.emitting = false
	bits.one_shot = true
	bits.explosiveness = 0.95
	bits.amount = amount
	bits.position = center
	bits.angle_max = 360.0
	bits.angular_velocity_min = -360.0
	bits.angular_velocity_max = 360.0
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array(range(colors.size()).map(func(i): return float(i) / colors.size()))
	ramp.colors = PackedColorArray(colors)
	bits.color_initial_ramp = ramp
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	bits.color_ramp = fade
	bits.finished.connect(bits.queue_free)
	add_child(bits)
	return bits


func _replace_tween(node: Node, key: String) -> Tween:
	var old: Variant = node.get_meta(key) if node.has_meta(key) else null
	if old is Tween:
		old.kill()
	var tween := node.create_tween()
	node.set_meta(key, tween)
	return tween
