class_name BoxSlots
extends RefCounted

## Sırası gelen kutular ve etkin yuvalar. Bitmiş bir uç eşini yuvada bekler.
var columns: Array[Array] = []
var slots: Array[Variant] = []


## Son başarılı hamlede eski slotların yeni konumları ve seçilen sütunlar.
var moved := {}
var entered := {}
## `entered` ile aynı slotlar için kutunun sütundan çıktığı satır.
var entered_rows := {}


func _init(box_columns: Array = [], slot_count: int = 0) -> void:
	for column in box_columns:
		var queue: Array = column.duplicate(true)
		for i in range(queue.size() - 1, 0, -1):
			if queue[i].get("special_type") != "hidden_stack":
				continue
			var contents := queue.slice(i, i + int(queue[i].stack_size))
			var stack := {"special_type": "hidden_stack", "contents": contents, "show_count": queue[i].show_count}
			for key in ["special_type", "stack_size", "show_count", "special_fixed"]:
				contents[0].erase(key)
			for j in contents.size():
				queue.remove_at(i)
			queue.insert(i, stack)
		columns.append(queue)
	for _index in range(maxi(slot_count, 0)):
		slots.append(null)


func selection(index: int) -> Array:
	var ready := _front(index)
	return ready if ready.size() <= slots.count(null) else []


## Seçim için eksik en az slot sayısı. Öne gelmiş uygun kutu yoksa -1.
func missing_slots() -> int:
	var missing := -1
	for i in columns.size():
		var needed := _front(i).size()
		if needed > 0:
			needed = maxi(0, needed - slots.count(null))
			missing = needed if missing < 0 else mini(missing, needed)
	return missing


## Slot durumundan bağımsız olarak birlikte seçilecek sütunlar.
func _front(index: int) -> Array:
	if index < 0 or index >= columns.size() or columns[index].is_empty():
		return []
	var box: Variant = columns[index][0]
	if not box is Dictionary or int(box.get("remaining", 0)) <= 0:
		return []
	if box.has("key"):
		return []
	if box.get("special_type") != "linked_box":
		return [index]
	if not box.has("pair_id"):
		return []
	for other in [index - 1, index + 1]:
		if other < 0 or other >= columns.size() or columns[other].is_empty():
			continue
		var mate: Dictionary = columns[other][0]
		if mate.get("pair_id") == box.pair_id and mate.get("special_type") == "linked_box" and mate.remaining > 0:
			return [mini(index, other), maxi(index, other)]
	return []


func select_column(column_index: int) -> bool:
	var selected := selection(column_index)
	if selected.is_empty():
		return false
	var group := {}
	for column in selected:
		group[column] = 0
	_enter(group)
	return true


## PICK ile alınabilecek kutunun sütun ve satırı, bağlıysa eşininki de dahil. Alınamıyorsa boştur.
## Kilitli kutu alınabilir, kilidi açılır. Zaten jokersiz seçilebilen veya içeriği görünmeyen kutu geçerli hedef değildir.
func pick_group(column: int, row: int, visible_rows: int) -> Dictionary:
	if not _pickable(column, row, visible_rows) or row == 0 and not selection(column).is_empty():
		return {}
	var box: Dictionary = columns[column][row]
	var group := {column: row}
	if box.get("special_type") == "linked_box":
		for other in [column - 1, column + 1]:
			for other_row in visible_rows:
				if _pickable(other, other_row, visible_rows) and columns[other][other_row].get("pair_id") == box.get("pair_id"):
					group[other] = other_row
		if group.size() != 2:
			return {}
	return group if group.size() <= slots.count(null) else {}


func pick(column: int, row: int, visible_rows: int) -> bool:
	var group := pick_group(column, row, visible_rows)
	if group.is_empty():
		return false
	_enter(group)
	return true


func can_pick(visible_rows: int) -> bool:
	for column in columns.size():
		for row in mini(visible_rows, columns[column].size()):
			if not pick_group(column, row, visible_rows).is_empty():
				return true
	return false


func _pickable(column: int, row: int, visible_rows: int) -> bool:
	if column < 0 or column >= columns.size() or row < 0 or row >= mini(visible_rows, columns[column].size()):
		return false
	var box: Dictionary = columns[column][row]
	return box.get("remaining", 0) > 0 \
		and (row == 0 or box.get("special_type") != "hidden_box")


