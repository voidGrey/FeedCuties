extends ColorRect
## Şans makinesinin pencereleri: seçimler, tur sonu sandığı, makinedeki resimler ve birleşim defteri.

## Seçim penceresinde seçilen sıra.
signal chosen(index: int)
signal closed

const Motion := preload("res://src/motion.gd")
const Art := preload("res://src/luck_art.gd")
const Items := preload("res://src/core/luck/luck_items.gd")
const Looks := preload("res://src/looks.gd")
const Bee := preload("res://src/bee.gd")
const HEADERS := {
	"upgrade": ["Seviye %d!", "Makinen güçleniyor! Birini seç, hep sende kalsın."],
	"picture": ["Yeni resim seç", "Makineye 2 tane eklenir. Sandık açılana kadar gelebilir."],
	"part": ["Makineye parça tak", "Sandık açılana kadar makinede kalır."],
}
const TABLES := {"upgrade": Items.UPGRADES, "picture": Items.PICTURES, "part": Items.PARTS}
const COLORS := {"upgrade": Color("8364ce"), "picture": Color("5fc75f"), "part": Color("ffb43e")}
const NOTE := Color("8a6b78")

var _can_close := true
## Anlatımın sıradaki sayfaları. Kapatma düğmesi bitene kadar sayfa çevirir.
var _pages: Array[Callable] = []
@onready var _card: Control = $Center/Card
@onready var _title: Label = $Center/Card/Rows/Title
@onready var _text: Label = $Center/Card/Rows/Text
@onready var _scroll: ScrollContainer = $Center/Card/Rows/Scroll
@onready var _list: VBoxContainer = $Center/Card/Rows/Scroll/List
@onready var _close: Button = $Center/Card/Rows/Close


func _ready() -> void:
	_close.pressed.connect(_on_close)
	Motion.bind_presses(self)


func _process(delta: float) -> void:
	if $Glow.visible:
		$Glow.rotation += delta * 0.35


## Geri tuşunda da çağrılır. Seçim bekleyen pencere kapanmaz.
func close() -> void:
	if visible and _can_close:
		hide()
		closed.emit()


func _on_close() -> void:
	if _pages.is_empty():
		close()
	else:
		Feedback.play("select")
		var rest := _pages.slice(1)
		_pages[0].call()
		_pages = rest


## Makinenin üç sayfalık anlatımı. İlk açılışta kendiliğinden, sonra soru işaretiyle açılır.
func open_guide(state: Dictionary) -> void:
	_guide_page("Şans makinesi", "Kazandığın her bölümden sonra makineyi çevirirsin. Gelen resimler sana ödül verir:", _picture_rows(state) + [
		_info_row([Art.icon("shine")], "Altın resim", "Arkası parlayan resim 3 kat kazandırır. Altın joker resmi tek başına 2 joker verir", "")])
	_pages = [
		func(): _guide_page("Sandık ne zaman açılır?", "Her 5 bölümde bir ödül sandığı açılır.", [
			_info_row([Art.HONEY], "Kavanozu doldur", "Kazandığın bal kavanozda birikir. 5 bölüm bitmeden doldurmaya çalış", ""),
			_info_row([Art.icon("chest")], "Sandığı aç", "Kavanoz dolduysa büyük, dolmadıysa küçük ödül çıkar", ""),
			_info_row([Art.icon("windmill")], "Yeniden başla", "Sandıktan sonra kavanoz boşalır, eklediğin resimler ve parçalar gider", ""),
			_info_row([Art.icon("pocket")], "Bunlar sende kalır", "Seviyen, geliştirmelerin, jokerlerin, gold'un ve süslerin", "")]),
		func():
			_guide_page("Makineni güçlendir", "Seçimlerin makineyi daha kazançlı yapar.", [
				_info_row([Art.icon("cookie")], "Resim ekle", "Çevirişlerin bitince yeni bir resim seçersin", ""),
				_info_row([Art.icon("gear")], "Parça tak", "Bazı bölümlerden sonra makineye özel güç veren bir parça seçersin", ""),
				_info_row([Art.icon("window")], "Seviye atla", "Bölüm kazandıkça XP alırsın. Her seviyede hep sende kalacak bir geliştirme seçersin", ""),
				_info_row([preload("res://art/luck/bag.svg")], "Makinem", "Makinedeki resimleri ve ne işe yaradıklarını gösterir", ""),
				_info_row([preload("res://art/luck/book.svg")], "Üçlüler", "Birlikte gelince ek ödül veren 3 resmi gösterir. Bulana kadar gizlidir", "")])
			_close.text = "Anladım"]


