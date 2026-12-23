extends "res://tools/map_generator/settings_list.gd"

## Görselin mozaiğe nasıl çevrileceği: ızgara, renkler, tonlar ve arka plan.
signal suggest_requested
signal tone_applied(caption: String)

const Generator := preload("res://tools/map_generator/generator.gd")
const TONE_KEYS := ["saturation", "contrast", "brightness", "warmth", "shadows", "highlights"]
const TONES := [
	["Canlı çizim", Generator.Sampling.DOMINANT, {"saturation": 105, "contrast": 105}],
	["Pastel", Generator.Sampling.LANCZOS, {"saturation": 125, "contrast": 110}],
	["Nötr", Generator.Sampling.LANCZOS, {}],
	["Belirgin kontur", Generator.Sampling.OUTLINE, {"contrast": 108, "shadows": -12}],
	["Yumuşak boya", Generator.Sampling.BOX, {"saturation": 118, "shadows": 18}],
	["Piksel çizim", Generator.Sampling.POINT, {"contrast": 110, "saturation": 112}],
	["Sıcak ışık", Generator.Sampling.DOMINANT, {"warmth": 32, "brightness": 6, "highlights": 10}],
	["Buz mavisi", Generator.Sampling.OUTLINE, {"warmth": -36, "shadows": 12}],
	["Mat baskı", Generator.Sampling.TRILINEAR, {"saturation": 90, "contrast": 115, "highlights": -18}],
]
const COLORS := {
	"Dengeli": [10, 15], "Az renk": [6, 23], "İnce tonlar": [20, 6],
	"Panda · 4 renk": [4, 6],
}
const PANDA := 3
const BACKGROUNDS := {
	"Düz zemin": [true, true, 58, 55, 45, 0],
	"Hafif gölge": [true, true, 78, 42, 55, 1],
	"Hassas kenar": [true, true, 20, 70, 25, 1],
	"Orijinal kadraj": [false, false, 0, 55, 45, 0],
}
const FIELDS := {
	"side": ["Uzun kenar", 40, "Kenar boşluğu dahil hücre sayısı. Kısa kenar görselin oranına göre hesaplanır."],
	"colors": ["En fazla renk", 10, "Görselden çıkarılacak farklı kaynak rengi sayısının üst sınırı."],
	"merge": ["Ton birleştirme %", 15, "Artırınca birbirine yakın tonlar tek renge dönüşür. 0 en ince farkları korur."],
	"saturation": ["Doygunluk %", 100, "0 gri tonlar, 100 özgün renkler. Artırınca renkler canlanır."],
	"contrast": ["Kontrast %", 100, "100 özgün kontrast. Artırınca koyu çizgiler ve açık alanlar belirginleşir."],
	"brightness": ["Parlaklık", 0, "Tüm renkleri açar veya koyulaştırır."],
	"warmth": ["Sıcaklık", 0, "Pozitif değerler kırmızıyı, negatif değerler maviyi güçlendirir."],
	"shadows": ["Gölgeler", 0, "Koyu tonları açar veya derinleştirir."],
	"highlights": ["Açık tonlar", 0, "Aydınlık bölgeleri açar veya kısar."],
	"tolerance": ["Zemin toleransı", 58, "Zemin renginden izin verilen kanal farkı (0–255). Gölge kalıyorsa artırın."],
	"border": ["Kenar benzerliği %", 55, "Kenarın en az bu kadarı aynı renkteyse arka plan temizlenir. Düşük değer daha agresiftir."],
	"alpha": ["Opaklık eşiği %", 45, "Bu değerin altında kalan yarı saydam pikseller boş hücre olur."],
	"padding": ["Kenar boşluğu", 0, "Şeklin her tarafında bırakılacak boş hücre sayısı."],
}
var color_mode := OptionButton.new()
var background_mode := OptionButton.new()
var sampling := OptionButton.new()
var cutout := CheckBox.new()
var trim := CheckBox.new()


