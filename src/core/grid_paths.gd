class_name GridPaths
extends RefCounted

## Grid cells are null when walkable, dictionaries with a "color" key for
## sources, and any other non-null value for an obstacle.
static func reachable_sources(
	grid: Array, exit_cell: Vector2i, color: Variant, pit: Vector2i
) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var approach_distances := _distances(grid, exit_cell, Vector2i(-1, -1), false)
	for y in range(grid.size()):
		var row: Array = grid[y]
		for x in range(row.size()):
			var source_cell: Variant = row[x]
			if not source_cell is Dictionary or source_cell.get("color") != color:
				continue
			var source := Vector2i(x, y)
			var approach_distance := _nearest_neighbor_distance(grid, source, approach_distances)
			if approach_distance < 0:
				continue
			var pit_distances := _distances(grid, source, source, true)
			var pit_distance: int = pit_distances.get(pit, -1)
			if pit_distance < 0:
				continue
			candidates.append({
				"position": source,
				"color": color,
				"distance": approach_distance,
				"pit_distance": pit_distance,
			})
	candidates.sort_custom(_source_precedes)
	return candidates


static func _source_precedes(a: Dictionary, b: Dictionary) -> bool:
	if a["distance"] != b["distance"]:
		return a["distance"] < b["distance"]
	var a_pos: Vector2i = a["position"]
	var b_pos: Vector2i = b["position"]
	return a_pos.y < b_pos.y or (a_pos.y == b_pos.y and a_pos.x < b_pos.x)


static func _nearest_neighbor_distance(
	grid: Array, source: Vector2i, distances: Dictionary
) -> int:
	var best := -1
	for neighbor in _neighbors(source):
		if not _inside(grid, neighbor):
			continue
		var distance: int = distances.get(neighbor, -1)
		if distance >= 0 and (best < 0 or distance < best):
			best = distance
	return best


static func _distances(
	grid: Array, start: Vector2i, cleared_source: Vector2i, clear_source: bool
) -> Dictionary:
	var distances := {start: 0}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for neighbor in _neighbors(current):
			if not _inside(grid, neighbor) or distances.has(neighbor):
				continue
			if neighbor != cleared_source or not clear_source:
				if grid[neighbor.y][neighbor.x] != null:
					continue
			distances[neighbor] = distances[current] + 1
			queue.append(neighbor)
	return distances


static func _neighbors(cell: Vector2i) -> Array[Vector2i]:
	return [cell + Vector2i.UP, cell + Vector2i.LEFT, cell + Vector2i.RIGHT, cell + Vector2i.DOWN]


static func _inside(grid: Array, cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < grid.size() and cell.x >= 0 and cell.x < grid[cell.y].size()
