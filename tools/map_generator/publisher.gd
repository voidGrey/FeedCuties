extends AcceptDialog

## Veritabanındaki bölümler: yayınlama, indirme, sıralama ve toplu denetim.
signal downloaded(doc: Dictionary)

const Ui := preload("res://tools/map_generator/ui.gd")
const StatusBar := preload("res://tools/map_generator/status_bar.gd")
const LevelList := preload("res://tools/map_generator/level_list.gd")
const Library := preload("res://tools/map_generator/level_library.gd")
const Codec := preload("res://src/core/level_json.gd")

const Server := preload("res://src/supabase.gd")
const PAGE := 100
const Session := preload("res://tools/map_generator/publisher_session.gd")
var loaded := false
var http := HTTPRequest.new()
## Küçük resimler ayrı bağlantıdan iner, yayın işlemlerini bekletmez.
var preview_http := HTTPRequest.new()
var library := Library.new()
var email := LineEdit.new()
var password := LineEdit.new()
var remember := CheckBox.new()
var target := Label.new()
var number := LineEdit.new()
var level_name := LineEdit.new()
var version := LineEdit.new()
var initial_name := ""
var catalog := LevelList.new()
var message := StatusBar.new()
var picture := TextureRect.new()
var gap_note := Label.new()
var order_bar: Control
var confirm := ConfirmationDialog.new()
var login := VBoxContainer.new()
var controls := HBoxContainer.new()
var publish: Button
var withdraw: Button
var download: Button
var change_difficulty: Button
var check_button: Button
var move_buttons := []
var difficulty_dialog := ConfirmationDialog.new()
var difficulty := OptionButton.new()
var difficulty_info := Label.new()
var token := ""
var refresh_token := ""
var expires_at := 0
var selected := 0
var next_number := 1
var source: Callable
var rows := {}
var pending := {}
var busy := false
## Yeni liste gelince eski listenin indirme ve denetim döngüleri durur.
var _generation := 0
var _checking := false


func _ready() -> void:
	title = "Bölümler"
	theme = Ui.style()
	ok_button_text = "Kapat"
	for client in [http, preview_http]:
		client.timeout = 35
		client.body_size_limit = 5242880
		client.max_redirects = 0
		add_child(client)
	add_child(confirm)
	confirm.title = "Onayla"
	confirm.ok_button_text = "Onayla"
	confirm.cancel_button_text = "Vazgeç"
	add_child(difficulty_dialog)
	difficulty_dialog.ok_button_text = "Güncelle"
	difficulty_dialog.cancel_button_text = "Vazgeç"
	var choices := VBoxContainer.new()
	difficulty_dialog.add_child(choices)
	choices.add_child(difficulty_info)
	choices.add_child(difficulty)
	for name_text in Codec.DIFFICULTIES:
		difficulty.add_item(name_text)
	difficulty_dialog.confirmed.connect(_save_difficulty)
	difficulty_dialog.canceled.connect(func(): pending.clear())
	confirm.confirmed.connect(_send)
	confirm.canceled.connect(func(): pending.clear())
	visibility_changed.connect(func():
		if not visible:
			pending.clear()
			password.clear())
	var layout := Ui.column(self, 0, 12)
	_build_login(layout)
	controls.add_theme_constant_override("separation", 12)
	controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(controls)
	_build_list()
	_build_details()
	layout.add_child(message)
	_show_login()


func _build_login(layout: Control) -> void:
	layout.add_child(login)
	login.size_flags_vertical = Control.SIZE_EXPAND_FILL
	login.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	login.alignment = BoxContainer.ALIGNMENT_CENTER
	login.custom_minimum_size.x = 380
	login.add_theme_constant_override("separation", 9)
	Ui.label(login, "Yayıncı girişi", 18)
	email.placeholder_text = "Yetkili e-posta adresi"
	password.placeholder_text = "Parola"
	password.secret = true
	password.text_submitted.connect(func(_text): _auth(false))
	login.add_child(email)
	login.add_child(password)
	remember.text = "Beni hatırla"
	remember.disabled = not Session.supported()
	remember.tooltip_text = "Oturum bu Windows hesabı için saklanır."
	login.add_child(remember)
	var auth := Ui.row(login, 8)
	Ui.button(auth, "Giriş yap", _auth.bind(false), true)
	Ui.button(auth, "İlk kayıt", _auth.bind(true))


