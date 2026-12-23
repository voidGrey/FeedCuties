extends Tree

## Katalogdaki bölümler. Satırlar sürüklenerek veya taşınarak yeniden sıralanır.
## Sıra yalnızca burada değişir, sunucuya yazmak pencerenin işidir.
signal picked(n: int)
signal order_changed

const Codec := preload("res://src/core/level_json.gd")
enum Column { NUMBER, NAME, DIFFICULTY, STATE, CHECK }
const HEADS := [["No.", 104], ["Bölüm", 0], ["Zorluk", 80], ["Durum", 92], ["Denetim", 190]]
const THUMB := 40
const MUTED := Color("8fa3ba")
const GOOD := Color("5df2a5")
const NOTICE := Color("ffcf5c")
const BAD := Color("ffb4a2")
## Katalog kayıtları, ekrandaki sırayla.
var rows := []
var selected := 0
var _pictures := {}
var _levels := {}
var _checks := {}


func _init() -> void:
	hide_root = true
	columns = HEADS.size()
	column_titles_visible = true
	select_mode = SELECT_ROW
	for i in HEADS.size():
		set_column_title(i, HEADS[i][0])
		set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
		set_column_expand(i, HEADS[i][1] == 0)
		set_column_custom_minimum_width(i, HEADS[i][1])
		set_column_clip_content(i, true)
	item_selected.connect(func():
		selected = get_selected().get_metadata(0)
		picked.emit(selected))


func present(next: Array) -> void:
	rows = next.duplicate()
	selected = 0
	_checks.clear()
	_rebuild()


## Kaydın dosyası indiğinde küçük resmi ve zorluğu gösterir.
func describe(n: int, doc: Dictionary, picture: Texture2D) -> void:
	_levels[_path(n)] = int(doc.get("difficulty", 0))
	_pictures[_path(n)] = picture
	_fill_row(n)


func report(n: int, text: String, good: bool) -> void:
	_checks[n] = [text, GOOD if good else BAD]
	_fill_row(n)


## Kayıtların bugünkü numaraları, ekrandaki sırayla.
func order() -> Array:
	return rows.map(func(row): return int(row.n))


func is_moved() -> bool:
	var now := order()
	return range(1, now.size()).any(func(i): return now[i - 1] > now[i])


## Yeni sıraya göre `index` satırının alacağı numara.
func number_at(index: int) -> int:
	var numbers := order()
	numbers.sort()
	return numbers[index]


## Yalnızca numarası değişen kayıtlar: bugünkü numaraları ve sürümleri.
func moved_rows() -> Array:
	var result := []
	for i in rows.size():
		if int(rows[i].n) != number_at(i):
			result.append(rows[i])
	return result


func move(from: int, to: int) -> void:
	to = clampi(to, 0, rows.size() - 1)
	if from == to or from < 0 or from >= rows.size():
		return
	rows.insert(to, rows.pop_at(from))
	_rebuild()
	order_changed.emit()


func move_selected(step: int) -> void:
	var at := index_of(selected)
	if at >= 0:
		move(at, at + step)


func index_of(n: int) -> int:
	return order().find(n)


func choose(n: int) -> void:
	selected = n
	var item := _item(n)
	if item:
		item.select(0)
		scroll_to_item(item)
	else:
		deselect_all()


func _path(n: int) -> String:
	return str(rows[index_of(n)].get("path", ""))


func _item(n: int) -> TreeItem:
	var at := index_of(n)
	return get_root().get_child(at) if at >= 0 and get_root() else null


func _rebuild() -> void:
	clear()
	var root := create_item()
	for row in rows:
		var item := create_item(root)
		item.set_metadata(0, int(row.n))
		item.custom_minimum_height = THUMB + 6
		item.set_icon_max_width(0, THUMB)
		_fill_row(int(row.n))
	if selected:
		var keep := _item(selected)
		if keep:
			keep.select(0)


func _fill_row(n: int) -> void:
	var item := _item(n)
	if not item:
		return
	var at := index_of(n)
	var row: Dictionary = rows[at]
	var next := number_at(at)
	item.set_text(Column.NUMBER, str(n) if next == n else "%d → %d" % [n, next])
	item.set_custom_color(Column.NUMBER, NOTICE if next != n else Color("cedded"))
	item.set_icon(Column.NUMBER, _pictures.get(_path(n)))
	item.set_text(Column.NAME, "%s   ·   v%d" % [row.title, row.revision])
	item.set_tooltip_text(Column.NAME, "Sürükleyerek sırasını değiştir.")
	var level: int = _levels.get(_path(n), -1)
	item.set_text(Column.DIFFICULTY, Codec.DIFFICULTIES[level] if level >= 0 else "…")
	item.set_text(Column.STATE, "Yayında" if row.published else "Kaldırıldı")
	item.set_custom_color(Column.STATE, GOOD if row.published else MUTED)
	var check: Array = _checks.get(n, ["", MUTED])
	item.set_text(Column.CHECK, check[0])
	item.set_tooltip_text(Column.CHECK, check[0])
	item.set_custom_color(Column.CHECK, check[1])


func _get_drag_data(at_position: Vector2) -> Variant:
	var item := get_item_at_position(at_position)
	if not item:
		return null
	var n: int = item.get_metadata(0)
	var preview := Label.new()
	preview.text = "  %s" % rows[index_of(n)].title
	set_drag_preview(preview)
	return {"level": n, "from": self}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var ours: bool = data is Dictionary and data.get("from") == self
	drop_mode_flags = DROP_MODE_INBETWEEN if ours else DROP_MODE_DISABLED
	return ours


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var from := index_of(data.level)
	var item := get_item_at_position(at_position)
	var to := rows.size()
	if item:
		to = item.get_index() + (1 if get_drop_section_at_position(at_position) > 0 else 0)
	# Satır yerinden çıkınca altındakiler bir yukarı kayar.
	move(from, to - 1 if to > from else to)
