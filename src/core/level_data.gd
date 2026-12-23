class_name LevelData
extends RefCounted

const FIXED_EXAMPLE := {
	"name": "İlk lokma",
	"grid": [[null, null, {"color": "red"}, {"color": "blue"}]],
	"pit": Vector2i(0, 0),
	"columns": [[{"color": "red", "remaining": 1}], [{"color": "blue", "remaining": 1}]],
	"slot_count": 1,
	"exits": [Vector2i(1, 0)],
	"carrier_limit": 1,
}

const PLAYABLE_EXAMPLE := {
	"name": "Renkli kavşak",
	"grid": [
		[null, null, {"color": "red"}, {"color": "blue"}],
		[null, null, {"color": "red"}, {"color": "blue"}],
	],
	"pit": Vector2i(0, 0),
	"columns": [
		[{"color": "red", "remaining": 1}, {"color": "red", "remaining": 1}],
		[{"color": "blue", "remaining": 1}],
		[{"color": "blue", "remaining": 1}],
	],
	"slot_count": 2,
	"exits": [Vector2i(1, 0), Vector2i(1, 1)],
	"carrier_limit": 2,
}

static func create_session(level: Dictionary) -> LevelSession:
	var session := preload("res://src/core/level_session.gd").new(
		level["grid"].duplicate(true), level["pit"], level["columns"].duplicate(true),
		level["slot_count"], level["exits"].duplicate(), level["carrier_limit"],
		level.get("boards", []), level.get("machines", [])
	)
	session.per_slot = level.get("per_slot", 0)
	return session
