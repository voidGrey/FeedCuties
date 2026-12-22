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
	_title.text = kind.capitalize()
	_description.text = "Bu kutu özel bir özellik taşıyor. Kutunun üstündeki işarete dikkat et."
	_kind = kind
	_workshop = workshop
	_resume_after_close = not get_tree().paused
	get_tree().paused = true
	show()
	_example.get_node("AnimationPlayer").play("bounce")
	_confirm.grab_focus()


func _confirm_explanation() -> void:
	_example.get_node("AnimationPlayer").stop()
	hide()
	if _resume_after_close:
		get_tree().paused = false
	answered.emit(_kind, _workshop)


func _exit_tree() -> void:
	if visible and _resume_after_close:
		get_tree().paused = false
