extends RefCounted
## Two generations per slot. Replace only the older copy after reading back
## a temporary file. A failed write cannot displace the last good generation.
const Snapshot := preload("res://game/save/campaign_snapshot.gd")
const FORMAT := 1
const MAGIC := 0x4d424159
const LIMIT := 8 * 1024 * 1024
const MANUAL := "manual"
const AUTO := "auto"

var folder: String
var sequence := 0
var latest := {}
var damaged := false
var blocked := false


func _init(path := "user://margin_bay") -> void:
	folder = path
	for slot in [MANUAL,AUTO]:
		for index in 2:
			var file := folder.path_join("%s-%d.sav" % [slot,index])
			if not FileAccess.file_exists(file):
				continue
			var entry := _read(file)
			if entry.is_empty():
				damaged = true
				continue
			sequence = maxi(sequence,entry.seq)
			if not latest.has(slot) or entry.seq > latest[slot].seq:
				latest[slot] = {"seq":entry.seq,"index":index}
	# Never auto-replace an unreadable profile with a fresh $420 spawn.
	blocked = blocked or (damaged and latest.is_empty())


func read(slot := "") -> Dictionary:
	if slot.is_empty():
		slot = MANUAL if latest.get(MANUAL,{}).get("seq",0) == sequence else AUTO
	if not latest.has(slot):
		return {}
	var file := folder.path_join("%s-%d.sav" % [slot,latest[slot].index])
	return _read(file).get("data",{})


func write(slot: String, data: Dictionary) -> Error:
	if blocked or slot not in [MANUAL,AUTO]:
		return ERR_UNAVAILABLE
	if not Snapshot.valid(data):
		return ERR_INVALID_DATA
	var err := DirAccess.make_dir_recursive_absolute(folder)
	if err != OK:
		return err
	# Binary variants retain integer event keys, 64-bit RNG states and transforms.
	# Object serialization/deserialization is never enabled.
	var bytes := var_to_bytes({"seq":sequence+1, "data":data})
	if bytes.is_empty() or bytes.size() > LIMIT:
		return ERR_INVALID_DATA
	var index := 1 - int(latest.get(slot,{}).get("index",1))
	var file := folder.path_join("%s-%d.sav" % [slot,index])
	var temp := file + ".tmp"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if not f:
		return FileAccess.get_open_error()
	f.store_32(MAGIC)
	f.store_32(FORMAT)
	f.store_buffer(_digest(bytes))
	f.store_buffer(bytes)
	f.flush()
	f.close()
	if _read(temp).get("seq") != sequence+1:
		return ERR_FILE_CANT_WRITE
	err = DirAccess.rename_absolute(temp,file)
	if err == OK:
		sequence += 1
		latest[slot] = {"seq":sequence,"index":index}
	return err


func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length() <= 40 or f.get_length() > LIMIT + 40 or f.get_32() != MAGIC:
		return {}
	if f.get_32() != FORMAT:
		blocked = true
		return {}
	var expected := f.get_buffer(32)
	var bytes := f.get_buffer(f.get_length()-40)
	if _digest(bytes) != expected:
		return {}
	var entry: Variant = bytes_to_var(bytes)
	if not entry is Dictionary or not entry.get("seq") is int or entry.seq < 1:
		return {}
	if not Snapshot.valid(entry.get("data")):
		return {}
	return entry


static func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var hash_context := HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	hash_context.update(bytes)
	return hash_context.finish()