func _build_list() -> void:
	var left := Ui.card(controls, 560)
	left.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar := Ui.row(left, 6)
	Ui.button(bar, "+ Yeni bölüm", _new_level)
	check_button = Ui.button(bar, "Tümünü doğrula", _check_all)
	check_button.tooltip_text = "Yayındaki dosyaların kayıtlı çözümlerini oyun kurallarıyla oynatır."
	Ui.button(bar, "Yenile", _refresh)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(space)
	Ui.button(bar, "Çıkış yap", _logout)
	catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog.custom_minimum_size.y = 160
	catalog.picked.connect(_select_level)
	catalog.order_changed.connect(_on_order_changed)
	left.add_child(catalog)
	gap_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gap_note.custom_minimum_size.x = 540
	gap_note.add_theme_font_size_override("font_size", 13)
	left.add_child(gap_note)
	var moves := Ui.row(left, 6)
	for entry in [["Yukarı", "up", -1], ["Aşağı", "down", 1]]:
		var button := Ui.tool_button(moves, entry[0], entry[1], catalog.move_selected.bind(entry[2]))
		button.tooltip_text = "Seçili bölümü bir sıra taşır. Satırı sürükleyebilirsin de."
		move_buttons.append(button)
	order_bar = Ui.row(moves, 6)
	order_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_bar.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(order_bar, "Eski sıraya dön", _restore_order)
	Ui.button(order_bar, "Sırayı kaydet", _prepare_order, true)


func _build_details() -> void:
	var right := Ui.card(controls, 270)
	picture.custom_minimum_size = Vector2(120, 120)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right.add_child(picture)
	target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	target.custom_minimum_size = Vector2(250, 44)
	right.add_child(target)
	_field(right, "Bölüm no.", number)
	_field(right, "Bölüm adı", level_name)
	_field(right, "Sürüm", version)
	level_name.placeholder_text = "Yayınlanacak ad"
	number.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	number.text_changed.connect(func(_text): _selection())
	version.editable = false
	version.tooltip_text = "Yeni bölüm v1 ile başlar. Güncellemede ve sıra değişince sürümü sunucu artırır."
	publish = Ui.button(right, "Yayınla", _prepare.bind(false), true)
	publish.tooltip_text = "Atölyede açık olan bölümü gönderir."
	download = Ui.button(right, "İndir ve düzenle", _prepare_download)
	change_difficulty = Ui.button(right, "Zorluğu değiştir", _prepare_difficulty)
	withdraw = Ui.button(right, "Yayından kaldır", _prepare.bind(true))


func _field(parent: Control, caption: String, input: LineEdit) -> void:
	var line := Ui.row(parent, 6)
	Ui.label(line, caption, 14).custom_minimum_size.x = 80
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(input)


func open(get_document: Callable, suggested_name: String) -> void:
	source = get_document
	initial_name = suggested_name.strip_edges().left(120).strip_edges()
	popup_centered(Vector2i(980, 620))
	if busy:
		return
	if token:
		await _refresh()
	elif Session.supported() and FileAccess.file_exists(Session.PATH):
		_lock(true)
		message.text = "Oturum açılıyor…"
		remember.button_pressed = true
		refresh_token = Session.read_token()
		if refresh_token.is_empty():
			message.error("Kayıtlı oturum açılamadı. Yeniden giriş yap.")
		elif await _renew():
			await _refresh()
		_lock(false)


func _logout() -> void:
	_show_login()
	if not Session.forget():
		message.error("Kayıtlı oturum silinemedi. Dosya izinlerini kontrol et.")


func _show_login() -> void:
	token = ""
	refresh_token = ""
	expires_at = 0
	remember.button_pressed = false
	loaded = false
	_clear_rows()
	pending.clear()
	password.clear()
	login.show()
	controls.hide()
	message.text = "İlk kayıtta e-postadaki bağlantıyla adresini doğrula, ardından giriş yap."


