class_name LevelOutcome
extends RefCounted

enum Result {
	CONTINUE,
	WIN,
	LOSS,
}


static func determine(
	remaining_resources: int,
	loads_in_transit: int,
	operations_active: bool,
	can_assign_target: bool,
	empty_slot_available: bool,
	selectable_box_available: bool,
	_joker_available: bool = false
) -> Result:
	if remaining_resources <= 0 and loads_in_transit <= 0:
		return Result.WIN

	if loads_in_transit > 0 or operations_active or can_assign_target:
		return Result.CONTINUE

	if remaining_resources > 0 and empty_slot_available and selectable_box_available:
		return Result.CONTINUE

	return Result.LOSS
