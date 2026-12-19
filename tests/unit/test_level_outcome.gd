extends GutTest


func test_last_load_in_transit_continues() -> void:
	assert_eq(_outcome(0, 1), LevelOutcome.Result.CONTINUE)


func test_last_delivery_wins() -> void:
	assert_eq(_outcome(0, 0), LevelOutcome.Result.WIN)


func test_joker_removing_last_resource_wins() -> void:
	assert_eq(_outcome(0, 0, false, false, false, false, true), LevelOutcome.Result.WIN)


func test_box_working_with_full_slots_continues() -> void:
	assert_eq(_outcome(2, 0, true, false, false, false), LevelOutcome.Result.CONTINUE)


func test_waiting_box_with_assignable_target_continues() -> void:
	assert_eq(_outcome(2, 0, false, true, false, false), LevelOutcome.Result.CONTINUE)


func test_stopped_game_requires_both_empty_slot_and_selectable_box() -> void:
	assert_eq(_outcome(2, 0, false, false, true, true), LevelOutcome.Result.CONTINUE)
	assert_eq(_outcome(2, 0, false, false, true, false), LevelOutcome.Result.LOSS)
	assert_eq(_outcome(2, 0, false, false, false, true), LevelOutcome.Result.LOSS)
	assert_eq(_outcome(2, 0, false, false, false, false), LevelOutcome.Result.LOSS)


func _outcome(
	resources: int,
	loads: int,
	active: bool = false,
	assignable: bool = false,
	empty_slot: bool = false,
	selectable_box: bool = false,
	joker: bool = false
) -> LevelOutcome.Result:
	return LevelOutcome.determine(resources, loads, active, assignable, empty_slot, selectable_box, joker)