func _clear_rows() -> void:
	_generation += 1
	_checking = false
	rows.clear()
	catalog.present([])


func _lock(active: bool) -> void:
	busy = active
	login.process_mode = PROCESS_MODE_DISABLED if active else PROCESS_MODE_INHERIT
	controls.process_mode = login.process_mode
	get_ok_button().disabled = active


func _request(path: String, body := "") -> Variant:
	var headers := PackedStringArray(["apikey: " + Server.KEY, "Content-Type: application/json"])
	if token:
		headers.append("Authorization: Bearer " + token)
	var method := HTTPClient.METHOD_GET if body.is_empty() else HTTPClient.METHOD_POST
	if http.request(Server.HOST + path, headers, method, body) != OK:
		message.error("Bağlantı başlatılamadı.")
		return null
	var response: Array = await http.request_completed
	if response[0] != HTTPRequest.RESULT_SUCCESS:
		message.error("Bağlantı kesildi. Yeniden denemeden önce listeyi yenile.")
		return null
	var code: int = response[1]
	if (code == 401 and token) or (code in [400, 401, 403] and path.ends_with("grant_type=refresh_token")):
		_logout()
		message.warn("Oturum sona erdi. Yeniden giriş yap.")
	elif code == 409:
		message.warn("Sürüm değişti. Listeyi yenileyip tekrar dene.")
	elif code == 404 and path.ends_with("fc_reorder"):
		message.error("Sunucuda sıralama işlevi yok. supabase/migrations/202612230001_fc_reorder.sql uygulanmalı.")
	elif code == 429:
		message.warn("İstek sınırına ulaşıldı. Bir süre sonra tekrar dene.")
	elif code < 200 or code >= 300:
		message.error("Supabase isteği reddetti (%d). Giriş bilgilerini ve yetkini kontrol et." % code)
	else:
		var result: Variant = JSON.parse_string(response[3].get_string_from_utf8())
		if result != null:
			return result
		message.error("Sunucudan geçersiz yanıt geldi.")
	return null


func _auth(signup: bool) -> void:
	if busy or email.text.strip_edges().is_empty() or password.text.length() < 6:
		message.warn("E-posta ve en az 6 karakterlik parola gir.")
		return
	_lock(true)
	message.text = "Bağlanılıyor…"
	var body := JSON.stringify({"email": email.text.strip_edges(), "password": password.text})
	password.clear()
	var path := "signup" if signup else "token?grant_type=password"
	var data: Variant = await _request("/auth/v1/" + path, body)
	if data is Dictionary:
		if signup:
			message.text = "E-postanı kontrol et. Hesabını doğruladıktan sonra giriş yap."
		else:
			if await _accept_session(data):
				await _refresh()
	_lock(false)


func _accept_session(data: Dictionary) -> bool:
	token = data.get("access_token", "")
	refresh_token = data.get("refresh_token", "")
	expires_at = int(Time.get_unix_time_from_system()) + int(data.get("expires_in", 3600)) - 60
	var allowed: Variant = await _request("/rest/v1/rpc/fc_publisher", "{}")
	if allowed != true or not token:
		var error := message.text
		_show_login()
		message.error("Bu hesapta yayın yetkisi yok." if allowed == false else error)
		return false
	login.hide()
	controls.show()
	if remember.button_pressed:
		if not Session.save_token(refresh_token):
			Session.forget()
			remember.button_pressed = false
			OS.alert("Oturum saklanamadı. Sonraki açılışta yeniden giriş gerekecek.", "Supabase")
	elif not Session.forget():
		OS.alert("Önceki kayıtlı oturum silinemedi.", "Supabase")
	return true


func _renew() -> bool:
	token = ""
	var data: Variant = await _request("/auth/v1/token?grant_type=refresh_token",
		JSON.stringify({"refresh_token": refresh_token}))
	if not data is Dictionary:
		var error := message.text
		_show_login()
		message.error(error)
		return false
	return await _accept_session(data)


func _ensure_session() -> bool:
	if expires_at == 0 or Time.get_unix_time_from_system() < expires_at:
		return not token.is_empty()
	return await _renew()


