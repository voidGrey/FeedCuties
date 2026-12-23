extends RefCounted

## İndirilen bölüm dosyalarının önbelleği, küçük resimleri ve denetimi.
## Depodaki yol her sürümde değiştiği için önbellekteki dosya eskimez.
const Codec := preload("res://src/core/level_json.gd")
const Generator := preload("res://tools/map_generator/generator.gd")
const Server := preload("res://src/supabase.gd")
var directory := "user://level-cache"


func read(path: String) -> Dictionary:
	var file := directory.path_join(path)
	if not Server.valid_level_path(path) or not FileAccess.file_exists(file):
		return {}
	return Codec.decode(JSON.parse_string(FileAccess.get_file_as_string(file)))


func store(path: String, raw: Variant) -> void:
	if not Server.valid_level_path(path) or DirAccess.make_dir_recursive_absolute(directory) != OK:
		return
	var file := FileAccess.open(directory.path_join(path), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(raw))


## Katalogda artık bulunmayan sürümleri siler.
func prune(paths: Array) -> void:
	if not DirAccess.dir_exists_absolute(directory):
		return
	for name in DirAccess.get_files_at(directory):
		if Server.valid_level_path(name) and name not in paths:
			DirAccess.remove_absolute(directory.path_join(name))


static func picture(doc: Dictionary, side: int) -> ImageTexture:
	var height: int = doc.cells.size()
	var width: int = doc.cells[0].size()
	var image := Image.create(maxi(width, height), maxi(width, height), false, Image.FORMAT_RGBA8)
	var corner := Vector2i(image.get_width() - width, image.get_height() - height) / 2
	for y in height:
		for x in width:
			var index: int = doc.cells[y][x]
			if index >= 0:
				image.set_pixelv(corner + Vector2i(x, y), Color(doc.palette[index]))
	image.resize(side, side, Image.INTERPOLATE_NEAREST if image.get_width() <= side else Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)


## Kayıtlı çözümleri oyun kurallarıyla oynatır. Kazandıran ilk sıra yeterlidir, boş metin sorunsuz demektir.
static func problem(doc: Dictionary) -> String:
	if doc.is_empty():
		return "Dosya bozuk veya eksik"
	var orders: Variant = doc.get("solutions")
	if not orders is Array or orders.is_empty():
		return "Kayıtlı çözüm yok"
	for order in orders:
		if order is Array and Generator.wins(doc, order):
			return ""
	return "Kayıtlı çözüm kazandırmıyor"
