extends "res://tools/map_generator/settings_list.gd"

## Kutuların nasıl üretileceği: zorluk hazır ayarı, kutu ölçüleri, renk sırası ve çözüm araması.
const GAME_SETTINGS := preload("res://config/game_settings.tres")
const Difficulty := preload("res://tools/map_generator/difficulty.gd")
const SpecialPresets := preload("res://tools/map_generator/special_presets.gd")
## Kutudaki birim sınırları. Küçük kutular sütunları gereksiz uzatır.
const FEWEST := 15
const MOST := 50
## Başlangıç değerleri. Asıl zorluğu Difficulty.GOALS içindeki kazanma oranları belirler.
const PRESETS := {
	"Easy": {"slots": 4, "columns": 4, "visible": 3, "cover": 0, "shuffle": 0, "lookahead": 8, "traps": 80, "minimum": 2},
	"Normal": {"slots": 4, "columns": 4, "visible": 3, "cover": 0, "shuffle": 20, "lookahead": 12, "traps": 90, "minimum": 1},
	"Hard": {"slots": 3, "columns": 4, "visible": 3, "cover": 0, "shuffle": 30, "lookahead": 12, "traps": 90, "minimum": 1},
	"Extreme": {"slots": 3, "columns": 4, "visible": 2, "cover": 0, "shuffle": 60, "lookahead": 12, "traps": 100, "minimum": 1},
}
const MIX_PRESETS := {"Kapalı": [0, 8, 80], "Hafif": [20, 8, 80],
	"Dengeli": [45, 12, 60], "Yoğun": [75, 16, 80]}
const FIELDS := {
	"slots": ["Aktif kutu yeri", 4, "Aynı anda çalışabilecek kutu sayısı."],
	"parallel": ["Aynı anda yola çıkan", 3, "Her kutudan aynı anda kaynağa gidebilen birim sayısı. Dönenler sayılmaz."],
	"columns": ["Kutu sütunu", 4, "Alt bölümde yan yana duran kutu kuyruklarının sayısı."],
	"visible": ["Görünen sıra", 3, "Her sütunda öndeki kutu dahil kaç sıra gösterileceği."],
	"min_units": ["Kutudaki minimum birim", FEWEST, "Bir renk toplamda bundan azsa tek ve daha küçük bir kutu alır."],
	"units": ["Kutudaki azami birim", MOST, "Kutu miktarı minimum ve azami değerler arasında rastgele seçilir."],
	"traps": ["Tuzak kutu %", 80, "Ön sırada görünen ama o anda hedefi yetersiz olan kutuların payı. Artınca rastgele seçim slotları kilitler. Üretim, hedef kazanma oranına yaklaşmak için bu değeri kaydırır."],
	"layouts": ["Ölçülecek dizilim", 10, "Zorluğa en yakın dizilim için en fazla kaç farklı kutu dağılımının ölçüleceği."],
	"cover": ["Üst üste dizme %", 30, "Üretilen kutunun bir öncekiyle aynı sütuna eklenme olasılığı."],
	"shuffle": ["Renk karıştırma %", 20, "Uygun bir seçimde ilerideki farklı bir rengi öne alma olasılığı. Öncelik henüz açılmamış renklerde. 0 kapatır."],
	"lookahead": ["Öne alma (hamle)", 8, "Bir kutunun çözüm sırasındaki yerinden en fazla kaç hamle önce sunulabileceği."],
	"blocked_bias": ["Bekleyen kutu tercihi %", 80, "Öne alma sırasında önce hiç çalışamayan, sonra kısmen çalışabilen kutuları tercih etme olasılığı. 0 tüm uygun renklerden rastgele seçer."],
	"minimum": ["İstenen çözüm sayısı", 1, "Kaydetmeden önce bulunması gereken farklı jokersiz sütun sıraları."],
	"attempts": ["Arama denemesi", 24, "Yeterli çözüm bulunamazsa kaç denemeden sonra durulacağı."],
	"seed": ["Üretim tohumu", 0, "Aynı pozitif sayı ve aynı ayarlarla aynı dizilimi üretin. 0 rastgele seçer."],
}
var preset := OptionButton.new()
## Özel türlerin zorluğa göre doldurulması.
var special := CheckBox.new()
var special_box := VBoxContainer.new()
var special_mode := OptionButton.new()
var special_grid := GridContainer.new()
var special_kinds := {}
var special_note := Label.new()
var color_menu := MenuButton.new()
## Öncelik menüsünün gösterdiği palet. Bölüm belgesindeki dizinin kendisidir.
var palette := []
var priority_colors := []:
	set(value):
		priority_colors = value
		_color_caption()


