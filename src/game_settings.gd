extends Resource

@export_range(1, 60000, 1, "or_greater", "suffix:ms") var spawn_ms: int = 180:
	set(value):
		spawn_ms = maxi(1, value)
