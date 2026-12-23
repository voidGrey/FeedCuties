extends VBoxContainer
## Tamamlanan bölümlerin resimlerini sergiler.

const Motion := preload("res://src/motion.gd")

@onready var _tiles: GridContainer = %Tiles
@onready var _viewer: ColorRect = %Viewer

var _shown: Array[int] = []


func _ready() -> void:
	%Close.pressed.connect(close_viewer)


func open(campaign: Node) -> void:
	var levels: Array[int] = campaign.completed()
	%Empty.visible = levels.is_empty()
	%Scroll.visible = not levels.is_empty()
	if levels == _shown:
		return
	_shown = levels
	for tile in _tiles.get_children():
		tile.free()
	for n in levels:
		# Uzun albüm ekranı dondurmasın diye karede bir resim çözülür.
		await get_tree().process_frame
		if _shown != levels or not is_inside_tree():
			return
		var picture: Image = campaign.picture(n)
		if picture:
			_add_tile(n, ImageTexture.create_from_image(picture))


func close_viewer() -> bool:
	var was_open := _viewer.visible
	_viewer.hide()
	return was_open


func _add_tile(n: int, texture: Texture2D) -> void:
	var tile: Button = %Tile.duplicate()
	tile.unique_name_in_owner = false
	tile.get_node("Rows/Picture").texture = texture
	tile.get_node("Rows/Caption").text = "Bölüm %d" % n
	tile.pressed.connect(_view.bind(n, texture))
	tile.show()
	_tiles.add_child(tile)
	Motion.bind_presses(_tiles)
	Motion.fade_in(tile)


func _view(n: int, texture: Texture2D) -> void:
	%Caption.text = "Bölüm %d" % n
	%Picture.texture = texture
	_viewer.show()
	Motion.fade_in(_viewer)
	Motion.pop(%Frame)
