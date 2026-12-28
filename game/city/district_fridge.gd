extends RefCounted

const SAVE_PATH := "user://room101_fridge.json"
const CAPACITY := 9
const FOODS := {
	"pho_bo": {"name": "Phở bò", "tile": 0, "life": 420},
	"banh_mi": {"name": "Bánh mì", "tile": 1, "life": 720},
	"tra_sua": {"name": "Trà sữa", "tile": 2, "life": 980},
	"ga_ran": {"name": "Gà rán", "tile": 3, "life": 360},
}

var items: Array[Dictionary] = []
var _path: String
var _last_saved := -1
var campaign_managed := false


func _init(path := SAVE_PATH) -> void:
	_path = path


func initialize(now: int) -> void:
	if _last_saved >= 0:
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path)) if FileAccess.file_exists(_path) else null
	_last_saved = now
	if data is Dictionary and data.get("items") is Array:
		var saved := int(data.get("minute", now))
		var clock_reset := mini(now - saved, 0)
		for item: Variant in data.items:
			if item is Dictionary and FOODS.has(item.get("id")) and (item.get("expires") is float or item.get("expires") is int):
				items.append({"id": item.id, "expires": int(item.expires) + clock_reset})
			if items.size() >= CAPACITY:
				break
	else:
		items.assign([
			{"id": "pho_bo", "expires": now + 210},
			{"id": "banh_mi", "expires": now + 55},
			{"id": "tra_sua", "expires": now + 980},
		])
		_save(now)


func checkpoint(now: int) -> void:
	if _last_saved >= 0 and now - _last_saved >= 15 and not items.is_empty():
		_save(now)


func has_room() -> bool:
	return items.size() < CAPACITY


func store(id: String, now: int) -> void:
	items.append({"id": id, "expires": now + int(FOODS[id].life)})
	_save(now)


func remove(index: int, now: int) -> void:
	items.remove_at(index)
	_save(now)


func restore(contents: Array, now: int) -> void:
	items.assign(contents)
	_last_saved = now


func _save(now: int) -> void:
	if campaign_managed:
		_last_saved = now
		return
	var temp_path := _path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("Không lưu được ngăn mát Phòng 101.")
		return
	file.store_string(JSON.stringify({"minute": now, "items": items}))
	file.close()
	if DirAccess.rename_absolute(temp_path, _path) != OK:
		push_warning("Không cập nhật được ngăn mát Phòng 101.")
		return
	_last_saved = now
