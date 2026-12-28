extends RefCounted
## Persist values, never live nodes, UI callbacks or resource paths.
const Market := preload("res://game/trading/spot_market.gd")
const Shift := preload("res://game/itch/shift.gd")
const Forex := preload("res://game/trading/district_forex_session.gd")
const Fridge := preload("res://game/city/district_fridge.gd")
const Street := preload("res://game/city/district_street_shift.gd")

const PLAYER_FIELDS := [
	"cash", "day_number", "game_minutes", "hunger", "thirst", "bladder", "mood",
	"carried_item_id", "carried_item_label", "carried_item_meta", "bike_rental_meter",
	"active_waypoint", "active_waypoint_label",
]


static func capture(world: DistrictAWorld, player: RigTestPlayer, hud: GtaDistrictHUD) -> Dictionary:
	# A bed skip or a pause can occur between the physics and HUD ticks.
	var now := world._game_clock_minute()
	world.forex_session.advance_to(now)
	hud.market.advance_to(now, hud._check_stock_limits)
	world.fridge.initialize(now)
	var person := {
		"pos":player.global_position, "yaw":player.yaw, "pitch":player.pitch,
		"camera":player.camera_mode, "slot":player.active_hotbar_idx,
		"seated":player.is_seated, "seat":player._active_seat_xf, "seat_label":player.seated_label,
		"pc":player.seated_is_pc_desk, "stand":player.saved_stand_pos,
		"riding":player.is_riding_bike, "water":player.fp_viewmodel.water_liters,
	}
	for key in PLAYER_FIELDS:
		person[key] = player.get(key)
	var items := []
	for entry in world._world_items:
		var body: RigidBody3D = entry.body
		if not is_instance_valid(body) or body.is_queued_for_deletion():
			continue
		items.append({
			"id":entry.item_id, "label":entry.label, "meta":entry.meta, "tag":entry.tag.text,
			"offset":body.get_meta("tag_y_extra",0.0), "transform":body.global_transform,
			"frozen":body.freeze, "linear":body.linear_velocity, "angular":body.angular_velocity,
			"age":entry.age, "unboxed":entry.get("unbox_checked",false), "timer":entry.room101_timer,
			"landed":entry.landed_sfx_played,
		})
	var games = world.district_b.games
	return {
		"player":person, "weather":world.weather_mode, "interior":world.active_interior_id,
		"bike":world.rental_bike_node.global_transform, "cooldowns":world._action_cooldowns,
		"room":world.room_layout(), "fridge":world.fridge.items,
		"items":items, "order_index":world._order_stagger_idx,
		"litter_at":world._next_room_litter_at, "litter_spot":world._room_litter_spot,
		"street":world.street_shift.snapshot(), "restock":hud.post_restock,
		"post":hud.post_counter.snapshot() if hud.post_counter else {},
		"club":{"wagered":games.wagered, "returned":games.returned, "records":games.records, "rng":games.rng.state},
		"forex":world.forex_session.snapshot() if world.forex_session.has_session() else {},
		"market":hud.market.snapshot(), "selected":hud._selected_stock_idx, "sms":hud._sms_messages,
	}


