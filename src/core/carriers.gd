class_name Carriers
extends RefCounted

## Applies a pickup arrival notification to the carrier with the matching id.
## Carrier dictionaries keep their slot and id after pickup so later events can
## distinguish this delivery from a newly assigned carrier.
static func collect_source(
	grid: Array, carriers: Array, slots: Array, carrier_id: Variant
) -> bool:
	var carrier_index := -1
	if carrier_id == null:
		return false
	for index in range(carriers.size()):
		var candidate: Variant = carriers[index]
		if candidate is Dictionary and candidate.has("id") and candidate["id"] == carrier_id:
			carrier_index = index
			break
	if carrier_index < 0:
		return false
	var carrier: Dictionary = carriers[carrier_index]
	if carrier.get("loaded", false):
		return false
	var slot_index := int(carrier.get("slot", -1))
	if slot_index < 0 or slot_index >= slots.size():
		return false
	var box: Variant = slots[slot_index]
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
