extends Control
## Şans makinesi ekranı. Sonuçlar cüzdanda kesinleşip kaydedilir, bu ekran onları canlandırır.

## Makine ekranı kapandı. `finished` yapılacak iş kalmadığını bildirir.
signal closed(finished: bool)

const State := preload("res://src/core/luck/luck_state.gd")
const Items := preload("res://src/core/luck/luck_items.gd")
const Jokers := preload("res://src/core/jokers.gd")
const Looks := preload("res://src/looks.gd")
const Motion := preload("res://src/motion.gd")
const Art := preload("res://src/luck_art.gd")
const Cabinet := preload("res://src/luck_cabinet.gd")
const CONFETTI := preload("res://art/looks/party/confetti.svg")
const DROP := preload("res://art/looks/party/drop.svg")
const PARTY := [Color("ff6f91"), Color("ffcf34"), Color("59c8f0"), Color("7cc95f"), Color("8364ce")]
const HONEYS := [Color("ffb52e"), Color("ffd152"), Color("ff9f1c")]
## Kavanozun iç bölgesi, kendi 80×90 çiziminde.
const JAR_INSIDE := Rect2(8, 24, 64, 60)

var account: Node
var _busy := false
## Ekranda görünen değerler. Ödül uçarken kayıttaki değerin gerisinde kalır.
var _honey := 0.0
var _gold := 0.0
var _goal := 1
var _step := 0
var _shown_parts := []
var _wave := 0.0
var _joker_icons := {}
@onready var _cabinet: Cabinet = %Cabinet
@onready var _popup := %Popup


func _ready() -> void:
	%Back.pressed.connect(leave)
	%Go.pressed.connect(_go)
	%Help.pressed.connect(func(): _open_page("open_guide"))
	%Bag.pressed.connect(func(): _open_page("open_bag"))
	%Book.pressed.connect(func(): _open_page("open_book"))
	_cabinet.pulled.connect(_on_lever)
	_popup.chosen.connect(_on_chosen)
	%Stage.resized.connect(_place_cabinet)
	%JarFill.draw.connect(_draw_honey)
	%Steps.draw.connect(_draw_steps)
	for kind in Jokers.KINDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var icon := Art.picture(Art.icon(kind), 32)
		icon.tooltip_text = Jokers.TITLES[kind]
		row.add_child(icon)
		row.add_child(Art.label("0", 16))
		%Jokers.add_child(row)
		_joker_icons[kind] = row
	Motion.bind_presses(self)


## `gained` az önce kazanılan bölümün XP'sidir. Çubuk o kadar geriden başlayıp dolar.
func open(wallet: Node, gained := 0) -> void:
	account = wallet
	var floor_item := Looks.worn(account.looks, "floor")
	%Wood.texture = floor_item.art
	for label: Label in [%Title, %XpText, %Say]:
		Looks.tint_text(label, floor_item)
	_busy = false
	_popup.hide()
	_show_state()
	show()
	_place_cabinet()
	Motion.fade_in(self)
	if not account.luck.guide:
		_popup.open_guide(account.luck)
		await _popup.closed
		account.see_guide()
	if gained > 0:
		await _fill_xp(gained)
	_advance()


## Çevirme sürerken çıkılmaz. Kalan haklar ve seçimler kayıtta bekler.
func leave() -> void:
	if _busy:
		return
	if _popup.visible:
		_popup.close()
		if _popup.visible:
			# Seçim kayıtlı kaldığı için ekrandan çıkılabilir.
			_popup.hide()
			_finish()
		return
	_finish()


func _finish() -> void:
	hide()
	closed.emit(State.next(account.luck).is_empty())


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_place_cabinet()


func _place_cabinet() -> void:
	var area: Vector2 = %Stage.size
	var fit := minf(area.x / Cabinet.FRAME.x, area.y / Cabinet.FRAME.y)
	_cabinet.scale = Vector2.ONE * fit
	_cabinet.position = (area - Cabinet.FRAME * fit) / 2 + Vector2(6 * fit, 0)


func _process(delta: float) -> void:
	if visible:
		_wave += delta
		%JarFill.queue_redraw()


func _input(event: InputEvent) -> void:
	if _busy and visible and event is InputEventMouseButton and event.pressed:
		_cabinet.hurry = true


