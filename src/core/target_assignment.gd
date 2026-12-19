class_name TargetAssignment
extends RefCounted

## Assigns source targets in slot entry order. `slots` is indexed by slot;
## `slot_order` lists those indexes from earliest entry to latest. Each active
## box has `color` and `remaining` fields. `exits` is indexed by slot.
## Existing carriers have `slot`, `source`, and optional `loaded` fields.
static func assign_targets(
	grid: Array,
	pit: Vector2i,
	slots: Array,
	exits: Array,
	slot_order: Array[int],
	carriers: Array,
	shared_limit: int
) -> Array[Dictionary]:
	var assignments: Array[Dictionary] = []
	var reserved_sources := {}
	var carriers_by_slot := {}
	for carrier in carriers:
		if not carrier is Dictionary:
			continue
		var slot_index := int(carrier.get("slot", -1))
		carriers_by_slot[slot_index] = int(carriers_by_slot.get(slot_index, 0)) + 1
		if carrier.has("source"):
			reserved_sources[carrier["source"]] = true

	var available_capacity := maxi(shared_limit - carriers.size(), 0)
	if available_capacity == 0:
		return assignments

	for slot_index in slot_order:
		if available_capacity <= 0:
			break
		if slot_index < 0 or slot_index >= slots.size() or slot_index >= exits.size():
			continue
		var box: Variant = slots[slot_index]
		if not box is Dictionary:
			continue
		var remaining := int(box.get("remaining", 0))
		var box_capacity := remaining - int(carriers_by_slot.get(slot_index, 0))
		var assignment_count := mini(box_capacity, available_capacity)
		if assignment_count <= 0:
			continue
		var candidates := GridPaths.reachable_sources(grid, exits[slot_index], box.get("color"), pit)
		for candidate in candidates:
			if assignment_count <= 0:
				break
			var source: Vector2i = candidate["position"]
			if reserved_sources.has(source):
				continue
			reserved_sources[source] = true
			assignments.append({"slot": slot_index, "source": source})
			assignment_count -= 1
			available_capacity -= 1
	return assignments
