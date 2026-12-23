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
	shared_limit: int,
	per_slot := 0,
	frontiers: Dictionary = {}
) -> Array[Dictionary]:
	var assignments: Array[Dictionary] = []
	var reserved_sources := {}
	var carriers_by_slot := {}
	var outgoing := {}
	# Yükle dönen taşıyıcılar yeni kaynak atamalarını engellemez.
	var available_capacity := shared_limit
	for carrier in carriers:
		if not carrier is Dictionary:
			continue
		var slot_index := int(carrier.get("slot", -1))
		if not carrier.has("color"):
			carriers_by_slot[slot_index] = int(carriers_by_slot.get(slot_index, 0)) + 1
		if carrier.get("loaded", false):
			continue
		if per_slot == 0 or not carrier.get("released", false):
			available_capacity -= 1
			outgoing[slot_index] = outgoing.get(slot_index, 0) + 1
		if carrier.has("source"):
			reserved_sources[carrier["source"]] = true

	if available_capacity <= 0:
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
		if per_slot > 0:
			assignment_count = mini(assignment_count, per_slot - int(outgoing.get(slot_index, 0)))
		if assignment_count <= 0:
			continue
		var entry: Vector2i = exits[slot_index]
		var candidates: Variant
		if per_slot > 0:
			if not frontiers.has(entry):
				frontiers[entry] = GridPaths.Frontier.new(grid, entry)
			candidates = frontiers[entry].candidates(box.color)
		else:
			candidates = GridPaths.reachable_sources(grid, entry, box.get("color"), pit).map(
				func(item): return GridPaths.Frontier._key(0, item.position.x, item.position.y))
		for key: int in candidates:
			if assignment_count <= 0:
				break
			var source := GridPaths.Frontier.cell_of(key)
			# Paralel önizlemede yuva değişse bile kutular birbirinin kaynağını alamaz.
			if box.has("replay_targets") and box.replay_targets.get(source, 0) <= 0:
				continue
			if reserved_sources.has(source):
				continue
			reserved_sources[source] = true
			assignments.append({"slot": slot_index, "source": source})
			assignment_count -= 1
			available_capacity -= 1
	return assignments
