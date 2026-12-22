class_name BoxSlots
extends RefCounted

## Manages waiting columns and active boxes. Each box is a dictionary with a
## positive "remaining" character count; other box data is preserved.
var columns: Array[Array] = []
var slots: Array[Variant] = []


func _init(box_columns: Array = [], slot_count: int = 0) -> void:
	for column in box_columns:
		columns.append(column.duplicate(true))
	for _index in range(maxi(slot_count, 0)):
		slots.append(null)


## Moves only the selected column's top box into the first empty slot.
func select_column(column_index: int) -> bool:
	if column_index < 0 or column_index >= columns.size():
		return false
	if columns[column_index].is_empty():
		return false
	var empty_slot := -1
	for slot_index in range(slots.size()):
		if slots[slot_index] == null:
			empty_slot = slot_index
			break
	if empty_slot < 0:
		return false
	var box: Variant = columns[column_index][0]
	if not box is Dictionary or int(box.get("remaining", 0)) <= 0:
		return false
	columns[column_index].pop_front()
	slots[empty_slot] = box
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
	if remaining == 0:
		slots[slot_index] = null
	else:
		box["remaining"] = remaining
	return true


func has_waiting_boxes() -> bool:
	return columns.any(func(column: Array) -> bool: return not column.is_empty())


func has_selectable_box() -> bool:
	for column in columns:
		if not column.is_empty() and column[0] is Dictionary and int(column[0].get("remaining", 0)) > 0:
			return true
	return false