func _show_state() -> void:
	var luck: Dictionary = account.luck
	_honey = luck.honey
	_gold = account.gold
	_goal = State.goal(luck)
	_step = luck.step
	_shown_parts = luck.parts
	%Gold.text = str(account.gold)
	%Badge.text = "Seviye %d" % luck.level
	%XpBar.max_value = State.xp_needed(luck.level)
	%XpBar.value = luck.xp
	%XpText.text = "%d / %d XP" % [luck.xp, State.xp_needed(luck.level)]
	_cabinet.setup(State.windows(luck), luck.parts, luck.bag)
	_show_tour()
	for kind in Jokers.KINDS:
		_show_joker(kind, account.jokers.get(kind, 0))


func _show_tour() -> void:
	%StepText.text = "Sandık açılıyor, bal 2 kat!" if _step == State.TOUR else "Sandığa %d bölüm kaldı" % (State.TOUR - _step)
	%Steps.queue_redraw()
	%HoneyBar.max_value = _goal
	%HoneyBar.value = _honey
	%HoneyText.text = "%d / %d bal" % [roundi(_honey), _goal]


func _show_joker(kind: String, count: int) -> void:
	var row: Control = _joker_icons[kind]
	row.get_child(1).text = str(count)
	row.modulate.a = 1.0 if count > 0 else 0.5


# Sıradaki işi başlatır: seçim penceresi, çevirme hakkı veya bitiş.
func _advance() -> void:
	var luck: Dictionary = account.luck
	var spins: int = luck.spins + luck.free
	var job := State.next(luck)
	_show_state()
	%Back.disabled = false
	%Go.disabled = false
	match job:
		"spin":
			%Go.text = "Çevir  ×%d" % spins
			if _step == State.TOUR:
				_say("Çevirişlerin bitince sandık açılacak!")
			elif luck.dry >= State.DRY_SPINS:
				_say("Makine ısındı. Bu sefer joker kesin!")
			else:
				_say("Kolu çek, şansını dene!")
			_pulse_go()
		"":
			%Go.text = "Tamam"
			_say("Şimdilik bu kadar. Bölüm kazan, yine çevir!")
		_:
			%Go.text = "Seç"
			if job == "upgrade":
				Feedback.play("level")
				Feedback.vibrate(80)
				_throw_confetti()
			_popup.open_choice(job, luck)


func _go() -> void:
	if _busy or _popup.visible:
		return
	match State.next(account.luck):
		"spin":
			_spin()
		"":
			leave()
		_:
			_advance()


func _on_lever() -> void:
	if not _busy and not _popup.visible and State.next(account.luck) == "spin":
		_spin()


func _open_page(page: String) -> void:
	if not _busy:
		_popup.call(page, account.luck)


func _on_chosen(index: int) -> void:
	var job := State.next(account.luck)
	if not account.choose_luck(index):
		_say("Kaydedemedik. Bir daha dene.")
		Feedback.play("deny")
		return
	if job != "upgrade":
		_cabinet.mood("happy")
	_cabinet.hop()
	Feedback.play("unlock")
	_advance()


func _spin() -> void:
	var pool: Array = account.luck.bag.duplicate()
	var result: Dictionary = account.spin_luck()
	if result.is_empty():
		_say("Kaydedemedik. Bir daha dene.")
		Feedback.play("deny")
		return
	_busy = true
	%Go.disabled = true
	%Back.disabled = true
	_say("")
	var left: int = account.luck.spins + account.luck.free
	%Go.text = "Çevir  ×%d" % left if left > 0 else "…"
	var golden: Array = result.cells.map(func(cell): return cell.golden)
	await _cabinet.spin(result.shown, golden, pool)
	await _show_specials(result, golden)
	await _count(result)
	await get_tree().create_timer(0.35).timeout
	_cabinet.mood("calm")
	_busy = false
	if result.has("chest"):
		_popup.open_chest(result.chest)
		if result.chest.full:
			_throw_confetti()
		await _popup.closed
	if visible:
		_advance()


# Sayımdan önce altın resim, birleşim ve bal yağmuru duyurulur.
func _show_specials(result: Dictionary, golden: Array) -> void:
	if true in golden:
		_cabinet.mood("wow")
		for i in golden.size():
			if golden[i]:
				%Effects.burst(_cabinet.reel_center(i), [Color("ffe27a"), Color.WHITE], 18)
		Feedback.play("unlock", 1.2)
		var joker: bool = result.cells.any(func(cell): return cell.golden and Items.is_joker(cell.as))
		_say("Altın joker! Tek başına 2 joker veriyor." if joker else "Altın resim! 3 kat kazandırıyor.")
		await _wait(0.45)
	if not result.combo.is_empty():
		var combo: Dictionary = Items.COMBOS[result.combo]
		_cabinet.mood("happy")
		_cabinet.hop()
		for i in _cabinet.reels.size():
			_cabinet.reels[i].pop(0.35)
		Feedback.play("combo")
		Feedback.vibrate(60)
		var reward: String = _popup.combo_reward(combo)
		_banner(combo.title, "Yeni üçlü buldun!  %s  +%d gold" % [reward, State.DISCOVERY_GOLD] if result.discovered else reward)
		if result.discovered:
			_throw_confetti()
		await _wait(1.3 if result.discovered else 0.9)
	if result.jackpot:
		await _rain(result)


