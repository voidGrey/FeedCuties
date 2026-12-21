class_name Carriers
extends RefCounted

## Applies a pickup arrival notification to the carrier with the matching id.
## Carrier dictionaries keep their slot and id after pickup so later events can
## distinguish this delivery from a newly assigned carrier.
static func collect_source(
	grid: Array, carriers: Array, slots: Array, carrier_id: Variant
) -> bool:
	var carrier_index := _find_carrier_index(carriers, carrier_id)
	if carrier_index < 0:
		return false
	var carrier: Dictionary = carriers[carrier_index]
	if carrier.get("loaded", false):
		return false
	var slot_value: Variant = carrier.get("slot", -1)
	if not slot_value is int:
		return false
	var slot_index: int = slot_value
	if slot_index < 0 or slot_index >= slots.size():
		return false
	var box: Variant = carrier if carrier.has("color") else slots[slot_index]
	if not box is Dictionary:
		return false
	var source: Variant = carrier.get("source")
	if not source is Vector2i:
		return false
	if source.y < 0 or source.y >= grid.size():
		return false
	var row: Array = grid[source.y]
	if source.x < 0 or source.x >= row.size():
		return false
	var cell: Variant = row[source.x]
	if not cell is Dictionary or cell.get("color") != box.get("color"):
		return false
	row[source.x] = null
	carrier.erase("source")
	carrier["loaded"] = true
	return true


## Applies a pit arrival notification and removes the carrier after delivery.
## The carrier id remains the event identity, even if its slot is reused later.
static func deliver_to_pit(carriers: Array, slots: BoxSlots, carrier_id: Variant) -> bool:
	var carrier_index := _find_carrier_index(carriers, carrier_id)
	if carrier_index < 0:
		return false
	var carrier: Dictionary = carriers[carrier_index]
	if not carrier.get("loaded", false):
		return false
	var slot_value: Variant = carrier.get("slot", -1)
	if not slot_value is int:
		return false
	var slot_index: int = slot_value
	if not carrier.has("color") and not slots.deliver(slot_index):
		return false
	carriers.remove_at(carrier_index)
	return true


static func _find_carrier_index(carriers: Array, carrier_id: Variant) -> int:
	if carrier_id == null:
		return -1
	for index in range(carriers.size()):
		var candidate: Variant = carriers[index]
		if candidate is Dictionary and candidate.has("id") and candidate["id"] == carrier_id:
			return index
	return -1