func _refresh() -> void:
	_lock(true)
	if not await _ensure_session():
		_lock(false)
		return
	loaded = false
	_clear_rows()
	selected = 0
	number.editable = false
	target.text = ""
	publish.disabled = true
	download.disabled = true
	change_difficulty.disabled = true
	withdraw.disabled = true
	message.text = "Katalog alınıyor…"
	var last := 0
	while true:
		var page: Variant = await _request("/rest/v1/fc_levels?select=n,title,revision,published,path&order=n&n=gt.%d&limit=%d" % [last, PAGE])
		if not page is Array:
			_clear_rows()
			_lock(false)
			return
		for row in page:
			last = int(row.n)
			rows[last] = row
		if page.size() < PAGE:
			break
	loaded = true
	next_number = last + 1
	catalog.present(rows.values())
	_new_level()
	message.text = "%d kayıt. Sırayı değiştirmek için satırları sürükle." % rows.size()
	_lock(false)
	_load_previews()


func _new_level() -> void:
	if not loaded:
		return
	selected = 0
	catalog.choose(0)
	number.editable = true
	number.text = str(next_number)
	level_name.text = initial_name
	_selection()


func _select_level(n: int) -> void:
	selected = n
	number.editable = false
	number.text = str(selected)
	level_name.text = rows[selected].title
	_selection()


func _selection() -> void:
	if not loaded:
		return
	var doc := library.read(str(rows.get(selected, {}).get("path", "")))
	picture.texture = null if doc.is_empty() else Library.picture(doc, 340)
	_show_order_state()
	if catalog.is_moved():
		for button in [publish, download, change_difficulty, withdraw]:
			button.disabled = true
		target.text = "Önce yeni sırayı kaydet veya eski sıraya dön."
		return
	download.disabled = selected == 0 or not Server.valid_level_path(rows.get(selected, {}).get("path"))
	change_difficulty.disabled = download.disabled or not rows[selected].published
	var n := number.text.to_int()
	if n < 1 or n > 2147483647 or number.text != str(n):
		target.text = "Bölüm numarası için 1 ile 2147483647 arasında bir tam sayı gir."
		publish.disabled = true
		return
	var row: Dictionary = rows.get(n, {})
	publish.disabled = selected == 0 and not row.is_empty()
	withdraw.disabled = selected == 0 or not row.get("published", false)
	if selected == 0:
		version.text = "v1"
		target.text = "Yeni bölüm" if row.is_empty() else "Bu numara dolu. Başka bir numara gir veya listeden seç."
		publish.text = "Yayınla"
	else:
		version.text = "v%d → v%d" % [row.revision, row.revision + 1]
		target.text = "Seçilen bölüm · %s (v%d)" % [row.title, row.revision]
		publish.text = "Güncelle" if row.published else "Yeniden yayınla"


# --- Sıralama

func _on_order_changed() -> void:
	_selection()
	if catalog.is_moved():
		message.warn("%d bölümün numarası değişecek. Oyuncular sırayı kaydedince görür." % catalog.moved_rows().size())
	else:
		message.info("Sıra sunucudakiyle aynı.")


func _show_order_state() -> void:
	order_bar.visible = catalog.is_moved()
	var at := catalog.index_of(selected)
	move_buttons[0].disabled = at <= 0
	move_buttons[1].disabled = at < 0 or at == catalog.rows.size() - 1
	var stop := _first_gap()
	gap_note.visible = stop > 0
	gap_note.text = "Oyuncular %d. bölümü bulamadığı için orada durur. Kaldırılan bölümü sona taşı veya yeniden yayınla." % stop
	gap_note.add_theme_color_override("font_color", Color("ffcf5c"))


## Arkasında yayında bölüm olduğu hâlde boş kalan ilk numara. Yoksa 0.
func _first_gap() -> int:
	var live := []
	for i in catalog.rows.size():
		if catalog.rows[i].published:
			live.append(catalog.number_at(i))
	for i in live.size():
		if live[i] != i + 1:
			return i + 1
	return 0


func _restore_order() -> void:
	catalog.present(rows.values())
	catalog.choose(selected)
	_describe_cached()
	_on_order_changed()


