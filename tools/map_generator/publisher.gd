extends AcceptDialog

signal downloaded(doc: Dictionary)

const Codec := preload("res://src/core/level_json.gd")

const Server := preload("res://src/supabase.gd")
const PAGE := 100
const Session := preload("res://tools/map_generator/publisher_session.gd")
var loaded := false
var http := HTTPRequest.new()
var email := LineEdit.new()
var password := LineEdit.new()
var remember := CheckBox.new()
var target := Label.new()
var number := LineEdit.new()
var level_name := LineEdit.new()
var version := LineEdit.new()
var initial_name := ""
var catalog := ItemList.new()
var message := Label.new()
var confirm := ConfirmationDialog.new()
var login := VBoxContainer.new()
var controls := VBoxContainer.new()
var publish: Button
var withdraw: Button
var download: Button
var change_difficulty: Button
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


func _ready() -> void:
	title = "Supabase · Bölüm yayınlama"
	ok_button_text = "Kapat"
	http.timeout = 35
	http.body_size_limit = 5242880
	http.max_redirects = 0
	add_child(http)
	add_child(confirm)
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
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.add_theme_constant_override("separation", 12)
	layout.add_child(login)
	email.placeholder_text = "Yetkili e-posta adresi"
	password.placeholder_text = "Parola"
	password.secret = true
	login.add_child(email)
	login.add_child(password)
	remember.text = "Beni hatırla"
	remember.disabled = not Session.supported()
	remember.tooltip_text = "Oturum bu Windows hesabı için saklanır."
	login.add_child(remember)
	var auth := HBoxContainer.new()
	login.add_child(auth)
	_action(auth, "Giriş yap", _auth.bind(false))
	_action(auth, "İlk kayıt", _auth.bind(true))
	layout.add_child(controls)
	var bar := HBoxContainer.new()
	controls.add_child(bar)
	_action(bar, "+ Yeni bölüm", _new_level)
	_action(bar, "Listeyi yenile", _refresh)
	_action(bar, "Çıkış yap", _logout)
	controls.add_child(catalog)
	catalog.custom_minimum_size.y = 175
	catalog.item_selected.connect(_select_level)
	target.clip_text = true
	controls.add_child(target)
	var fields := HBoxContainer.new()
	controls.add_child(fields)
	_field(fields, "Bölüm no.", number, 115)
	_field(fields, "Bölüm adı", level_name, 235)
	_field(fields, "Bölüm versiyonu", version, 160)
	level_name.placeholder_text = "Yayınlanacak ad"
	number.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	number.text_changed.connect(func(_text): _selection())
	version.editable = false
	version.tooltip_text = "Yeni bölüm v1 ile başlar. Güncellemede sürümü sunucu artırır."
	var actions := HBoxContainer.new()
	controls.add_child(actions)
	publish = _action(actions, "Yayınla", _prepare.bind(false))
	download = _action(actions, "İndir ve düzenle", _prepare_download)
	change_difficulty = _action(actions, "Zorluğu değiştir", _prepare_difficulty)
	withdraw = _action(actions, "Yayından kaldır", _prepare.bind(true))
	layout.add_child(message)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(540, 65)
	_show_login()


func _field(parent: Control, caption: String, input: LineEdit, width: int) -> void:
	var column := VBoxContainer.new()
	parent.add_child(column)
	if input == level_name:
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := Label.new()
	label.text = caption
	column.add_child(label)
	input.custom_minimum_size.x = width
	column.add_child(input)


