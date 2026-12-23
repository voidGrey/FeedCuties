extends ColorRect

## Uzun işleri arka planda yürütür. Çalışırken pencereyi örter, günlüğü ve ilerlemeyi gösterir.
signal finished(result: Variant, stopped: bool)

const Ui := preload("res://tools/map_generator/ui.gd")
const Generator := preload("res://tools/map_generator/generator.gd")
var busy := false
## Sıradaki işin üreticisi. İş bitince yenisiyle değişir.
var generator := Generator.new()
var _worker := Thread.new()
var _started := 0
var _stage := ""
var _last_report := -1
var _meter := ProgressBar.new()
var _activity := Label.new()
var _journal := RichTextLabel.new()
var _cancel: Button


func _init() -> void:
	color = Color("090f1acc")
	hide()
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := Ui.card(center, 490)
	Ui.label(content, "İşlem günlüğü", 18)
	content.add_child(_activity)
	content.add_child(_meter)
	_meter.add_theme_stylebox_override("fill", Ui.surface(Ui.ACCENT, 0))
	_meter.add_theme_stylebox_override("background", Ui.surface("101721", 0))
	_journal.custom_minimum_size.y = 128
	_journal.scroll_following = true
	_journal.add_theme_color_override("default_color", Color("acbfd7"))
	content.add_child(_journal)
	_cancel = Ui.button(content, "İptal et", func():
		generator.cancel()
		_cancel.disabled = true
		_cancel.text = "Durduruluyor…")


func start(caption: String, work: Callable) -> bool:
	busy = true
	_started = Time.get_ticks_msec()
	_cancel.disabled = false
	_cancel.text = "İptal et"
	_stage = ""
	_journal.clear()
	show()
	generator.progress.connect(_progress, CONNECT_DEFERRED)
	_progress(caption, 0, 0)
	if _worker.start(work) != OK:
		_reset()
		return false
	return true


func _reset() -> void:
	busy = false
	hide()
	generator = Generator.new()


func _process(_delta: float) -> void:
	if not busy:
		return
	_activity.text = "%s    ·    %.1f sn" % [_stage, _seconds()]
	if _worker.is_started() and not _worker.is_alive():
		var result: Variant = _worker.wait_to_finish()
		var stopped := generator.cancelled()
		_reset()
		finished.emit(result, stopped)


func _exit_tree() -> void:
	if _worker.is_started():
		generator.cancel()
		_worker.wait_to_finish()


func _seconds() -> float:
	return (Time.get_ticks_msec() - _started) / 1000.0


func _progress(caption: String, done: int, total: int) -> void:
	if not busy:
		return
	var report := int(10.0 * done / total) if total > 0 else 0
	if _stage.get_slice("   •", 0) != caption or report > _last_report:
		var details := "  ·  %d / %d" % [done, total] if total > 0 else ""
		_journal.append_text("%.1f sn    %s%s\n" % [_seconds(), caption, details])
		_last_report = report
	_stage = caption
	_meter.indeterminate = total <= 0
	if total > 0:
		_stage += "   •   %d / %d" % [done, total]
		_meter.value = 100.0 * done / total