func _guide_page(title: String, text: String, rows: Array) -> void:
	_clear(title, text)
	_close.text = "Sonraki"
	for row in rows:
		_list.add_child(row)
	_present()


func open_choice(kind: String, state: Dictionary) -> void:
	_clear(HEADERS[kind][0] % (state.level - state.ups + 1) if kind == "upgrade" else HEADERS[kind][0], HEADERS[kind][1])
	_can_close = false
	_close.hide()
	$Glow.visible = kind == "upgrade"
	for i in state.options.size():
		var id: String = state.options[i]
		var item: Dictionary = TABLES[kind][id]
		var note := ""
		if kind == "picture":
			var held: int = state.bag.count(id)
			note = "Makinede %d tane var" % held if held else "Makinede henüz yok"
		elif kind == "upgrade" and item.most > 1:
			note = "%d / %d" % [state.upgrades.get(id, 0), item.most]
		var button := _choice_card(id, item, note, COLORS[kind])
		button.pressed.connect(_pick.bind(i, button))
		_list.add_child(button)
		_enter(button, i)
	_present()


func open_bag(state: Dictionary) -> void:
	_clear("Makinem", "Çevirince bu resimlerden 3 tanesi gelir. Çok olan daha sık gelir." if state.upgrades.get("window", 0) == 0 else "Çevirince bu resimlerden 4 tanesi gelir. Çok olan daha sık gelir.")
	for id in state.parts:
		_list.add_child(_info_row([Art.icon(id)], Items.PARTS[id].title, Items.PARTS[id].effect, "parça"))
	for row in _picture_rows(state):
		_list.add_child(row)
	for id in state.upgrades:
		_list.add_child(_info_row([Art.icon(id)], Items.UPGRADES[id].title, Items.UPGRADES[id].effect, "kalıcı"))
	_present()


func _picture_rows(state: Dictionary) -> Array:
	var rows := []
	var shown := {}
	for id in state.bag:
		if not shown.has(id):
			shown[id] = true
			var effect: String = Items.PICTURES[id].effect
			if id == "seed" and state.growth > 0:
				effect = "Şu an %d bal verir. Her gelişinde 2 bal büyür" % (1 + state.growth)
			rows.append(_info_row([Art.icon(id)], Items.PICTURES[id].title, effect, "×%d" % state.bag.count(id)))
	return rows


func open_book(state: Dictionary) -> void:
	_clear("Gizli üçlüler", "Bazı 3 resim birlikte gelirse ek ödül verir. Çevirdikçe keşfedersin. %d / %d bulundu." % [state.book.size(), Items.COMBOS.size()])
	for id in Items.COMBOS:
		var combo: Dictionary = Items.COMBOS[id]
		var found: bool = id in state.book
		var icons := []
		for i in combo.of.size():
			# İlk resim ipucu olarak hep görünür.
			icons.append(Art.icon(combo.of[i]) if found or i == 0 else Art.UNKNOWN)
		_list.add_child(_info_row(icons, combo.title if found else "???", combo_reward(combo) if found else "Henüz bulmadın", ""))
	_present()


