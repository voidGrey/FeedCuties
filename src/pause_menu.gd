extends ColorRect

signal restart_requested
signal menu_requested

const Motion := preload("res://src/motion.gd")


func _ready() -> void:
	$Card/Rows/Resume.pressed.connect(close)
	$Card/Rows/Restart.pressed.connect(func():
		close()
		restart_requested.emit())
	# Sahne değişene kadar oyun duraklı kalır.
	$Card/Rows/Menu.pressed.connect(menu_requested.emit)


func open(level: String) -> void:
	if visible or get_tree().paused:
		return
	$Card/Rows/Level.text = level
	get_tree().paused = true
	show()
	Motion.fade_in(self)
	Motion.pop($Card)


func close() -> void:
	if visible:
		hide()
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	close()