static func restore_world(data: Dictionary, world: DistrictAWorld, player: RigTestPlayer) -> void:
	var person: Dictionary = data.player
	for key in PLAYER_FIELDS:
		player.set(key,person[key])
	player.fp_viewmodel.water_liters = person.water
	player.select_hotbar(person.slot)
	player.set_camera_mode(person.camera)
	world.set_waypoint_beacon(person.active_waypoint,person.active_waypoint_label)
	world.set_weather(data.weather)
	world.rental_bike_node.global_transform = data.bike
	world._action_cooldowns = data.cooldowns
	world._next_room_litter_at = data.litter_at
	world._room_litter_spot = data.litter_spot
	world._order_stagger_idx = data.order_index
	world.street_shift.restore(data.street)
	world.fridge.restore(data.fridge,world._game_clock_minute())
	if not data.forex.is_empty():
		world.forex_session.restore(data.forex)
	var games = world.district_b.games
	games.wagered = data.club.wagered
	games.returned = data.club.returned
	games.records.assign(data.club.records)
	games.rng.state = data.club.rng
	for item in data.items:
		var body := world.spawn_world_item(item.id,item.transform.origin,item.label,item.meta,item.frozen,Vector3.ZERO,item.tag)
		body.global_transform = item.transform
		body.set_meta("tag_y_extra",item.offset)
		body.linear_velocity = item.linear
		body.angular_velocity = item.angular
		var entry: Dictionary = world._world_items.back()
		entry.age = item.age
		entry.landed_sfx_played = item.landed
		entry.room101_timer = item.timer
		entry.unbox_checked = item.unboxed
	if not data.interior.is_empty():
		world.enter_shop_interior(data.interior,player,true)
	player.teleport_to(person.pos,person.yaw,person.pitch)
	if person.seated:
		player.sit_at_spot(person.seat,person.seat_label,person.pc)
		player.saved_stand_pos = person.stand
	elif person.riding:
		player.enter_motorbike(world.rental_bike_node)
	player.yaw = person.yaw
	player.pitch = person.pitch
	player.snap_camera_now()


static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in ["player","room","market","street","post","club","forex","cooldowns"]:
		if not data.get(key) is Dictionary:
			return false
	for key in ["items","fridge","sms"]:
		if not data.get(key) is Array:
			return false
	if not data.get("bike") is Transform3D or not data.bike.is_finite() or not data.get("interior") is String:
		return false
	if data.interior not in ["","mina_mart","coffee","tech247","diner","second_chance"]:
		return false
	if data.get("weather") not in ["clear","cloudy","rain"] or not data.get("restock") is float:
		return false
	if not data.get("litter_at") is float or not data.get("litter_spot") is int or not data.get("order_index") is int:
		return false
	var p: Dictionary = data.player
	if not p.has_all(PLAYER_FIELDS) or not p.has_all(["yaw","pitch","camera","slot","seated","seat","seat_label","pc","stand","riding","water"]):
		return false
	if not p.get("pos") is Vector3 or not p.pos.is_finite() or not p.active_waypoint is Vector3:
		return false
	if not p.cash is int or p.cash < 0 or not p.day_number is int or p.day_number < 1:
		return false
	if not p.game_minutes is float or not (p.game_minutes >= 0 and p.game_minutes < 1440):
		return false
	if p.camera not in [0,1,2] or p.slot not in [0,1,2] or not p.carried_item_meta is Dictionary:
		return false
	if not p.seat is Transform3D or not p.stand is Vector3 or not p.seat.is_finite() or not p.stand.is_finite():
		return false
	if not p.carried_item_id is String or not p.carried_item_label is String or not p.active_waypoint_label is String:
		return false
	for value in [p.yaw,p.pitch,p.water,p.bike_rental_meter]:
		if not value is float or not is_finite(value):
			return false
	for stat in [p.hunger,p.thirst,p.bladder,p.mood]:
		if not stat is float or not (stat >= 0 and stat <= 100):
			return false
	var now := (int(p.day_number)-1)*1440 + floori(p.game_minutes)
	if not _valid_market(data.market,now) or data.get("selected") not in range(Market.INSTRUMENTS.size()):
		return false
	if not data.forex.is_empty() and (not _valid_clock(data.forex.get("clock"),now) or not Forex.new().restore(data.forex)):
		return false
	if not data.room.get("theme") is Dictionary or not data.room.get("furniture") is Array:
		return false
	if not DistrictAWorld.ROOM101_WALL_THEMES.has(data.room.theme.get("wall")) or not DistrictAWorld.ROOM101_FLOOR_THEMES.has(data.room.theme.get("floor")):
		return false
	for item in data.room.furniture:
		if not item is Dictionary or not DistrictAWorld.FURN_CATALOG.has(item.get("id")) or not item.get("pos") is Array or item.pos.size() != 3:
			return false
	if data.fridge.size() > Fridge.CAPACITY:
		return false
	for item in data.fridge:
		if not item is Dictionary or not Fridge.FOODS.has(item.get("id")) or not item.get("expires") is int:
			return false
	for item in data.items:
		if not item is Dictionary or not item.has_all(["id","label","meta","tag","offset","frozen","linear","angular","age","unboxed","timer","landed"]):
			return false
		if not item.get("transform") is Transform3D or not item.transform.is_finite() or not item.meta is Dictionary:
			return false
	for msg in data.sms:
		if not msg is Dictionary or not msg.has_all(["sender","time","body","unread"]):
			return false
	if not data.club.has_all(["rng","records","returned","wagered"]) or not data.club.records is Array or data.club.records.size() != 6:
		return false
	var street: Dictionary = data.street
	if not street.has_all(["active","cleaned","remaining","paid_day"]) or not street.remaining is Array:
		return false
	var unique := {}
	for i in street.remaining:
		if i not in range(Street.SPOTS.size()) or unique.has(i):
			return false
		unique[i] = true
	if not street.cleaned is int or street.cleaned < 0 or street.cleaned > Street.SPOTS.size():
		return false
	if street.active and street.cleaned + unique.size() != Street.SPOTS.size():
		return false
	return data.post.is_empty() or _valid_batch(data.post)


