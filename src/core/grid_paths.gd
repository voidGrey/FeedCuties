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


## Returns the shortest four-direction route, including start and goal.
## `cleared_source` is treated as walkable after its carrier collects it.
static func route(
	grid: Array, start: Vector2i, goal: Vector2i, cleared_source: Vector2i = Vector2i(-1, -1)
) -> Array[Vector2i]:
	if not _inside(grid, start) or not _inside(grid, goal):
		return []
	var queue: Array[Vector2i] = [start]
	var previous: Dictionary = {start: start}
	var head := 0
	while head < queue.size() and not previous.has(goal):
		var current := queue[head]
		head += 1
		for neighbor in _neighbors(current):
			if not _inside(grid, neighbor) or previous.has(neighbor):
				continue
			if neighbor != cleared_source and grid[neighbor.y][neighbor.x] != null:
				continue
			previous[neighbor] = current
			queue.append(neighbor)
	if not previous.has(goal):
		return []
	var result: Array[Vector2i] = []
	var cell := goal
	while cell != start:
		result.push_front(cell)
		cell = previous[cell]
	result.push_front(start)
	return result


## Finds one shortest route to a walkable four-direction neighbor of `source`.
static func route_to_source_neighbor(grid: Array, start: Vector2i, source: Vector2i) -> Array[Vector2i]:
	if not _inside(grid, start):
		return []
	var distances := {start: 0}
	var previous: Dictionary = {start: start}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for neighbor in _neighbors(current):
			if not _inside(grid, neighbor) or distances.has(neighbor):
				continue
			if grid[neighbor.y][neighbor.x] != null:
				continue
			distances[neighbor] = int(distances[current]) + 1
			previous[neighbor] = current
			queue.append(neighbor)
	var goal := Vector2i(-1, -1)
	for neighbor in _neighbors(source):
		if not distances.has(neighbor):
			continue
		if goal.x < 0 or int(distances[neighbor]) < int(distances[goal]) or (
			int(distances[neighbor]) == int(distances[goal]) and (neighbor.y < goal.y or (neighbor.y == goal.y and neighbor.x < goal.x))
		):
			goal = neighbor
	if goal.x < 0:
		return []
	var result: Array[Vector2i] = []
	var cell := goal
	while cell != start:
		result.push_front(cell)
		cell = previous[cell]
	result.push_front(start)
	return result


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