func _action(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func open(get_document: Callable, suggested_name: String) -> void:
	source = get_document
	initial_name = suggested_name.strip_edges().left(120).strip_edges()
	popup_centered(Vector2i(620, 540))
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
			message.text = "Kayıtlı oturum açılamadı. Yeniden giriş yap."
		elif await _renew():
			await _refresh()
		_lock(false)


func _logout() -> void:
	_show_login()
	if not Session.forget():
		message.text = "Kayıtlı oturum silinemedi. Dosya izinlerini kontrol et."


func _show_login() -> void:
	token = ""
	refresh_token = ""
	expires_at = 0
	remember.button_pressed = false
	loaded = false
	rows.clear()
	catalog.clear()
	pending.clear()
	password.clear()
	login.show()
	controls.hide()
	message.text = "İlk kayıtta e-postadaki bağlantıyla adresini doğrula, ardından giriş yap."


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
		message.text = "Bağlantı başlatılamadı."
		return null
	var response: Array = await http.request_completed
	if response[0] != HTTPRequest.RESULT_SUCCESS:
		message.text = "Bağlantı kesildi. Yeniden denemeden önce listeyi yenile."
		return null
	var code: int = response[1]
	if (code == 401 and token) or (code in [400, 401, 403] and path.ends_with("grant_type=refresh_token")):
		_logout()
		message.text = "Oturum sona erdi. Yeniden giriş yap."
	elif code == 409:
		message.text = "Sürüm değişti. Listeyi yenileyip tekrar dene."
	elif code == 429:
		message.text = "İstek sınırına ulaşıldı. Bir süre sonra tekrar dene."
	elif code < 200 or code >= 300:
		message.text = "Supabase isteği reddetti (%d). Giriş bilgilerini ve yetkini kontrol et." % code
	else:
		var result: Variant = JSON.parse_string(response[3].get_string_from_utf8())
		if result != null:
			return result
		message.text = "Sunucudan geçersiz yanıt geldi."
	return null


func _auth(signup: bool) -> void:
	if busy or email.text.strip_edges().is_empty() or password.text.length() < 6:
		message.text = "E-posta ve en az 6 karakterlik parola gir."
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
		message.text = "Bu hesapta yayın yetkisi yok." if allowed == false else error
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
		message.text = error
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
	rows.clear()
	catalog.clear()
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
			rows.clear()
			catalog.clear()
			_lock(false)
			return
		for row in page:
			last = int(row.n)
			rows[last] = row
			var state := "Yayında" if row.published else "Kaldırıldı"
			var index := catalog.add_item("%d   ·   %s   ·   v%d   ·   %s" % [last, row.title, row.revision, state])
			catalog.set_item_metadata(index, last)
		if page.size() < PAGE:
			break
	loaded = true
	next_number = last + 1
	_new_level()
	message.text = "%d kayıt. Mevcut bir bölümü değiştirmek için listeden seç." % rows.size()
	_lock(false)


func _new_level() -> void:
	if not loaded:
		return
	selected = 0
	catalog.deselect_all()
	number.editable = true
	number.text = str(next_number)
	level_name.text = initial_name
	_selection()


func _select_level(index: int) -> void:
	selected = catalog.get_item_metadata(index)
	number.editable = false
	number.text = str(selected)
	level_name.text = rows[selected].title
	_selection()


func _selection() -> void:
	if not loaded:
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


func _prepare_download() -> void:
	if busy or not loaded or token.is_empty() or download.disabled:
		return
	var row: Dictionary = rows[selected]
	pending = {"path": row.path}
	confirm.dialog_text = "%d · %s (v%d) indirilsin mi?\nAçık çalışma değişecek. Kaydedilmemiş düzenlemeler kaybolacak." % [selected, row.title, row.revision]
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
		message.text = "JSON boyutu %d bayt. Depolama sınırı 5 MB (5242880 bayt)." % bytes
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
			message.text = "Bölüm adını gir."
			return
		if label.length() > 120:
			message.text = "Bölüm adı %d karakter. En fazla 120 karakter kullan." % label.length()
			return
		var doc: Dictionary = source.call()
		if doc.is_empty() or doc.get("solutions", []).is_empty():
			message.text = "Önce Kutuları üret ve doğrula veya mevcut kutular için Sırayı doğrula seç."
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
			message.text = "Geçersiz bölüm. Açık çalışma korunuyor."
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
			message.text = "Bölüm %d · v%d · %s" % [args.num, revision, "Yayınlandı" if body else "Yayından kaldırıldı"]
	_lock(false)