## Seçilen kutuları slotlara taşır. Bağlı çift yan yana iki slota girer.
func _enter(group: Dictionary) -> void:
	moved.clear()
	entered.clear()
	entered_rows.clear()
	var selected := group.keys()
	selected.sort()
	var start := slots.find(null)
	if selected.size() == 2:
		while start < slots.size() - 1 and (slots[start] != null or slots[start + 1] != null):
			start += 1
		if start == slots.size() - 1:
			start = 0
			for old in slots.size():
				if slots[old] == null:
					continue
				if old != start:
					moved[old] = start
					slots[start] = slots[old]
					slots[old] = null
				start += 1
	for column in selected:
		var row: int = group[column]
		entered[start] = column
		entered_rows[start] = row
		var box: Dictionary = columns[column].pop_at(row)
		if box.has("key"):
			box.erase("key")
			box.erase("special_type")
		slots[start] = box
		if row == 0:
			_open_stack(columns[column])
		start += 1


## Sütunlarda tepeye en yakın aynı renkli kutudan bir birim düşer. Biten kutu kalkar.
func drop_waiting(color: String) -> bool:
	var depth := 0
	for queue in columns:
		depth = maxi(depth, queue.size())
	for row in depth:
		for queue in columns:
			if row >= queue.size():
				continue
			var contents: Array = queue[row].get("contents", [queue[row]])
			for i in contents.size():
				if contents[i].get("color") != color:
					continue
				contents[i].remaining -= 1
				if contents[i].remaining == 0:
					_remove_waiting(queue, row, i)
				return true
	return false


## Rengin etkin, bekleyen ve gizli bütün kutularını kaldırır.
func remove_color(color: String) -> void:
	for queue in columns:
		for row in range(queue.size() - 1, -1, -1):
			var contents: Array = queue[row].get("contents", [queue[row]])
			for i in range(contents.size() - 1, -1, -1):
				if contents[i].get("color") == color:
					_remove_waiting(queue, row, i)
	for i in slots.size():
		if slots[i] is Dictionary and slots[i].color == color:
			var box: Dictionary = slots[i]
			slots[i] = null
			_unlink(box)


func _remove_waiting(queue: Array, row: int, index: int) -> void:
	var box: Dictionary
	if queue[row].has("contents"):
		box = queue[row].contents.pop_at(index)
		if queue[row].contents.is_empty():
			queue.remove_at(row)
	else:
		box = queue.pop_at(row)
	if row == 0:
		_open_stack(queue)
	_unlink(box)


## Eşi kalkan bağlı kutu sıradan bir kutu olur. Birimi bitmişse beklediği slot boşalır.
func _unlink(box: Dictionary) -> void:
	if not box.has("pair_id"):
		return
	for group in columns + [slots]:
		for item in group:
			if not item is Dictionary:
				continue
			for mate in item.get("contents", [item]):
				if mate.get("pair_id") == box.pair_id:
					mate.erase("pair_id")
					mate.erase("special_type")
	# Başka bir çiftin bekleyen ucu slotta kalır. Kalkarsa eşi hiç boşalamaz.
	for i in slots.size():
		if slots[i] is Dictionary and slots[i].remaining == 0 and not slots[i].has("pair_id"):
			slots[i] = null


## Ön sıradaki çekici sütundan alır. Slot kullanmaz. Çekiç yoksa boş sözlük döner.
func take_hammer(index: int) -> Dictionary:
	var queue := columns[index]
	if queue.is_empty() or queue[0].get("special_type") != "hammer":
		return {}
	var hammer: Dictionary = queue.pop_front()
	_open_stack(queue)
	return hammer


func _open_stack(queue: Array) -> void:
	if queue.is_empty() or queue[0].get("special_type") != "hidden_stack":
		return
	var contents: Array = queue[0].contents
	var next: Dictionary = contents.pop_front()
	if contents.is_empty():
		queue.pop_front()
	queue.push_front(next)


## Kutudan çıkan birimleri düşer. Son birim çıktığında slot boşalır.
func deliver(slot_index: int, character_count: int = 1) -> bool:
	if slot_index < 0 or slot_index >= slots.size() or character_count <= 0:
		return false
	var box: Variant = slots[slot_index]
	if not box is Dictionary:
		return false
	var remaining := int(box.get("remaining", 0))
	if remaining <= 0 or character_count > remaining:
		return false
	remaining -= character_count
	if box.has("pair_id"):
		box.remaining = remaining
		for other in [slot_index - 1, slot_index + 1]:
			if other >= 0 and other < slots.size() and slots[other] != null and slots[other].get("pair_id") == box.pair_id:
				if remaining == 0 and slots[other].remaining == 0:
					slots[other] = null
					slots[slot_index] = null
				break
	elif remaining == 0:
		slots[slot_index] = null
	else:
		box["remaining"] = remaining
	return true


func has_waiting_boxes() -> bool:
	return columns.any(func(column: Array) -> bool: return not column.is_empty())


func has_selectable_box() -> bool:
	for i in columns.size():
		if not selection(i).is_empty():
			return true
	return false