## Tur sonu. Neyin sıfırlandığını ve neyin kaldığını da söyler.
func open_chest(chest: Dictionary) -> void:
	_clear("Kavanoz doldu!" if chest.full else "Kavanoz dolmadı", "%d / %d bal topladın. " % [chest.honey, chest.goal] + ("Büyük ödül senin!" if chest.full else "Bu da küçük ödülün."))
	$Glow.visible = chest.full
	var picture := Art.picture(preload("res://art/luck/chest.svg"), 104)
	picture.size_flags_horizontal = SIZE_SHRINK_CENTER
	picture.pivot_offset = Vector2(52, 104)
	_list.add_child(picture)
	var rewards := [_reward(Art.picture(Art.COIN, 38), "+%d gold" % chest.gold, "")]
	if not chest.look.is_empty():
		rewards.append(_reward(_look_picture(chest.look), Looks.ITEMS[Looks.kind_of(chest.look)][chest.look].title, "Mağazada satılmayan özel bir süs! Süsleme odasında takabilirsin."))
	if not chest.unlocked.is_empty():
		var part: bool = Items.PARTS.has(chest.unlocked)
		var item: Dictionary = (Items.PARTS if part else Items.PICTURES)[chest.unlocked]
		rewards.append(_reward(Art.picture(Art.icon(chest.unlocked), 38), "Yeni %s: %s" % ["parça" if part else "resim", item.title], "Bundan sonra seçeneklerde karşına çıkabilir."))
	for row in rewards:
		row.modulate.a = 0.0
		_list.add_child(row)
	var rest := Art.label("Kavanoz boşaldı, makine ilk haline döndü. Şimdi başka resimlerle yeniden kur! Seviyen, geliştirmelerin, jokerlerin ve gold'un sende kaldı.", 14, true)
	rest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rest.add_theme_color_override("font_color", NOTE)
	rest.custom_minimum_size.x = 260
	_list.add_child(rest)
	_close.text = "Devam et"
	_present()
	_open_lid(picture, rewards)


static func combo_reward(combo: Dictionary) -> String:
	if combo.has("joker"):
		return "+1 %s jokeri" % Items.Jokers.TITLES[combo.joker]
	return "+%d bal" % combo.honey if combo.has("honey") else "+%d gold" % combo.gold