func _init() -> void:
	add_theme_constant_override("separation", 9)
	Ui.label(self, "Zorluk", 18)
	for caption in Codec.DIFFICULTIES:
		preset.add_item(caption)
	preset.tooltip_text = "Kutu dağılımını ve hedef kazanma oranını değiştirir. Görselin çözünürlüğünü korur."
	preset.item_selected.connect(apply_preset)
	add_child(preset)
	_build_special()
	var group := Ui.fold(self, "Kutular ve birimler")
	Ui.label(group, "Çıkış aralığı · %d ms (oyun ayarı)" % GAME_SETTINGS.spawn_ms, 14)
	for key in ["slots", "parallel", "columns", "visible"]:
		add_field(group, key, FIELDS[key], 1)
	add_field(group, "min_units", FIELDS.min_units, FEWEST, MOST)
	add_field(group, "units", FIELDS.units, FEWEST, MOST)
	add_field(group, "traps", FIELDS.traps, 0, 100)
	add_field(group, "cover", FIELDS.cover, 0, 100)
	group = Ui.fold(self, "Renk sırası", true)
	var quick := MenuButton.new()
	quick.text = "Hazır ayar uygula ▾"
	quick.flat = false
	for caption in MIX_PRESETS:
		quick.get_popup().add_item(caption)
	quick.get_popup().index_pressed.connect(apply_mix)
	group.add_child(quick)
	color_menu.flat = false
	color_menu.get_popup().hide_on_checkable_item_selection = false
	color_menu.get_popup().index_pressed.connect(select_priority)
	color_menu.about_to_popup.connect(fill_colors)
	group.add_child(color_menu)
	_color_caption()
	add_field(group, "shuffle", FIELDS.shuffle, 0, 100)
	add_field(group, "lookahead", FIELDS.lookahead, 1)
	add_field(group, "blocked_bias", FIELDS.blocked_bias, 0, 100)
	group = Ui.fold(self, "Çözüm araması", true)
	add_field(group, "layouts", FIELDS.layouts, 1)
	add_field(group, "minimum", FIELDS.minimum, 1)
	add_field(group, "attempts", FIELDS.attempts, 1)
	add_field(group, "seed", FIELDS.seed, 0)
	apply_preset(1)


func _build_special() -> void:
	special.text = "Özel kutular dahil"
	special.tooltip_text = "Özel türlerin sayısını, yerini ve ayarlarını seçilen zorluğa göre belirler."
	special.toggled.connect(func(_on): _special_changed())
	add_child(special)
	add_child(special_box)
	for caption in ["Türler · otomatik", "Türler · elle seç"]:
		special_mode.add_item(caption)
	special_mode.item_selected.connect(func(_index): _special_changed())
	special_box.add_child(special_mode)
	special_grid.columns = 2
	special_box.add_child(special_grid)
	for kind in SpecialPresets.KINDS:
		var box := CheckBox.new()
		box.text = SpecialPresets.KINDS[kind]
		box.add_theme_font_size_override("font_size", 13)
		box.toggled.connect(func(_on): _special_changed())
		special_grid.add_child(box)
		special_kinds[kind] = box
	special_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	special_note.add_theme_font_size_override("font_size", 13)
	special_box.add_child(special_note)
	_show_special()


func _special_changed() -> void:
	_show_special()
	changed.emit()


func _show_special() -> void:
	special_box.visible = special.button_pressed
	special_grid.visible = special_mode.selected == 1
	var lead := "%s için %d tür seçilir." % [preset.text, SpecialPresets.AUTO[preset.text][0]] if special_mode.selected == 0 \
		else "İşaretli türler %s zorluğuna göre dağıtılır." % preset.text
	special_note.text = lead + " Elle yerleştirdiğin veya yüzde verdiğin türler olduğu gibi kalır."


## Elle seçilen türler. Otomatik seçimde boştur.
func chosen_kinds() -> Array:
	return [] if special_mode.selected == 0 else special_kinds.keys().filter(func(kind): return special_kinds[kind].button_pressed)


## Çalışma dosyasına yazılan seçim.
func special_choice() -> Dictionary:
	return {"on": special.button_pressed, "manual": special_mode.selected == 1,
		"kinds": special_kinds.keys().filter(func(kind): return special_kinds[kind].button_pressed)}


