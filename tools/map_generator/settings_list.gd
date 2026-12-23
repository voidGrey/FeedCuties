extends VBoxContainer

## Sayısal ayar satırları: etiket, değer kutusu ve varsayılana dönüş düğmesi.
signal changed

const Ui := preload("res://tools/map_generator/ui.gd")
const Codec := preload("res://src/core/level_json.gd")
const LARGEST := 2147483647
var fields := {}
var resets := {}


## `spec`: etiket, varsayılan, açıklama. `highest` 0 ise üst sınır elle aşılabilir.
func add_field(parent: Control, key: String, spec: Array, lowest: int, highest := 0) -> void:
	var line := Ui.row(parent, 5)
	var caption := Ui.label(line, spec[0], 14)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.mouse_filter = Control.MOUSE_FILTER_PASS
	caption.tooltip_text = spec[2]
	var spin := SpinBox.new()
	spin.min_value = lowest
	spin.max_value = highest if highest else 100
	spin.allow_greater = highest == 0
	spin.custom_minimum_size.x = 92
	spin.tooltip_text = spec[2]
	spin.get_line_edit().tooltip_text = spec[2]
	spin.value = spec[1]
	spin.value_changed.connect(func(_value): changed.emit())
	line.add_child(spin)
	fields[key] = spin
	var reset := Ui.button(line, "↺", func(): spin.value = default_of(key))
	reset.custom_minimum_size = Vector2(30, 28)
	reset.tooltip_text = "Varsayılana dön"
	resets[key] = reset


func default_of(_key: String) -> int:
	return 0


func values() -> Dictionary:
	var result := {}
	for key in fields:
		result[key] = int(fields[key].value)
	return result


## Kayıtlı ayarlar bu panele yazılabilir mi? Boş metin geçerli demektir.
func problem(settings: Dictionary) -> String:
	for key in fields:
		if not Codec._integer(settings.get(key), int(fields[key].min_value), LARGEST):
			return "Geçersiz ayar  ·  " + key
	return ""


func write(settings: Dictionary) -> void:
	for key in fields:
		if settings.has(key):
			fields[key].value = settings[key]
