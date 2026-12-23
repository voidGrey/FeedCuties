extends Sprite2D

## Bölüm kazanılınca resmi çukurdan başlayarak geri getirir, ardından parıltı ve
## konfetiyle kutlar. Süreler gerçek zamandır, oyun hızından etkilenmez.
signal finished

const Effects := preload("res://src/effects.gd")
const REVEAL_SECONDS := 1.0
const SHINE_SECONDS := 0.7
const HOLD_SECONDS := 0.35

var playing := false
var done := false
## Konfeti parçalarının biçimi.
var party: Texture2D = preload("res://art/looks/party/confetti.svg")
var _tween: Tween


func _init() -> void:
	name = "Victory"
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = ShaderMaterial.new()
	material.shader = preload("res://art/picture.gdshader")
	hide()


## `colors` satır satır hücre renkleridir. Boş hücre saydamdır.
func play(colors: Array, rect: Rect2, pit: Vector2, effects: Effects) -> void:
	var dims := Vector2i(colors[0].size(), colors.size())
	var image := Image.create_empty(dims.x, dims.y, false, Image.FORMAT_RGBA8)
	var palette := {}
	for y in dims.y:
		for x in dims.x:
			image.set_pixel(x, y, colors[y][x])
			if colors[y][x].a > 0:
				palette[colors[y][x]] = true
	texture = ImageTexture.create_from_image(image)
	place(rect)
	var origin := (pit - rect.position) / rect.size
	var reach := 0.0
	for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		reach = maxf(reach, ((corner - origin) * Vector2(dims)).length())
	material.set_shader_parameter("dims", Vector2(dims))
	material.set_shader_parameter("origin", origin)
	material.set_shader_parameter("reach", reach)
	material.set_shader_parameter("reveal", 0.0)
	material.set_shader_parameter("shine", -1.0)
	playing = true
	show()
	Feedback.duck_music(REVEAL_SECONDS + 2.0)
	Feedback.play("reveal")
	_tween = create_tween()
	_tween.tween_property(material, "shader_parameter/reveal", 1.0, REVEAL_SECONDS)
	_tween.tween_callback(func():
		Feedback.play("win")
		Feedback.vibrate(120)
		for side in [0.12, 0.88]:
			effects.confetti(rect.position + rect.size * Vector2(side, 0.75), palette.keys(), 0.5 - side, party))
	_tween.tween_property(material, "shader_parameter/shine", 1.7, SHINE_SECONDS).from(-0.25)
	_tween.tween_interval(HOLD_SECONDS)
	_tween.tween_callback(_finish)


func place(rect: Rect2) -> void:
	position = rect.position
	if texture:
		scale = rect.size / texture.get_size()


func skip() -> void:
	if playing:
		_tween.kill()
		material.set_shader_parameter("reveal", 1.0)
		material.set_shader_parameter("shine", -1.0)
		_finish()


func reset() -> void:
	if _tween:
		_tween.kill()
	playing = false
	done = false
	hide()


func _finish() -> void:
	playing = false
	done = true
	finished.emit()