func _count(result: Dictionary) -> void:
	var total := {"honey": 0, "gold": 0}
	var note := 0
	var factor := 2 if result.double else 1
	for i in result.cells.size():
		var cell: Dictionary = result.cells[i]
		if cell.honey == 0 and cell.gold == 0:
			continue
		_cabinet.reels[i].pop()
		var from := _cabinet.reel_center(i)
		if cell.honey > 0:
			_float_text(from, "+%d" % (cell.honey * factor), Art.HONEY_COLOR)
			_fly(Art.HONEY, from, _jar_mouth(), mini(cell.honey, 7), _pour)
		if cell.gold > 0:
			_float_text(from, "+%d" % cell.gold, Art.GOLD_COLOR)
			_fly(Art.COIN, from, _center(%Coin), mini(cell.gold, 5), _chime)
		Feedback.play("collect", 2.0 ** (note / 12.0))
		note += 3
		await _wait(0.26)
	for extra in result.notes:
		var at: int = _shown_parts.find(Items.PARTS.keys().filter(func(id): return Items.PARTS[id].title == extra.title)[0])
		var from := _cabinet.socket_center(at) if at >= 0 else _cabinet.reel_center(1)
		_float_text(from, "%s%s" % [extra.title, " +%d" % (extra.honey * factor) if extra.honey else ""], Color("c9f5e2"))
		if extra.honey:
			_fly(Art.HONEY, from, _jar_mouth(), 4, _pour)
		Feedback.play("refill")
		await _wait(0.26)
	total.honey = result.honey
	# Sandık goldu kendi penceresinde sayılır.
	total.gold = result.gold - (result.chest.gold if result.has("chest") else 0)
	await _wait(0.2)
	_run_numbers(total)
	if not result.won.is_empty():
		_cabinet.mood("happy")
		for kind in Jokers.KINDS:
			if kind in result.won:
				await _give_joker(kind, result)
	if result.spare > 0:
		_say("Cebin dolu. Sığmayan joker yerine %d gold aldın." % (State.SPARE_GOLD * result.spare))
	elif result.won.is_empty():
		_say(_summary(total))
	if result.windmill and not result.free:
		_say("%s  Fırıldak döndü, bir kez daha çevir!" % %Say.text)
	await _wait(0.55)


func _summary(total: Dictionary) -> String:
	var gains := []
	if total.honey > 0:
		gains.append("+%d bal" % total.honey)
	if total.gold > 0:
		gains.append("+%d gold" % total.gold)
	return "  ".join(gains) if gains else "Bu sefer bir şey çıkmadı."


func _run_numbers(total: Dictionary) -> void:
	var tween := create_tween().set_parallel()
	var honey := _honey
	var gold := _gold
	var goal_before := _honey >= _goal
	tween.tween_method(func(value: float):
		_honey = value
		_show_tour(), honey, honey + total.honey, 0.5)
	tween.tween_method(func(value: float):
		_gold = value
		%Gold.text = str(roundi(value)), gold, gold + total.gold, 0.5)
	if not goal_before and honey + total.honey >= _goal:
		tween.chain().tween_callback(func():
			%Effects.burst(_center(%Jar), HONEYS, 26)
			Motion.pop(%Tour)
			Feedback.play("clear"))