## Eski kayıtlarda seçim yoktur, kapalı açılır.
func write_special(value: Variant) -> void:
	var choice: Dictionary = value if value is Dictionary else {}
	special.set_pressed_no_signal(choice.get("on") == true)
	special_mode.select(1 if choice.get("manual") == true else 0)
	var kinds: Array = choice.kinds if choice.get("kinds") is Array else []
	for kind in special_kinds:
		special_kinds[kind].set_pressed_no_signal(kind in kinds)
	_show_special()


func default_of(key: String) -> int:
	return PRESETS[preset.text].get(key, FIELDS[key][1])


## Üretimin yaklaşacağı kazanma oranları.
func goal() -> Array:
	return Difficulty.GOALS[preset.text]


func apply_preset(index: int) -> void:
	preset.select(index)
	_show_special()
	for key in fields:
		if PRESETS[preset.text].has(key) or key in ["min_units", "units"]:
			fields[key].value = default_of(key)
		resets[key].tooltip_text = "Varsayılana dön  ·  %d" % default_of(key)


func apply_mix(index: int) -> void:
	var mix: Array = MIX_PRESETS.values()[index]
	fields.shuffle.value = mix[0]
	fields.lookahead.value = mix[1]
	fields.blocked_bias.value = mix[2]


## Eski kayıtlarda bulunmayan alanları tamamlar, ardından sınırları denetler.
func problem(settings: Dictionary) -> String:
	settings.merge({"shuffle": 0, "lookahead": 8, "blocked_bias": 80, "traps": 80, "layouts": 10})
	_limit_units(settings)
	return super(settings)


# Sınırlardan önce kaydedilen çalışmalar da yeni aralıkta üretilir.
func _limit_units(settings: Dictionary) -> void:
	if Codec._integer(settings.get("units"), 1, LARGEST):
		settings.merge({"min_units": ceili(settings.units * 0.5)})
		settings.units = clampi(settings.units, FEWEST, MOST)
	if Codec._integer(settings.get("min_units"), 1, LARGEST):
		settings.min_units = clampi(settings.min_units, FEWEST, MOST)


## Kayıttaki öncelikli renkler. Geçersizse null döner. `priority_color` eski tek renkli biçimdir.
func read_priority(settings: Dictionary, count: int) -> Variant:
	var selected: Variant = settings.get("priority_colors", [])
	var legacy: Variant = settings.get("priority_color", 0)
	if not selected is Array or not Codec._integer(legacy, 0, count):
		return null
	var result := []
	if not settings.has("priority_colors") and legacy > 0:
		result.append(int(legacy) - 1)
	for color in selected:
		if not Codec._integer(color, 0, count - 1) or int(color) in result:
			return null
		result.append(int(color))
	return result


## Yayımlanmış bölümün ayarları. Bölümün kendi alanları kayıtlı ayarlardan önce gelir.
func load_document(doc: Dictionary) -> void:
	preset.select(int(doc.get("difficulty", 0)))
	priority_colors = []
	write_special(null)
	var settings := {"shuffle": 0, "lookahead": 8, "blocked_bias": 80}
	if doc.get("settings") is Dictionary:
		for key in FIELDS:
			if doc.settings.get(key) is float:
				settings[key] = doc.settings[key]
		_limit_units(settings)
	settings.merge({"slots": doc.slots, "parallel": doc.parallel, "visible": doc.visible,
		"columns": doc.columns.size()}, true)
	write(settings)


func _color_caption() -> void:
	var caption := "Otomatik"
	if not priority_colors.is_empty():
		caption = "%d renk seçili" % priority_colors.size()
		if priority_colors.size() == palette.size():
			caption = "Tüm renkler"
		elif priority_colors.size() == 1:
			caption = "Renk %d" % (priority_colors[0] + 1)
	color_menu.text = "Öncelik · " + caption + " ▾"


func fill_colors() -> void:
	var popup := color_menu.get_popup()
	popup.clear()
	popup.add_item("Otomatik")
	popup.add_item("Tüm renkler")
	popup.set_item_disabled(1, palette.is_empty())
	for i in palette.size():
		popup.add_icon_check_item(Ui.swatch(Color(palette[i]), 18), "%d   #%s" % [i + 1, palette[i]])
		popup.set_item_checked(i + 2, i in priority_colors)


func select_priority(index: int) -> void:
	if index < 2:
		priority_colors = [] if index == 0 else range(palette.size())
	else:
		var color := index - 2
		if color in priority_colors:
			priority_colors.erase(color)
		else:
			priority_colors.append(color)
		color_menu.get_popup().set_item_checked(index, color in priority_colors)
		_color_caption()
	changed.emit()
