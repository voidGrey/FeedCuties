class_name LevelSession
extends RefCounted

const SlotModel = preload("res://src/core/box_slots.gd")
const Assignment = preload("res://src/core/target_assignment.gd")
const CarrierRules = preload("res://src/core/carriers.gd")

var grid: Array
var pit: Vector2i
var exits: Array
var shared_limit: int
var boxes: BoxSlots
var carriers: Array[Dictionary] = []
var slot_order: Array[int] = []
var _next_carrier_id: int = 1


func _init(
	initial_grid: Array = [],
	pit_cell: Vector2i = Vector2i(-1, -1),
	box_columns: Array = [],
	slot_count: int = 0,
	slot_exits: Array = [],
	carrier_limit: int = 0
) -> void:
	grid = initial_grid
	pit = pit_cell
	boxes = SlotModel.new(box_columns, slot_count)
	exits = slot_exits.duplicate()
	shared_limit = maxi(carrier_limit, 0)


func select_column(column_index: int) -> bool:
	var empty_slot: int = boxes.slots.find(null)
	if not boxes.select_column(column_index):
		return false
	slot_order.erase(empty_slot)
	slot_order.append(empty_slot)
	_reassign_targets()
	return true


func collect_source(carrier_id: Variant) -> bool:
	if not CarrierRules.collect_source(grid, carriers, boxes.slots, carrier_id):
		return false
	_reassign_targets()
	return true


func deliver_to_pit(carrier_id: Variant) -> bool:
	if not CarrierRules.deliver_to_pit(carriers, boxes, carrier_id):
		return false
	for slot_index in range(boxes.slots.size()):
		if boxes.slots[slot_index] == null:
			slot_order.erase(slot_index)
	_reassign_targets()
	return true


func _reassign_targets() -> void:
	var assignments := Assignment.assign_targets(
		grid, pit, boxes.slots, exits, slot_order, carriers, shared_limit
	)
	for assignment in assignments:
		carriers.append({
			"id": _next_carrier_id,
			"slot": assignment["slot"],
			"source": assignment["source"],
		})
		_next_carrier_id += 1
