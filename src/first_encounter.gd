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


func open_for_workshop() -> void:
	open("Özel bloklar", "Henüz özel blok türü eklenmedi.", true, "")


func open(title_text: String, description_text: String, workshop := false, kind := "") -> void:
	_title.text = title_text
	_description.text = description_text
	_kind = kind
	_workshop = workshop
	_resume_after_close = not get_tree().paused
	get_tree().paused = true
	show()
	_example.set_process(true)
	if _example.has_method("start_example"):
		_example.start_example(workshop)


func _confirm_explanation() -> void:
	answered.emit(_kind, _workshop)
	hide()
	_example.set_process(false)
	if _resume_after_close:
		get_tree().paused = false
