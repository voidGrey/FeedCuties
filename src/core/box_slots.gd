class_name BoxSlots
extends RefCounted

## Sırası gelen kutular ve etkin yuvalar. Bitmiş bir uç eşini yuvada bekler.
var columns: Array[Array] = []
var slots: Array[Variant] = []


## Son başarılı hamlede eski slotların yeni konumları ve seçilen sütunlar.
var moved := {}
var entered := {}


func _init(box_columns: Array = [], slot_count: int = 0) -> void:
	for column in box_columns:
		columns.append(column.duplicate(true))
	for _index in range(maxi(slot_count, 0)):
		slots.append(null)


func selection(index: int) -> Array:
	if index < 0 or index >= columns.size() or columns[index].is_empty():
		return []
	var box: Variant = columns[index][0]
	if not box is Dictionary or int(box.get("remaining", 0)) <= 0 or not slots.has(null):
		return []
	if box.get("special_type") != "linked_box":
		return [index]
	if slots.count(null) < 2 or not box.has("pair_id"):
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
	moved.clear()
	entered.clear()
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
		entered[start] = column
		slots[start] = columns[column].pop_front()
		start += 1
	return true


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
