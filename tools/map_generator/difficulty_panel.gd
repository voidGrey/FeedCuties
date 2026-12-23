extends VBoxContainer

## Doğrulanan bölümün ölçülen zorluğunu seçilen zorluğun hedefiyle yan yana gösterir.
const Ui := preload("res://tools/map_generator/ui.gd")
const Difficulty := preload("res://tools/map_generator/difficulty.gd")
const GOOD := Color("83e9cc")
const WARN := Color("ffc857")
const QUIET := Color("8fa3bd")
var _verdict: Label
var _rows := []
var _details: Label


func _init() -> void:
	add_theme_constant_override("separation", 6)
	Ui.label(self, "Zorluk ölçümü", 18)
	_verdict = _line(14)
	for caption in ["Rastgele oyuncu", "Dikkatli oyuncu"]:
		var row := Ui.row(self, 8)
		var name_label := Ui.label(row, caption, 14)
		name_label.custom_minimum_size.x = 118
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 12
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", Ui.surface("101721", 0))
		row.add_child(bar)
		var value := Ui.label(row, "", 14)
		value.custom_minimum_size.x = 150
		_rows.append([row, bar, value])
	_rows[0][0].tooltip_text = "Seçilebilir kutulardan birini kura ile alır. Kazanma oranı yüksekse bölüm düşünmeden geçilir."
	_rows[1][0].tooltip_text = "Hedefleri en çok açılmış kutuyu seçer ama ilerisini hesaplamaz."
	_details = _line(13)
	clear()


func _line(font_size: int) -> Label:
	var label := Ui.label(self, "", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func clear() -> void:
	_say("Ölçüm için kutuları üretin veya sırayı doğrulayın.", QUIET)
	for row in _rows:
		row[0].hide()
	_details.hide()


func present(doc: Dictionary, target: String) -> void:
	var measured: Dictionary = doc.get("measured", {})
	if measured.is_empty():
		clear()
		return
	var goal: Array = Difficulty.GOALS[target]
	var values := [measured.random, measured.careful]
	for i in 2:
		var low: int = goal[i * 2]
		var high: int = goal[i * 2 + 1]
		var inside: bool = values[i] >= low and values[i] <= high
		var tint := GOOD if inside else WARN
		_rows[i][0].show()
		_rows[i][1].value = values[i]
		_rows[i][1].add_theme_stylebox_override("fill", Ui.surface(tint.to_html(false), 0))
		_rows[i][2].text = "%%%d  ·  hedef %d–%d" % [values[i], low, high]
		_rows[i][2].add_theme_color_override("font_color", tint)
	if Difficulty.miss(measured, goal) == 0:
		_say("%s hedefini tutuyor." % target, GOOD)
	elif Difficulty.too_easy(measured):
		_say("Fazla kolay. Rastgele seçimle geçiliyor. Tuzak kutu payını artırın, slotu azaltın veya daha çok renk kullanın.", WARN)
	else:
		_say("%s seçili, ölçüm %s düzeyine yakın." % [target, Difficulty.rating(measured)], WARN)
	var boxes := 0
	for column in doc.columns:
		boxes += column.size()
	_details.text = "Tahmini süre %s  ·  %d kutu  ·  her oyuncu %d oyun oynadı" % [duration(measured.seconds), boxes, measured.plays]
	_details.tooltip_text = "Süre, boşalan slot bir saniye içinde doldurulursa ve hız paketi kullanılmazsa geçerlidir."
	_details.mouse_filter = Control.MOUSE_FILTER_PASS
	_details.show()


func _say(text: String, tint: Color) -> void:
	_verdict.text = text
	_verdict.add_theme_color_override("font_color", tint)


static func duration(total: int) -> String:
	return "%d sn" % total if total < 60 else "%d dk %02d sn" % [total / 60, total % 60]
