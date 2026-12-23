extends Node2D

const BODY := preload("res://art/bee.svg")
const WING := preload("res://art/bee_wing.svg")
const FRAME := Rect2(-11, -11, 22, 22)
## Kostüm gövdeyle aynı ölçekte çizilir, bu alan başın üstünü kaplar.
const COSTUME_FRAME := Rect2(-5.28, -18.48, 18.48, 18.48)
const HINGE := Vector2(-3, -1)

## Süsleme odasında seçilen kostüm. Sade arıda boştur.
var costume: Texture2D:
	set(value):
		costume = value
		queue_redraw()

var _flap := 0.0
var _color: Color


func pose(direction: Vector2, distance: float, color: Color) -> void:
	if absf(direction.x) > 0.01:
		scale.x = signf(direction.x)
	_flap = 0.04 + sin(distance * 0.25) * 0.19
	_color = color
	queue_redraw()


func _draw() -> void:
	draw_set_transform(HINGE, _flap)
	draw_texture_rect(WING, Rect2(FRAME.position - HINGE, FRAME.size), false)
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(0, 5.3), 5.3, _color, true, -1, true)
	draw_texture_rect(BODY, FRAME, false)
	if costume:
		draw_texture_rect(costume, COSTUME_FRAME, false)