func _init() -> void:
	add_theme_constant_override("separation", 9)
	var size_group := Ui.fold(self, "Izgara ve renk sayısı")
	_choices(size_group, color_mode, COLORS, choose_colors)
	add_field(size_group, "side", FIELDS.side, 1)
	add_field(size_group, "colors", FIELDS.colors, 1)
	add_field(size_group, "merge", FIELDS["merge"], 0, 100)
	var tone_group := Ui.fold(self, "Renk tonu")
	var tone_row := Ui.row(tone_group, 6)
	Ui.button(tone_row, "Otomatik öner", suggest_requested.emit)
	var tones := MenuButton.new()
	tones.text = "Ön ayarlar ▾"
	tones.flat = false
	for tone in TONES:
		tones.get_popup().add_item(tone[0])
	tones.get_popup().index_pressed.connect(apply_tone)
	tone_row.add_child(tones)
	sampling.tooltip_text = "Lanczos ve trilinear yumuşatır. Point bir piksel seçer. Kutu ortalaması alanı, baskın renk en sık tonu, kontur ise koyu çizgileri öne çıkarır."
	for method in ["Lanczos", "Point", "Baskın renk", "Kutu ortalaması", "Trilinear", "Kontur"]:
		sampling.add_item("Örnekleme · " + method)
	sampling.item_selected.connect(func(_index): changed.emit())
	tone_group.add_child(sampling)
	for key in TONE_KEYS:
		add_field(tone_group, key, FIELDS[key], FIELDS[key][1] - 100, FIELDS[key][1] + 100)
	var back_group := Ui.fold(self, "Arka plan", true)
	_choices(back_group, background_mode, BACKGROUNDS, choose_background)
	cutout.text = "Arka planı otomatik ayır"
	cutout.tooltip_text = "Kenardan bağlı düz zemini siler. Saydam görsellerde işlem atlanır."
	trim.text = "Dış boşlukları kırp"
	trim.tooltip_text = "Saydam kenarları kaldırır ve şekli ızgaraya sığdırır."
	for box in [cutout, trim]:
		box.button_pressed = true
		box.toggled.connect(func(_on): changed.emit())
		back_group.add_child(box)
	add_field(back_group, "tolerance", FIELDS.tolerance, 0, 255)
	add_field(back_group, "border", FIELDS.border, 0, 100)
	add_field(back_group, "alpha", FIELDS.alpha, 0, 100)
	add_field(back_group, "padding", FIELDS.padding, 0)


func _choices(parent: Control, menu: OptionButton, names: Dictionary, callback: Callable) -> void:
	for caption in names:
		menu.add_item(caption)
	menu.item_selected.connect(callback)
	parent.add_child(menu)


func default_of(key: String) -> int:
	return FIELDS[key][1]


func apply_tone(index: int) -> void:
	var tone: Array = TONES[index]
	sampling.select(tone[1])
	for key in TONE_KEYS:
		fields[key].value = tone[2].get(key, FIELDS[key][1])
	changed.emit()
	tone_applied.emit(tone[0])


func choose_colors(index: int) -> void:
	var preset: Array = COLORS.values()[index]
	fields.colors.value = preset[0]
	fields["merge"].value = preset[1]
	for key in ["colors", "merge"]:
		fields[key].editable = index != PANDA
		resets[key].disabled = index == PANDA
	changed.emit()


func choose_background(index: int) -> void:
	var preset: Array = BACKGROUNDS.values()[index]
	cutout.button_pressed = preset[0]
	trim.button_pressed = preset[1]
	fields.tolerance.value = preset[2]
	fields.border.value = preset[3]
	fields.alpha.value = preset[4]
	fields.padding.value = preset[5]


func options() -> Dictionary:
	var result := {"panda": color_mode.selected == PANDA, "trim": trim.button_pressed,
		"cutout": cutout.button_pressed, "sampling": sampling.selected}
	result.merge(values())
	return result


## Eski kayıtlarda bulunmayan ton ayarlarını nötr değerleriyle tamamlar.
func problem(settings: Dictionary) -> String:
	var issue := tone_problem(settings)
	return super(settings) if issue.is_empty() else issue


func tone_problem(settings: Dictionary) -> String:
	settings.merge({"sampling": Generator.Sampling.LANCZOS})
	for key in TONE_KEYS:
		settings.merge({key: FIELDS[key][1]})
		if not Codec._integer(settings[key], int(fields[key].min_value), int(fields[key].max_value)):
			return "Geçersiz ayar  ·  " + key
	if not Codec._integer(settings.sampling, 0, sampling.item_count - 1):
		return "Geçersiz örnekleme yöntemi."
	return ""


func write(settings: Dictionary) -> void:
	sampling.select(int(settings.get("sampling", Generator.Sampling.LANCZOS)))
	cutout.button_pressed = settings.get("cutout", true) == true
	trim.button_pressed = settings.get("trim", true) == true
	super(settings)


## Çalışma dosyasındaki hazır seçimler. Panda seçimi renk alanlarını da kilitler.
func select_modes(colors: int, background: int) -> void:
	color_mode.select(colors)
	choose_colors(colors)
	background_mode.select(background)


func reset_tones() -> void:
	sampling.select(Generator.Sampling.LANCZOS)
	for key in TONE_KEYS:
		fields[key].value = FIELDS[key][1]
