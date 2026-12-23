class_name GridPaths
extends RefCounted

# JSON bölümlerinde tüm çıkışlar ve çukur aynı açık koridordadır.
# Kaynak alındığında yollar yalnızca kısalabilir. Her kullanılan giriş için
# yeni hücreden başlayarak yalnızca mesafesi değişen alanı tara.
# Arama ve zorluk ölçümü bu sınıfı her arıda kullandığı için veriler paketli dizilerdedir.
class Frontier:
	const UNREACHED := 2147483647
	var _width: int
	var _height: int
	var _distances := PackedInt32Array()
	# Renk başına sıralı kaynaklar. Her sayı mesafe, satır ve sütunu bu öncelikle taşır.
	var _sources := {}

	func _init(grid: Array = [], entry := Vector2i.ZERO) -> void:
		if grid.is_empty():
			return
		_height = grid.size()
		_width = grid[0].size()
		_distances.resize(_width * _height)
		_distances.fill(UNREACHED)
		_distances[entry.y * _width + entry.x] = 0
		_expand(grid, entry)

	func branch() -> Frontier:
		var copy := Frontier.new()
		copy._width = _width
		copy._height = _height
		copy._distances = _distances.duplicate()
		for color in _sources:
			copy._sources[color] = _sources[color].duplicate()
		return copy

	func opened(grid: Array, cell: Vector2i) -> void:
		var distance := distance_to(cell)
		if distance == UNREACHED:
			return
		for color in _sources:
			_drop(_sources[color], _key(distance, cell.x, cell.y))
		_expand(grid, cell)

	func distance_to(cell: Vector2i) -> int:
		return _distances[cell.y * _width + cell.x]

	func reached(cell: Vector2i) -> bool:
		return distance_to(cell) != UNREACHED

	func has_source(color: String, cell: Vector2i) -> bool:
		return reached(cell) and _sources.has(color) and _sources[color].has(_key(distance_to(cell), cell.x, cell.y))

	## Kaynakları mesafe, satır ve sütun sırasıyla verir. Hücreyi `cell_of` çözer.
	func candidates(color: String) -> PackedInt64Array:
		return _sources.get(color, PackedInt64Array())

	static func cell_of(key: int) -> Vector2i:
		return Vector2i(key & 0xffff, (key >> 16) & 0xffff)

	func counts() -> Dictionary:
		var result := {}
		for color in _sources:
			if not _sources[color].is_empty():
				result[color] = _sources[color].size()
		return result

	static func _key(distance: int, x: int, y: int) -> int:
		return (distance << 32) | (y << 16) | x

	static func _drop(keys: PackedInt64Array, key: int) -> void:
		var at := keys.bsearch(key)
		if at < keys.size() and keys[at] == key:
			keys.remove_at(at)

	func _expand(grid: Array, start: Vector2i) -> void:
		var queue := PackedInt32Array([start.y * _width + start.x])
		var head := 0
		while head < queue.size():
			var index := queue[head]
			head += 1
			var distance := _distances[index] + 1
			var x := index % _width
			var y := index / _width
			for side in 4:
				var nx := x + (int(side == 2) - int(side == 1))
				var ny := y + (int(side == 3) - int(side == 0))
				if nx < 0 or ny < 0 or nx >= _width or ny >= _height:
					continue
				var next := ny * _width + nx
				var old := _distances[next]
				if old <= distance:
					continue
				var cell: Variant = grid[ny][nx]
				if cell == null:
					_distances[next] = distance
					queue.append(next)
				elif cell is Dictionary:
					_distances[next] = distance
					if not _sources.has(cell.color):
						_sources[cell.color] = PackedInt64Array()
					var keys: PackedInt64Array = _sources[cell.color]
					if old != UNREACHED:
						_drop(keys, _key(old, nx, ny))
					var key := _key(distance, nx, ny)
					keys.insert(keys.bsearch(key), key)

## Grid cells are null when walkable, dictionaries with a "color" key for
## sources, and any other non-null value for an obstacle.
static func reachable_sources(
	grid: Array, exit_cell: Vector2i, color: Variant, pit: Vector2i
) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var approach_distances := _distances(grid, exit_cell, Vector2i(-1, -1), false)
	var returns := approach_distances if exit_cell == pit else _distances(grid, pit, Vector2i(-1, -1), false)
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
			var pit_distance := _nearest_neighbor_distance(grid, source, returns) + 1
			if pit_distance == 0:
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
	var distances := _distances(grid, start, cleared_source, true)
	if not distances.has(goal):
		return []
	return _route_from_distances(distances, start, goal)


## Finds one shortest route to a walkable four-direction neighbor of `source`.
static func route_to_source_neighbor(grid: Array, start: Vector2i, source: Vector2i) -> Array[Vector2i]:
	if not _inside(grid, start):
		return []
	var distances := _distances(grid, start, Vector2i(-1, -1), false)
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
	return _route_from_distances(distances, start, goal)


static func _route_from_distances(distances: Dictionary, start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = [goal]
	var cell := goal
	while cell != start:
		for neighbor in _neighbors(cell):
			if distances.get(neighbor, -1) == int(distances[cell]) - 1:
				cell = neighbor
				result.push_front(cell)
				break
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
