extends GutTest

const Downloads := preload("res://src/level_downloads.gd")
const AlbumScene := preload("res://scenes/album.tscn")
const MosaicImage := preload("res://src/core/mosaic_image.gd")

var downloads: Downloads


func before_each() -> void:
	downloads = Downloads.new()
	downloads.directory = "user://album-test"
	add_child_autofree(downloads)
	for n in [1, 2, 4, 5]:
		var doc := {"version": 1, "name": "Bölüm", "palette": ["ff0000", "0000ff"], "cells": [[-1, -1, -1], [-1, 0, 1]],
			"columns": [[{"color": 0, "remaining": 1}, {"color": 1, "remaining": 1}]], "slots": 1, "visible": 1}
		assert_true(downloads._store(downloads._path(n), JSON.stringify(doc)))


func after_each() -> void:
	for file in DirAccess.get_files_at(downloads.directory):
		DirAccess.remove_absolute(downloads.directory + "/" + file)
	DirAccess.remove_absolute(downloads.directory)


func test_picture_crops_empty_cells() -> void:
	var image := MosaicImage.build([[-1, -1, -1], [-1, 0, 1]], ["ff0000", "0000ff"])
	assert_eq(image.get_size(), Vector2i(2, 1))
	assert_eq(image.get_pixel(0, 0), Color.RED)
	assert_eq(image.get_pixel(1, 0), Color.BLUE)


func test_album_lists_only_completed_levels_on_device() -> void:
	downloads.current = 5
	assert_eq(downloads.completed(), [4, 2, 1] as Array[int])
	var album := AlbumScene.instantiate()
	add_child_autofree(album)
	await album.open(downloads)
	var tiles := album.get_node("%Tiles")
	assert_eq(tiles.get_child_count(), 3)
	assert_eq(tiles.get_child(0).get_node("Rows/Caption").text, "Bölüm 4")
	tiles.get_child(0).pressed.emit()
	assert_true(album.get_node("%Viewer").visible)
	assert_true(album.close_viewer())
	assert_false(album.close_viewer())
	downloads.current = 6
	await album.open(downloads)
	assert_eq(tiles.get_child_count(), 4)


func test_album_explains_when_empty() -> void:
	var album := AlbumScene.instantiate()
	add_child_autofree(album)
	await album.open(downloads)
	assert_true(album.get_node("%Empty").visible)
	assert_false(album.get_node("%Scroll").visible)