static func _valid_batch(batch: Dictionary) -> bool:
	if not batch.has_all(["start","lanes","results","flying","pos","velocity","flight_time","latest"]):
		return false
	if not batch.lanes is Array or not batch.results is Array or batch.lanes.size() != Shift.COUNT or batch.results.size() >= Shift.COUNT:
		return false
	for lane in batch.lanes:
		if lane not in [0,1,2]:
			return false
	for outcome in batch.results:
		if outcome not in [Shift.Outcome.CORRECT,Shift.Outcome.WRONG,Shift.Outcome.LATE]:
			return false
	if not batch.pos is Vector2 or not batch.velocity is Vector2 or not batch.start is float:
		return false
	return batch.latest is Dictionary and (batch.latest.is_empty() or _valid_story(batch.latest))


static func _valid_story(event: Variant) -> bool:
	return event is Dictionary and event.has_all(["sym","at","price"]) and Market.IMPACT.has(event.get("id")) and event.price is float and event.price > 0


static func _valid_clock(clock: Variant, now: int) -> bool:
	# Weather presets can rewind the time of day. Both markets keep their
	# high-water marks so already executed trades and stories never replay.
	return clock is int and clock >= now and clock < now - now % Market.MINUTES + Market.MINUTES


static func _valid_market(m: Dictionary, now: int) -> bool:
	if not _valid_clock(m.get("minute"),now) or not m.get("instruments") is Array or m.instruments.size() != Market.INSTRUMENTS.size():
		return false
	if not m.get("rng") is Array or m.rng.size() != 3 or not m.get("bag") is Array or not m.get("scheduled") is Dictionary:
		return false
	for state in m.rng:
		if not state is int:
			return false
	for topic in m.bag:
		if not Market.LOCAL.has(topic):
			return false
	for key in ["pending","reactions"]:
		if not m.get(key) is Dictionary:
			return false
		for at in m[key]:
			if not at is int or at <= m.minute or not m[key][at] is Array:
				return false
			for story in m[key][at]:
				if not Market.IMPACT.has(story):
					return false
	if not m.get("headlines") is Array:
		return false
	for event in m.headlines:
		if not _valid_story(event):
			return false
	for i in m.instruments.size():
		var asset: Variant = m.instruments[i]
		if not asset is Dictionary or asset.get("sym") != Market.INSTRUMENTS[i].sym:
			return false
		if not asset.has_all(["price","sigma","day_open","flow","pressure","heat","shares","avg_cost","candles"]):
			return false
		if not asset.shares is int or asset.shares < 0 or not asset.price is float or not (asset.price > 0 and is_finite(asset.price)):
			return false
		for field in ["day_open","flow","heat","pressure","avg_cost","sigma"]:
			if not asset[field] is float or not is_finite(asset[field]):
				return false
		for field in ["stop","target"]:
			if asset.has(field) and (not asset[field] is int or asset[field] < 0):
				return false
		if not asset.candles is Array or asset.candles.size() != Market.HISTORY:
			return false
		for bar in asset.candles:
			if not bar is Dictionary or not bar.has_all(["o","h","l","c","at","news"]):
				return false
	return true