func _prepare_order() -> void:
	if busy or token.is_empty() or not catalog.is_moved():
		return
	var moved := catalog.moved_rows()
	pending = {"moved": moved.map(func(row): return int(row.n)), "expected": moved.map(func(row): return int(row.revision))}
	confirm.dialog_text = "%d bölümün numarası değişsin mi?\nOyuncular kaldıkları numaradan devam eder. Oynadıkları bir bölüm yeniden karşılarına çıkabilir." % moved.size()
	confirm.popup_centered()


# --- Küçük resimler ve toplu denetim

func _describe_cached() -> void:
	for n in rows:
		var doc := library.read(str(rows[n].get("path", "")))
		if not doc.is_empty():
			catalog.describe(n, doc, Library.picture(doc, 80))


func _load_previews() -> void:
	var own := _generation
	library.prune(rows.values().map(func(row): return row.get("path", "")))
	for n in rows.keys():
		var doc := await _level(n)
		if own != _generation:
			return
		if not doc.is_empty():
			catalog.describe(n, doc, Library.picture(doc, 80))
			if n == selected:
				_selection()


## Bölümün dosyası. Önbellekte yoksa indirir.
func _level(n: int) -> Dictionary:
	var path := str(rows.get(n, {}).get("path", ""))
	var doc := library.read(path)
	if doc.is_empty() and Server.valid_level_path(path):
		var raw: Variant = await _request_preview("/storage/v1/object/authenticated/fc-levels/" + path)
		if raw != null and not Codec.decode(raw).is_empty():
			library.store(path, raw)
			doc = Codec.decode(raw)
	return doc


## Seri bağlantı sürerken gelen ikinci istek öncekinin bitmesini bekler.
func _request_preview(path: String) -> Variant:
	while preview_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		await get_tree().process_frame
	var headers := PackedStringArray(["apikey: " + Server.KEY, "Authorization: Bearer " + token])
	if preview_http.request(Server.HOST + path, headers) != OK:
		return null
	var response: Array = await preview_http.request_completed
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		return null
	return JSON.parse_string(response[3].get_string_from_utf8())


func _check_all() -> void:
	if busy or _checking or not loaded or rows.is_empty():
		return
	_checking = true
	check_button.disabled = true
	var own := _generation
	var bad := 0
	var done := 0
	for n in rows.keys():
		message.info("Doğrulanıyor · %d / %d" % [done + 1, rows.size()])
		var doc := await _level(n)
		# Oynatma uzun sürebilir, pencere donmasın.
		var result := [""]
		var task := WorkerThreadPool.add_task(func(): result[0] = Library.problem(doc))
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(task)
		if own != _generation:
			check_button.disabled = false
			return
		done += 1
		if not result[0].is_empty():
			bad += 1
		catalog.report(n, "Çözülüyor" if result[0].is_empty() else result[0], result[0].is_empty())
	_checking = false
	check_button.disabled = false
	if bad:
		message.error("%d bölümden %d tanesinde sorun var. Denetim sütununa bak." % [done, bad])
	else:
		message.success("%d bölümün kayıtlı çözümleri çalışıyor." % done)


# --- Bölüm işlemleri

func _prepare_download() -> void:
	if busy or not loaded or token.is_empty() or download.disabled:
		return
	var row: Dictionary = rows[selected]
	pending = {"path": row.path}
	confirm.dialog_text = "%d · %s (v%d) indirilsin mi?\nAtölyede bu bölüm açılacak." % [selected, row.title, row.revision]
	confirm.popup_centered()


func _prepare_difficulty() -> void:
	if busy or not loaded or token.is_empty() or change_difficulty.disabled:
		return
	pending = {"path": rows[selected].path, "level": selected}
	await _send()


func _save_difficulty() -> void:
	if not pending.has("doc"):
		return
	var doc: Dictionary = pending.doc
	pending.erase("doc")
	if difficulty.selected == int(doc.get("difficulty", 0)):
		pending.clear()
		message.text = "Zorluk aynı kaldı. Yeni sürüm oluşturulmadı."
		return
	doc.difficulty = difficulty.selected
	pending.body = _encode(doc)
	if pending.body.is_empty():
		pending.clear()
		return
	await _send()