func _open_lid(picture: TextureRect, rewards: Array) -> void:
	_can_close = false
	_close.disabled = true
	var tween := picture.create_tween()
	for i in 3:
		tween.tween_property(picture, "rotation", 0.09 + i * 0.03, 0.07)
		tween.tween_property(picture, "rotation", -0.09 - i * 0.03, 0.07)
	tween.tween_property(picture, "rotation", 0.0, 0.05)
	tween.tween_property(picture, "scale", Vector2(1.18, 0.8), 0.1)
	tween.tween_callback(func():
		picture.texture = preload("res://art/luck/chest_open.svg")
		Feedback.play("chest")
		Feedback.vibrate(90))
	tween.tween_property(picture, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for row in rewards:
		tween.tween_callback(func():
			row.modulate.a = 1.0
			row.pivot_offset = row.size / 2
			Feedback.play("coin")
			row.create_tween().tween_property(row, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
		tween.tween_interval(0.3)
	tween.tween_callback(func():
		_can_close = true
		_close.disabled = false)


func _pick(index: int, button: Button) -> void:
	for other in _list.get_children():
		if other is Button:
			other.disabled = true
			if other != button:
				other.create_tween().tween_property(other, "modulate:a", 0.25, 0.15)
	Feedback.play("select")
	button.pivot_offset = button.size / 2
	var tween := button.create_tween()
	tween.tween_property(button, "scale", Vector2.ONE * 1.05, 0.12).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(0.12)
	tween.tween_callback(func():
		hide()
		chosen.emit(index))


func _clear(title: String, text: String) -> void:
	_title.text = title
	_text.text = text
	_close.text = "Tamam"
	_close.show()
	_close.disabled = false
	_can_close = true
	_pages = []
	$Glow.hide()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()


# Liste ekrana sığmıyorsa kaydırılır, sığıyorsa pencere içeriği kadar olur.
func _present() -> void:
	show()
	Motion.fade_in(self)
	Motion.bind_presses(_list)
	_scroll.scroll_vertical = 0
	_fit()
	Motion.pop(_card)
	await get_tree().process_frame
	_fit()


func _fit() -> void:
	var rest := _title.get_combined_minimum_size().y + _text.get_combined_minimum_size().y + (60.0 if _close.visible else 0.0) + 84.0
	var needed := _list.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = minf(needed, size.y - rest)
	# Büyüyen kart ve gölgeler kenarda kesilmesin.
	_scroll.clip_contents = needed > size.y - rest


func _enter(item: Control, order: int) -> void:
	item.modulate.a = 0.0
	var tween := item.create_tween()
	tween.tween_interval(0.08 + order * 0.07)
	tween.tween_property(item, "modulate:a", 1.0, 0.16)


func _choice_card(id: String, item: Dictionary, note: String, color: Color) -> Button:
	var button := Button.new()
	button.name = id
	button.theme_type_variation = &"TileButton"
	button.custom_minimum_size = Vector2(0, 100)
	button.mouse_filter = MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -12
	row.offset_top = 6
	row.offset_bottom = -10
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	button.add_child(row)
	var plate := Panel.new()
	plate.custom_minimum_size = Vector2(62, 62)
	plate.size_flags_vertical = SIZE_SHRINK_CENTER
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = color.lerp(Color.WHITE, 0.62)
	box.set_corner_radius_all(18)
	plate.add_theme_stylebox_override("panel", box)
	var icon := Art.picture(Art.icon(id), 50)
	icon.position = Vector2(6, 6)
	icon.size = Vector2(50, 50)
	plate.add_child(icon)
	row.add_child(plate)
	row.add_child(_texts(item.title, item.effect, note))
	return button


func _info_row(icons: Array, title: String, effect: String, badge: String) -> PanelContainer:
	var panel := PanelContainer.new()
	# Yakalayan bir satır tekerleği geçirir ama parmakla kaydırmayı durdurur.
	panel.mouse_filter = MOUSE_FILTER_PASS
	var box := StyleBoxFlat.new()
	box.bg_color = Color("fff4e4")
	box.set_corner_radius_all(16)
	box.content_margin_left = 10
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10 if icons.size() == 1 else 2)
	panel.add_child(row)
	for texture in icons:
		row.add_child(Art.picture(texture, 42 if icons.size() == 1 else 34))
	if icons.size() > 1:
		var space := Control.new()
		space.custom_minimum_size.x = 6
		space.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(space)
	row.add_child(_texts(title, effect, ""))
	if not badge.is_empty():
		var label := Art.label(badge, 15)
		label.add_theme_color_override("font_color", NOTE)
		row.add_child(label)
	return panel


func _texts(title: String, effect: String, note: String) -> VBoxContainer:
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", -5)
	texts.add_child(Art.label(title, 18))
	var details := Art.label(effect, 14)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_constant_override("line_spacing", -5)
	texts.add_child(details)
	if not note.is_empty():
		var small := Art.label(note, 13)
		small.add_theme_color_override("font_color", NOTE)
		texts.add_child(small)
	return texts


func _reward(picture: Control, title: String, effect: String) -> PanelContainer:
	var panel := _info_row([], title, effect, "")
	panel.get_child(0).add_child(picture)
	panel.get_child(0).move_child(picture, 0)
	panel.get_child(0).add_theme_constant_override("separation", 10)
	if effect.is_empty():
		panel.get_child(0).get_child(1).get_child(1).hide()
	return panel


func _look_picture(id: String) -> Control:
	var kind := Looks.kind_of(id)
	var item: Dictionary = Looks.ITEMS[kind][id]
	if kind != "unit" and kind != "hat":
		var picture := Art.picture(item.art, 48)
		if item.has("top"):
			var top := Art.picture(item.top, 48)
			picture.self_modulate = Color("6fc3ee")
			top.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			picture.add_child(top)
		if kind == "party":
			picture.self_modulate = Art.HONEY_COLOR
		return picture
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(48, 48)
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	var bee := Bee.new()
	bee.dress(item if kind == "unit" else Looks.ITEMS.unit.bee, item if kind == "hat" else Looks.ITEMS.hat.no_hat)
	bee.scale = Vector2.ONE * 2
	bee.position = Vector2(24, 28)
	bee.pose(Vector2.ZERO, 0, Color.TRANSPARENT)
	holder.add_child(bee)
	return holder
