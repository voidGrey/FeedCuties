extends Control

const MAIN_SCENE := "res://scenes/main.tscn"
const Motion := preload("res://src/motion.gd")
const Preferences := preload("res://src/preferences.gd")
const Looks := preload("res://src/looks.gd")
const Bee := preload("res://src/bee.gd")
const Luck := preload("res://src/core/luck/luck_state.gd")
const SHORT_SCREEN := 720.0
const BEE_SECONDS := 9.0

@onready var _home: Control = %Home
@onready var _page: Control = %Page
@onready var _title: Label = %Title

var _page_name := ""
var _preview_key := ""
var _bee := Bee.new()
var _bee_time := 0.0


func _ready() -> void:
	Preferences.apply()
	%Play.pressed.connect(_open_game)
	%Shop.pressed.connect(_open_shop)
	%Album.pressed.connect(_open_album)
	%Machine.pressed.connect(func(): %Luck.open(LevelDownloads))
	%Luck.closed.connect(func(_finished): _refresh())
	%Settings.pressed.connect(_open_settings)
	%Back.pressed.connect(_leave_page)
	%Backup.setup(LevelDownloads)
	%Store.title_changed.connect(func(title: String): _title.text = title)
	Motion.bind_presses(self)
	resized.connect(_fit_preview)
	_fit_preview()
	_bee.scale = Vector2.ONE * 1.4
	%BeePath.add_child(_bee)
	if get_tree().current_scene == self:
		Feedback.start_music()
		LevelDownloads.start()
		LevelDownloads.refresh_settings()
	LevelDownloads.changed.connect(_refresh)
	_refresh()
	_show_home()


# Kısa ekranlarda resim küçülür, düğmeler ekranda kalır.
func _fit_preview() -> void:
	var short := size.y < SHORT_SCREEN
	%Logo.add_theme_font_size_override("font_size", 32 if short else 50)
	var height := clampf(size.y - (580.0 if short else 625.0), 60.0, 240.0)
	%Preview.custom_minimum_size.y = height
	%Waiting.custom_minimum_size.y = height


func _process(delta: float) -> void:
	if not _home.visible or %Luck.visible:
		return
	_bee_time += delta
	var angle := _bee_time / BEE_SECONDS * TAU
	var half: Vector2 = %BeePath.size / 2
	var next := half + Vector2(cos(angle) * half.x, sin(angle * 2) * half.y)
	var side := signf(next.x - _bee.position.x)
	_bee.position = next
	_bee.pose(Vector2.ZERO, _bee_time * 90, Color("ffb43e"))
	if side != 0:
		_bee.scale.x = absf(_bee.scale.x) * side


func _refresh() -> void:
	%Gold.text = str(LevelDownloads.gold)
	%Amount.text = str(LevelDownloads.gold)
	var floor_item := Looks.worn(LevelDownloads.looks, "floor")
	%Wood.texture = floor_item.art
	Looks.tint_text(_title, floor_item)
	%Store.tint_text(floor_item)
	_bee.dress(Looks.worn(LevelDownloads.looks, "unit"), Looks.worn(LevelDownloads.looks, "hat"))
	_refresh_luck()
	_refresh_play()
	_refresh_preview()


func _refresh_luck() -> void:
	var luck: Dictionary = LevelDownloads.luck
	var spins: int = luck.spins + luck.free
	var waiting := not Luck.next(luck).is_empty()
	%LuckText.text = "Sandık seni bekliyor!" if luck.step == Luck.TOUR else "Sandığa %d bölüm kaldı" % (Luck.TOUR - luck.step)
	%LuckBadge.visible = waiting
	%LuckBadge.text = "×%d" % spins if spins > 0 else "!"


func _refresh_play() -> void:
	%Stage.text = "Bölüm %d" % LevelDownloads.current
	if LevelDownloads.has_current():
		%Play.text = "▶  Oyna"
	elif LevelDownloads.busy:
		%Play.text = "İndiriliyor…"
		%Waiting.text = "Yeni resimler yolda"
	elif LevelDownloads.current == 1:
		%Stage.text = "Alıştırma"
		%Play.text = "▶  Oyna"
		%Waiting.text = "Bölümler indirilemedi. Alıştırmayla başlayabilirsin." if LevelDownloads.failed else "Bölümler hazırlanırken alıştırmayla başla."
	elif LevelDownloads.failed:
		%Play.text = "Yeniden dene"
		%Waiting.text = "Bölüm indirilemedi. İnternet bağlantını kontrol et."
	else:
		%Play.text = "Yeni bölüm ara"
		%Waiting.text = "Bütün resimleri tamamladın. Yenileri gelince burada görünür."


func _refresh_preview() -> void:
	var key := LevelDownloads.picture_key(LevelDownloads.current)
	if key != _preview_key or key.is_empty():
		_preview_key = key
		var picture := LevelDownloads.picture(LevelDownloads.current)
		%Preview.texture = ImageTexture.create_from_image(picture) if picture else null
	%Preview.visible = %Preview.texture != null
	%Waiting.visible = not %Preview.visible


func _open_game() -> void:
	var level := LevelDownloads.playable()
	if level.is_empty() and (LevelDownloads.busy or LevelDownloads.current > 1):
		LevelDownloads.sync_levels(true)
		return
	var game := preload(MAIN_SCENE).instantiate()
	if not level.is_empty():
		game.starting_level = level
		game.campaign = LevelDownloads
		game.campaign_number = LevelDownloads.current
	elif not LevelDownloads.busy:
		LevelDownloads.sync_levels(true)
	Transition.to_node(game)


func _open_shop() -> void:
	_show_page("Mağaza", "shop")
	%Store.open(LevelDownloads)


func _open_album() -> void:
	_show_page("Albüm", "album")
	%Gallery.open(LevelDownloads)


func _open_settings() -> void:
	_show_page("Ayarlar", "settings")


func _show_page(title: String, page_name: String) -> void:
	_page_name = page_name
	_title.text = title
	_home.hide()
	_page.show()
	%OptionsCard.visible = page_name == "settings"
	%Backup.visible = page_name == "settings"
	%Store.visible = page_name == "shop"
	%Purse.visible = page_name == "shop"
	%Balance.visible = page_name != "shop"
	# Mağazada başlık bakiyeye yer bırakır.
	_title.add_theme_font_size_override("font_size", 23 if page_name == "shop" else 30)
	%Gallery.visible = page_name == "album"
	Motion.fade_in(_page)


## Reyondan mağaza girişine, diğer sayfalardan ana ekrana döner.
func _leave_page() -> void:
	if _page_name != "shop" or not %Store.back():
		_show_home()


func _show_home() -> void:
	_page_name = ""
	%Gallery.close_viewer()
	_page.hide()
	_home.show()
	Motion.fade_in(_home)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_back()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


func _handle_back() -> void:
	if %Luck.visible:
		%Luck.leave()
	elif %Gallery.close_viewer():
		return
	elif not _page_name.is_empty():
		_leave_page()
	elif OS.get_name() == "Android":
		get_tree().quit()
