extends PanelContainer

## Alt çubuktaki tek satırlık sonuç. Türü simge ve renk birlikte anlatır.
enum Kind { INFO, SUCCESS, WARNING, ERROR }

const Ui := preload("res://tools/map_generator/ui.gd")
const LOOK := [["info", "a9c4e4", "1a2535"], ["success", "5df2a5", "12302a"], ["warning", "ffcf5c", "33291a"], ["error", "ffb4a2", "3a1f24"]]
var kind := Kind.INFO
var text: String:
	get:
		return _label.text
	set(value):
		info(value)
var _icon := TextureRect.new()
var _label := Label.new()


func _init() -> void:
	var line := Ui.row(self, 8)
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	line.add_child(_icon)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Satır genişliği belli olmadan hesaplanan yükseklik pencereyi uzatmasın.
	_label.custom_minimum_size.x = 480
	line.add_child(_label)


func info(message: String) -> void:
	_show(Kind.INFO, message)


func success(message: String) -> void:
	_show(Kind.SUCCESS, message)


func warn(message: String) -> void:
	_show(Kind.WARNING, message)


func error(message: String) -> void:
	_show(Kind.ERROR, message)


func _show(next: Kind, message: String) -> void:
	kind = next
	_label.text = message
	_label.add_theme_color_override("font_color", Color(LOOK[next][1]))
	_icon.texture = Ui.icon(LOOK[next][0])
	add_theme_stylebox_override("panel", Ui.surface(LOOK[next][2], 8, 7))
