extends Node2D

const FACE := preload("res://art/sprout.svg")
const INK := Color("39253a")
const SKIN := Color("69e4cf")
var stride := 0.0
var shirt: Color
var loaded := false


func pose(direction: Vector2, distance: float, color: Color, carrying: bool) -> void:
	if absf(direction.x) > 0.01:
		scale.x = signf(direction.x)
	stride = distance * TAU / 56.0
	shirt = color
	loaded = carrying
	queue_redraw()


func _oval(center: Vector2, radii: Vector2, fill: Color) -> void:
	draw_set_transform(center, 0, radii / 10.0)
	draw_circle(Vector2.ZERO, 10, INK, true, -1, true)
	draw_set_transform(center, 0, (radii - Vector2.ONE * 1.1) / 10.0)
	draw_circle(Vector2.ZERO, 10, fill, true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var step := sin(stride)
	var lift := absf(cos(stride))
	var bob := Vector2.UP * lift * 2.2
	draw_set_transform(Vector2(0, 19), 0, Vector2(12, 3))
	draw_circle(Vector2.ZERO, 1, Color("44253955"))
	draw_set_transform(Vector2.ZERO)
	for side in [-1, 1]:
		var foot := Vector2(side * (3 + step * 5), 16 - maxf(0, side * cos(stride)) * 5)
		draw_line(Vector2(0, 9) + bob, foot, INK, 5, true)
		_oval(foot, Vector2(5, 3.6), Color("ffbb47"))
	_oval(Vector2(0, 7) + bob, Vector2(9, 8), shirt)
	for side in [-1, 1]:
		var hand := Vector2(side * (10 - 2 * step), 8 + side * step * 3) + bob
		draw_line(Vector2(side * 6, 5) + bob, hand, INK, 4, true)
		_oval(hand, Vector2.ONE * 3.6, SKIN)
	draw_set_transform(bob, step * 0.07)
	draw_texture_rect(FACE, Rect2(-16, -22, 32, 27.2), false)
	draw_set_transform(Vector2.ZERO)
	if loaded:
		$Cargo.position = Vector2(-14, 5) + bob