func _encode(doc: Dictionary) -> String:
	var body := JSON.stringify(doc)
	var bytes := body.to_utf8_buffer().size()
	if bytes > 5242880:
		message.error("JSON boyutu %d bayt. Depolama sınırı 5 MB (5242880 bayt)." % bytes)
		return ""
	return body


func _prepare(remove: bool) -> void:
	if busy or token.is_empty() or not loaded:
		return
	_selection()
	var n := number.text.to_int()
	if publish.disabled or (selected != 0 and n != selected) or (remove and withdraw.disabled):
		return
	var row: Dictionary = rows.get(n, {})
	var revision := int(row.get("revision", 0))
	var question := "%d · %s yayından kaldırılsın mı?" % [n, row.get("title", "")]
	var body := ""
	var label := ""
	if not remove:
		label = level_name.text.strip_edges()
		if label.is_empty():
			message.warn("Bölüm adını gir.")
			return
		if label.length() > 120:
			message.error("Bölüm adı %d karakter. En fazla 120 karakter kullan." % label.length())
			return
		var doc: Dictionary = source.call()
		if doc.is_empty() or doc.get("solutions", []).is_empty():
			message.warn("Önce atölyedeki bölümü doğrula, sonra yayınla.")
			return
		doc.name = label
		body = _encode(doc)
		if body.is_empty():
			return
		question = "%d · %s (v%d) yayınlansın mı?" % [n, label, revision + 1]
		if revision:
			question += "\nÖnceki kayıt · %s (v%d)" % [row.title, revision]
	pending = {"num": n, "expected": revision, "label": label, "body": body}
	confirm.dialog_text = question
	confirm.popup_centered()


func _send() -> void:
	if busy or pending.is_empty():
		return
	_lock(true)
	var args := pending
	pending = {}
	if not await _ensure_session():
		_lock(false)
		return
	if args.has("path"):
		message.text = "Bölüm indiriliyor…"
		var raw: Variant = await _request("/storage/v1/object/authenticated/fc-levels/" + args.path)
		_lock(false)
		if raw == null or not visible:
			return
		var doc := Codec.decode(raw)
		if doc.is_empty():
			message.error("Geçersiz bölüm. Açık çalışma korunuyor.")
			return
		if args.has("level"):
			var row: Dictionary = rows[args.level]
			pending = {"num": args.level, "expected": int(row.revision), "label": row.title, "doc": raw}
			difficulty.select(int(raw.get("difficulty", 0)))
			difficulty_dialog.title = "Zorluk · %d · %s" % [args.level, row.title]
			difficulty_info.text = "Mevcut zorluk: %s   ·   v%d → v%d" % [difficulty.text, row.revision, row.revision + 1]
			message.text = "Yalnızca buluttaki bölümün zorluğu değişir."
			difficulty_dialog.popup_centered(Vector2i(420, 130))
			return
		hide()
		downloaded.emit(doc)
		return
	if args.has("moved"):
		message.info("Sıra kaydediliyor…")
		if await _request("/rest/v1/rpc/fc_reorder", JSON.stringify(args)) != null:
			await _refresh()
			if loaded:
				message.success("Yeni sıra kaydedildi. Oyuncular bölümleri bir sonraki açılışta indirir.")
		_lock(false)
		return
	var body: String = args.body
	args.erase("body")
	args.object_name = null
	if body:
		message.text = "JSON yükleniyor…"
		args.object_name = Crypto.new().generate_random_bytes(16).hex_encode() + ".json"
		if await _request("/storage/v1/object/fc-levels/" + args.object_name, body) == null:
			_lock(false)
			return
	message.text = "Katalog güncelleniyor…"
	var revision: Variant = await _request("/rest/v1/rpc/fc_publish", JSON.stringify(args))
	if revision != null:
		await _refresh()
		if not publish.disabled:
			message.success("Bölüm %d · v%d · %s" % [args.num, revision, "Yayınlandı" if body else "Yayından kaldırıldı"])
	_lock(false)