# Joker pencerelerden çıkar, ortada büyür ve cebe uçar.
func _give_joker(kind: String, result: Dictionary) -> void:
	var from := Vector2.ZERO
	var count := 0
	for i in result.cells.size():
		if result.cells[i].as == kind:
			from += _cabinet.reel_center(i)
			count += 1
			_cabinet.reels[i].pop(0.4)
	from = from / count if count else _cabinet.reel_center(1)
	Feedback.play("unlock")
	Feedback.vibrate(70)
	var won: int = result.won.count(kind)
	_say("%s%s jokeri kazandın!" % ["%d " % won if won > 1 else "", Jokers.TITLES[kind]])
	var middle := size * Vector2(0.5, 0.5)
	var glow := Sprite2D.new()
	glow.texture = Art.GLOW
	glow.modulate = Color(1, 0.86, 0.4, 0.0)
	glow.position = middle
	glow.scale = Vector2.ONE * 0.62
	%Effects.add_child(glow)
	var icon := Sprite2D.new()
	icon.texture = Art.icon(kind)
	icon.position = from
	icon.scale = Vector2.ONE * 0.3
	%Effects.add_child(icon)
	var tween := icon.create_tween()
	tween.tween_property(icon, "position", middle, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(icon, "scale", Vector2.ONE * 0.85, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(glow, "modulate:a", 0.95, 0.2)
	tween.parallel().tween_property(glow, "rotation", 0.8, 1.2)
	tween.parallel().tween_callback(func(): %Effects.burst(middle, PARTY, 24)).set_delay(0.25)
	if won > 1:
		tween.tween_callback(func():
			_float_text(middle + Vector2(62, 44), "×%d" % won, Art.GOLD_COLOR, 44)
			%Effects.burst(middle, PARTY, 24)
			Feedback.play("unlock", 1.25))
		tween.tween_interval(0.5)
	tween.tween_property(glow, "modulate:a", 0.0, 0.15)
	var target := _center(_joker_icons[kind].get_child(0))
	tween.parallel().tween_property(icon, "position", target, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(icon, "scale", Vector2.ONE * 0.22, 0.35)
	await tween.finished
	icon.queue_free()
	glow.queue_free()
	_show_joker(kind, _joker_icons[kind].get_child(1).text.to_int() + won)
	Motion.pop(_joker_icons[kind])
	%Effects.burst(target, PARTY, 10)
	Feedback.play("land", 1.3)


func _rain(result: Dictionary) -> void:
	_cabinet.mood("wow")
	Feedback.duck_music(2.5)
	_cabinet.shake()
	Feedback.vibrate(250)
	_say("Makineden garip sesler geliyor…")
	await get_tree().create_timer(0.6).timeout
	_cabinet.mood("happy")
	Feedback.play("jackpot")
	_banner("Bal yağmuru!", "+%d bal  +%d gold" % [State.JACKPOT.honey * (2 if result.double else 1), State.JACKPOT.gold])
	for i in 5:
		%Effects.confetti(Vector2(size.x * (0.1 + i * 0.2), -20), HONEYS, 0.0, DROP)
	for i in 3:
		%Effects.confetti(_cabinet.reel_center(1), HONEYS + [Color("ffe27a")], (i - 1) * 0.6, DROP)
	await get_tree().create_timer(1.5).timeout


func _fill_xp(gained: int) -> void:
	_busy = true
	%Go.disabled = true
	%Back.disabled = true
	var level: int = account.luck.level
	var xp: int = account.luck.xp - gained
	while xp < 0 and level > 1:
		level -= 1
		xp += State.xp_needed(level)
	xp = maxi(xp, 0)
	_say("+%d XP" % gained)
	while true:
		var need := State.xp_needed(level)
		var target: int = account.luck.xp if level == account.luck.level else need
		%Badge.text = "Seviye %d" % level
		%XpBar.max_value = need
		%XpBar.value = xp
		var tween := create_tween()
		tween.tween_method(func(value: float):
			%XpBar.value = value
			%XpText.text = "%d / %d XP" % [roundi(value), need], float(xp), float(target), 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		await tween.finished
		if level >= account.luck.level:
			break
		level += 1
		xp = 0
		Feedback.play("clear")
		Motion.pop(%Badge)
		%Effects.burst(_center(%Badge), PARTY, 20)
	await _wait(0.25)
	_busy = false


func _say(text: String) -> void:
	%Say.text = text


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds * (0.5 if _cabinet.hurry else 1.0)).timeout


func _pulse_go() -> void:
	%Go.pivot_offset_ratio = Vector2(0.5, 0.5)
	create_tween().tween_property(%Go, "scale", Vector2.ONE, 0.4).from(Vector2.ONE * 1.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _throw_confetti() -> void:
	for side in [0.08, 0.92]:
		%Effects.confetti(size * Vector2(side, 0.7), PARTY, 0.5 - side, CONFETTI)


func _center(control: Control) -> Vector2:
	return control.get_global_rect().get_center() - global_position


func _jar_mouth() -> Vector2:
	return _center(%Jar) - Vector2(0, 14)


func _pour() -> void:
	Feedback.play("deliver", randf_range(1.2, 1.5))


func _chime() -> void:
	Feedback.play("coin", randf_range(0.95, 1.1))


## Parçalar önce dağılır, sonra hedefe akar.
func _fly(texture: Texture2D, from: Vector2, to: Vector2, count: int, landed: Callable) -> void:
	for i in count:
		var bit := Sprite2D.new()
		bit.texture = texture
		bit.scale = Vector2.ONE * 20.0 / texture.get_width()
		bit.position = from
		%Effects.add_child(bit)
		var tween := bit.create_tween()
		var side := from + Vector2.from_angle(randf() * TAU) * randf_range(14, 38)
		tween.tween_property(bit, "position", side, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_interval(i * 0.035)
		tween.tween_property(bit, "position", to, 0.36).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(bit, "scale", bit.scale * 0.6, 0.36)
		tween.tween_callback(landed)
		tween.tween_callback(bit.queue_free)


func _float_text(at: Vector2, text: String, color: Color, font := 26) -> void:
	var label := Art.label(text, font, true)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Art.INK)
	label.add_theme_constant_override("outline_size", 9)
	label.size = Vector2(160, 36)
	label.position = at - Vector2(80, 30)
	label.pivot_offset = label.size / 2
	%Effects.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.2).from(Vector2.ONE * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", label.position.y - 38, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.5)
	tween.tween_callback(label.queue_free)


## Makinenin üstünden geçen duyuru şeridi.
func _banner(title: String, text: String) -> void:
	var band := PanelContainer.new()
	band.theme = theme
	var box := StyleBoxFlat.new()
	box.bg_color = Color("8364ce")
	box.border_color = Color("fff8ec")
	box.set_border_width_all(3)
	box.set_corner_radius_all(20)
	box.set_content_margin_all(8)
	band.add_theme_stylebox_override("panel", box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", -6)
	for line in [[title, 25], [text, 15]]:
		var label := Art.label(line[0], line[1], true)
		label.add_theme_color_override("font_color", Color.WHITE)
		rows.add_child(label)
	band.add_child(rows)
	band.size = Vector2(minf(size.x - 32, 320), 76)
	band.pivot_offset = band.size / 2
	band.position = Vector2((size.x - band.size.x) / 2, _cabinet.reel_center(0).y - 120)
	%Effects.add_child(band)
	var tween := band.create_tween()
	tween.tween_property(band, "scale", Vector2.ONE, 0.28).from(Vector2(0.3, 0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.0)
	tween.tween_property(band, "modulate:a", 0.0, 0.25)
	tween.tween_callback(band.queue_free)


func _draw_honey() -> void:
	var jar: Control = %JarFill
	var unit := jar.size / Vector2(80, 90)
	var level := clampf(_honey / _goal, 0.0, 1.0)
	if level <= 0.0:
		return
	var inside := Rect2(JAR_INSIDE.position * unit, JAR_INSIDE.size * unit)
	# Dalga tabana değmesin diye ilk damla da görünür bir yükseklik alır.
	var top := inside.end.y - maxf(6.0, inside.size.y * level)
	var points := PackedVector2Array()
	for i in 13:
		var x := inside.position.x + inside.size.x * i / 12.0
		points.append(Vector2(x, top + sin(_wave * 3 + i * 0.7) * 1.4))
	var corner := minf(8.0, (inside.end.y - top) / 3.0)
	points.append(inside.end - Vector2(0, corner))
	points.append(inside.end - Vector2(corner, 0))
	points.append(Vector2(inside.position.x + corner, inside.end.y))
	points.append(Vector2(inside.position.x, inside.end.y - corner))
	jar.draw_colored_polygon(points, Art.HONEY_COLOR)
	for i in 3:
		var rise := fposmod(_wave * 0.35 + i * 0.33, 1.0)
		var bubble := Vector2(inside.position.x + inside.size.x * (0.3 + 0.22 * i), lerpf(inside.end.y - 6, top + 4, rise))
		if bubble.y > top + 3:
			jar.draw_circle(bubble, 1.6, Color("ffe08a"))


func _draw_steps() -> void:
	var dots: Control = %Steps
	for i in State.TOUR:
		if i == State.TOUR - 1:
			dots.draw_texture_rect(Art.icon("chest"), Rect2(i * 20 - 2, -3, 25, 25), false)
			continue
		var center := Vector2(9 + i * 20, dots.size.y / 2)
		var hex := PackedVector2Array()
		for corner in 6:
			hex.append(center + Vector2.from_angle(PI / 6 + corner * TAU / 6) * 9)
		dots.draw_colored_polygon(hex, Art.HONEY_COLOR if i < _step else Color("dcbdae"))
		if i == _step - 1:
			hex.append(hex[0])
			dots.draw_polyline(hex, Art.INK, 2.2, true)
