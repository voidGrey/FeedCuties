extends PanelContainer
## İlerlemeyi oyuncunun seçtiği bir JSON dosyasına yazar ve oradan geri yükler.
## Uygulama kaldırılınca silinmeyen tek yer, oyuncunun sistem dosya seçicisinde gösterdiği konumdur.

const FILE_NAME := "feedcuties-kayit.json"
const FILTERS := ["*.json ; JSON ; application/json"]
const LIMIT := 1048576

var _account: Node
var _picked := ""


func _ready() -> void:
	%Export.pressed.connect(_pick.bind(true))
	%Import.pressed.connect(_pick.bind(false))
	%Confirm.confirmed.connect(func(): load_from(_picked))
	visibility_changed.connect(func(): %Status.text = "")


func setup(account: Node) -> void:
	_account = account


func save_to(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	var ok := file != null and file.store_string(_account.export_save())
	if ok:
		file.flush()
		ok = file.get_error() == OK
	%Status.text = "Kayıt yedeklendi." if ok else "Yedek yazılamadı."


func load_from(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	var ok: bool = file != null and file.get_length() <= LIMIT and _account.import_save(file.get_as_text())
	%Status.text = "Kayıt geri yüklendi." if ok else "Bu dosyadan kayıt yüklenemedi."


func _pick(saving: bool) -> void:
	var mode := DisplayServer.FILE_DIALOG_MODE_SAVE_FILE if saving else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE
	var error := ERR_UNAVAILABLE
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		error = DisplayServer.file_dialog_show("Kayıt yedeği", "", FILE_NAME if saving else "", false,
				mode, FILTERS, _on_picked.bind(saving))
	if error != OK:
		%Status.text = "Bu cihazda dosya seçici açılamadı."


func _on_picked(chosen: bool, paths: PackedStringArray, _filter: int, saving: bool) -> void:
	if not chosen or paths.is_empty():
		return
	if saving:
		save_to(paths[0])
	else:
		_picked = paths[0]
		%Confirm.popup_centered()
