extends GutTest

class Downloads extends "res://src/level_downloads.gd":
	var calls := []
	var replies := []

	func _fetch(path: String) -> Variant:
		calls.append(path)
		return replies.pop_front()


var downloads: Downloads


func before_each() -> void:
	downloads = Downloads.new()
	downloads.directory = "user://pack-test-" + Crypto.new().generate_random_bytes(8).hex_encode()
	add_child_autofree(downloads)


func after_each() -> void:
	var dir := DirAccess.open(downloads.directory)
	if dir:
		for file in dir.get_files():
			dir.remove(file)
		DirAccess.remove_absolute(downloads.directory)


func row(n: int, revision := 1) -> Dictionary:
	return {"n": n, "revision": revision, "path": "%032x.json" % n}


func doc(title: String) -> Dictionary:
	return {"version": 1, "name": title, "palette": ["ff0000"], "cells": [[0]],
		"columns": [[{"color": 0, "remaining": 1}]], "slots": 1, "visible": 1}


func test_packs_only_prefetch_at_threshold() -> void:
	assert_eq(Downloads.packs(1), [1])
	assert_eq(Downloads.packs(89), [1])
	assert_eq(Downloads.packs(90), [1, 101])
	assert_eq(Downloads.packs(100), [1, 101])
	assert_eq(Downloads.packs(101), [101])
	assert_eq(Downloads.packs(189), [101])
	assert_eq(Downloads.packs(190), [101, 201])
	downloads.current = 89
	downloads.replies = [[], []]
	downloads.start()
	assert_true(downloads.calls[0].contains("n=gte.89&n=lte.100"))
	assert_true(downloads.complete(89))
	assert_true(downloads.calls[1].contains("n=gte.101&n=lte.200"))
	assert_false(downloads.complete(89))
	assert_true(downloads.complete(90))
	assert_eq(downloads.calls.size(), 2)


func test_partial_download_resumes_and_offline_restart_keeps_progress() -> void:
	var page := [row(1), row(2)]
	downloads.replies = [page, doc("Bir"), null]
	downloads.start()
	assert_true(downloads.failed)
	assert_eq(downloads.playable().name, "Bir")
	downloads.replies = [page, doc("İki")]
	await downloads.sync_levels()
	assert_eq(downloads.calls.size(), 5)
	assert_true(downloads.calls.back().ends_with(row(2).path))
	assert_true(downloads.complete(1))
	var offline := Downloads.new()
	add_child_autofree(offline)
	offline.directory = downloads.directory
	offline.replies = [null]
	offline.start()
	assert_eq(offline.current, 2)
	assert_eq(offline.playable().name, "İki")


func test_invalid_update_preserves_cache_and_withdrawal_removes_it() -> void:
	downloads.replies = [[row(1)], doc("Eski"), [row(1, 2)], {}, [row(1, 2)], doc("Yeni"), []]
	downloads.start()
	await downloads.sync_levels(true)
	assert_eq(downloads.playable().name, "Eski")
	await downloads.sync_levels(true)
	assert_eq(downloads.playable().name, "Yeni")
	await downloads.sync_levels(true)
	assert_true(downloads.playable().is_empty())


func test_reject_out_of_range_and_invalid_path() -> void:
	var bad := row(1)
	bad.path = "../bad.json"
	downloads.replies = [[row(101)], [bad]]
	downloads.start()
	assert_true(downloads.failed)
	await downloads.sync_levels()
	assert_true(downloads.failed)
	assert_eq(downloads.calls.size(), 2)


func test_win_advances_once_and_continue_opens_cached_level() -> void:
	downloads.replies = [[row(1), row(2)], doc("Bir"), doc("İki")]
	downloads.start()
	var game := preload("res://scenes/main.tscn").instantiate()
	game.campaign = downloads
	game.campaign_number = 1
	game.starting_level = downloads.playable()
	add_child_autofree(game)
	game.set_process(false)
	assert_true(game.play_column(0))
	game._advance_carriers(5.0)
	assert_eq(downloads.current, 2)
	game._refresh_boxes()
	assert_eq(downloads.current, 2)
	game.get_node("HUD/Result/Card/Content/Retry").pressed.emit()
	assert_eq(game.level_name, "İki")
	assert_eq(game.campaign_number, 2)
	assert_eq(downloads.calls.size(), 3)
