extends Control
## Sorting desk inside the live district. Opening the phone never suspends work.
const Shift := preload("res://game/itch/shift.gd")
const ITEMS := preload("res://game/assets/ui/hotbar.png")
const GOLD := Color("#ffcf65")
const DESK := preload("res://game/assets/district_a/textures/wood_albedo.png")
const Flash := preload("res://game/ui/market_flash.gd")
const INK := Color("#2b2926")
const RUBY := Color("#9b3423")
const CREAM := Color("#fff3d9")
const MINT := Color("#59e3be")
const PAPER := Color("#fff6df")
const RED := Color("#ff9682")
const NAVY := Color("#121d2c")
const GRAVITY := 1150.0
const FLIGHT := 0.85
var print_font := SystemFont.new()
var run := Shift.new()
var hud: CanvasLayer
var browsing := false
var clock: Label
var stamp: Label
var status: Label
var feedback: Label
var bulletin: Label
var back: Button
var pos := Vector2.ZERO
var velocity := Vector2.ZERO
var flight_time := 0.0
var latest := {}


func setup(owner_hud: CanvasLayer) -> void:
	hud = owner_hud
	print_font.font_names = PackedStringArray(["Georgia","Noto Serif","Times New Roman","DejaVu Serif"])
	print_font.font_weight = 800
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	render()


func now() -> float:
	return (hud.player.day_number - 1) * 1440.0 + hud.player.game_minutes


func label_at(text: String, x: int, y: int, w: int, px: int, color := PAPER) -> Label:
	var label: Label = hud._make_label("", px, color, hud.font_bold)
	if run.phase != Shift.Phase.WORK:
		label.add_theme_color_override("font_color", RUBY if color in [GOLD,RUBY] else INK)
	label.position = Vector2(x,y)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size.x = w
	add_child(label)
	label.text = text
	return label


func button(text: String, x: int, y: int, w: int, action: Callable) -> Button:
	var b: Button = hud._make_button(text, 17, 52)
	b.position = Vector2(x,y)
	b.size = Vector2(w,52)
	var plain := text == tr("POST_CANCEL")
	var ink := Color("#205348")
	if plain:
		ink = INK
	if run.phase == Shift.Phase.WORK or browsing:
		ink = CREAM

	for state in ["normal","hover","pressed","hover_pressed"]:
		var active: bool = state != "normal"
		var style: StyleBoxFlat = hud._flat_style(ink if active else Color.TRANSPARENT,1,ink,0 if plain else 2)
		if plain:
			style.border_width_bottom = 1
		b.add_theme_stylebox_override(state,style)
		var key: String = "font_color" if state == "normal" else "font_"+state+"_color"
		b.add_theme_color_override(key,(INK if ink == CREAM else CREAM) if active else ink)
	b.add_theme_font_size_override("font_size",19 if plain else 21)
	b.add_theme_font_override("font",print_font)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(action)
	add_child(b)
	return b


func begin() -> void:
	if run.phase != Shift.Phase.OFFER:
		return
	run.begin(now())
	hud.post_restock = run.start + Shift.RESTOCK
	render()


func leave() -> void:
	if browsing:
		return_to_work()
	elif run.phase == Shift.Phase.WORK:
		if not run.in_flight:
			run.advance(now())
			run.finish_early()
			finish()
	else:
		hud.close_post_counter()


func finish() -> void:
	run.settle(hud.player)
	render()


func show_phone(screen: String) -> void:
	if run.phase != Shift.Phase.WORK or browsing:
		return
	browsing = true
	if not latest.is_empty():
		for i in hud._stocks.size():
			if hud._stocks[i].sym == latest.sym:
				hud._selected_stock_idx = i
				break
	hud.open_phone_app(screen)
	if screen == "news":
		hud._news_scroll.scroll_vertical = 0
	render()


func return_to_work() -> void:
	browsing = false
	hud.phone_panel.hide()
	hud._trade_dim.hide()
	render()


func announce(event: Dictionary) -> void:
	if run.phase != Shift.Phase.WORK:
		return
	latest = event
	if not browsing:
		hud._play_ui_sfx("sms_notify", -6.0)
		Input.start_joy_vibration(0, .25, .45, .3)


func render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	queue_redraw()
	if browsing:
		back = button("",20,4,570,return_to_work)
		if run.phase == Shift.Phase.WORK:
			status = label_at("",78,192,455,20)
			feedback = label_at("",525,194,238,18,MINT)
			bulletin = label_at("",146,558,565,20)
		else:
			label_at(tr("POST_PAID") % [run.hits,Shift.RATE,run.wages],80,375,690,24)
		return
	if run.phase == Shift.Phase.WORK:
		label_at(tr("POST_NAME"),178,58,430,28)
		clock = label_at("",605,62,300,22,GOLD)
		button(tr("POST_STOP"),913,53,195,leave)
		status = label_at("",178,127,550,23)
		feedback = label_at("",735,131,385,18,MINT)
		bulletin = label_at("",262,604,562,20)
		button("[N]  MarginNews",855,593,250,show_phone.bind("news"))
		button("[P]  TradeX",855,655,250,show_phone.bind("invest"))
		return
	var offer := run.phase == Shift.Phase.OFFER
	label_at(tr("POST_NAME" if offer else "POST_SLIP"),177,53,750,39).add_theme_font_override("font",print_font)
	stamp = label_at(hud._get_formatted_clock(),982,72,150,21,RUBY)
	if offer:
		label_at(tr("POST_SORT"),176,168,920,32)
		label_at(tr("POST_GUIDE"),176,252,900,22)
		label_at(tr("POST_RATE") % [Shift.RATE, Shift.COUNT * Shift.RATE],176,370,950,25,RUBY)
		label_at(tr("POST_HINT"),176,495,916,21)
		button(tr("POST_ACCEPT"),176,645,280,begin)
		button(tr("POST_CANCEL"),842,645,250,leave)
	else:
		label_at(tr("POST_HITS") % [run.hits,Shift.COUNT],176,165,920,32)
		label_at(tr("POST_MISSES") % [run.results.count(Shift.Outcome.WRONG),run.results.count(Shift.Outcome.LATE),run.results.count(Shift.Outcome.LEFT)],176,252,940,20)
		label_at(tr("POST_PAID") % [run.hits,Shift.RATE,run.wages],176,363,945,26,RUBY)
		clock = label_at("",176,502,945,22)
		button(tr("POST_LEAVE"),176,645,300,leave)


func belt_position(age: float) -> Vector2:
	return Vector2(223 + 834 * age / Shift.TRAVEL, 500)


func _gui_input(event: InputEvent) -> void:
	if browsing or run.phase != Shift.Phase.WORK or run.in_flight:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not Rect2(140,201,1000,220).has_point(event.position):
			return
		var t := now()
		# Ignore a click targeting a parcel that just expired between frames.
		if run.age(t) >= Shift.TRAVEL or not run.launch(t):
			return
		pos = belt_position(run.age(t))
		flight_time = 0
		velocity = (Vector2(event.position.x,305)-pos)/FLIGHT - Vector2.DOWN * GRAVITY * FLIGHT * .5


func lane_at(x: float) -> int:
	for i in 3:
		if absf(x - (340+i*300)) < 112:
			return i
	return -1


func _process(delta: float) -> void:
	if not browsing and run.phase != Shift.Phase.WORK:
		stamp.text = hud._get_formatted_clock()
	if run.phase == Shift.Phase.OFFER:
		return
	var t := now()
	if run.phase == Shift.Phase.WORK:
		if run.in_flight:
			var step := minf(delta,FLIGHT-flight_time)
			flight_time += step
			pos += velocity * step + Vector2.DOWN * GRAVITY * step * step * .5
			velocity.y += GRAVITY * step
			if flight_time >= FLIGHT:
				run.land(lane_at(pos.x))
				hud._play_ui_sfx("ui_click" if run.results.back() == Shift.Outcome.CORRECT else "box_drop")
		run.advance(t)
		if run.phase == Shift.Phase.RESULT:
			finish()
		queue_redraw()
	if browsing:
		back.text = tr("POST_BACK") % [run.done,Shift.COUNT,run.wages] if run.phase == Shift.Phase.WORK else tr("POST_RECEIPT") % run.wages
	elif run.phase == Shift.Phase.RESULT:
		clock.text = tr("POST_NEXT") % ceili(hud.post_restock-t) if hud.post_restock > t else tr("POST_READY")
	else:
		clock.text = tr("POST_TOTAL") % [hud._get_formatted_clock(),run.wages]
	if run.phase != Shift.Phase.WORK:
		return
	var age := run.age(t)
	if age < 0:
		status.text = tr("POST_WAIT") % ["ABC"[run.lanes[run.done]], -age]
	elif run.in_flight:
		status.text = tr("POST_FLY") % (run.done+1)
	else:
		status.text = tr("POST_LANE") % [run.done+1,"ABC"[run.lanes[run.done]],Shift.TRAVEL-age]
	if run.done:
		var result: int = run.results.back()
		feedback.text = tr(["POST_GOOD","POST_WRONG","POST_LATE"][result])
		feedback.add_theme_color_override("font_color", MINT if result == Shift.Outcome.CORRECT else RED)
	if latest.is_empty():
		bulletin.text = tr("POST_FREE")
	else:
		var price: float = hud.market.price_of(latest.sym)
		var change := (price / float(latest.price)-1.) * 100.
		bulletin.text = "%s   %s   $%.2f   %+.2f%%\n%s" % [hud.SpotMarket.time_label(latest.at), latest.sym, price, change, tr("TX_"+str(latest.id))]


func plate(x: float,y: float,w: float,h: float,c: Color,r := 10) -> void:
	draw_style_box(hud._flat_style(c,r),Rect2(x,y,w,h))


func _draw() -> void:
	draw_texture_rect(DESK,Rect2(Vector2.ZERO,size),false,Color("#674736"))
	if browsing:
		draw_rect(Rect2(12,0,586,60),NAVY)
		if run.phase == Shift.Phase.RESULT:
			draw_rect(Rect2(50,333,700,110),CREAM)
			return
		draw_rect(Rect2(50,174,700,65),NAVY)
		draw_rect(Rect2(50,532,700,134),NAVY)
		_draw_belt(Transform2D(0.0, Vector2(.7,.7),0.0,Vector2(-48,110)))
		return
	if run.phase != Shift.Phase.WORK:
		draw_set_transform(Vector2(640,390),-.025)
		draw_rect(Rect2(-498,-337,1024,699),Color("#19100bbb"))
		draw_rect(Rect2(-510,-345,1020,689),Color("#c5b99a"))
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(128,38,1024,688),Color("#f2e8cf"))
		draw_line(Vector2(176,119),Vector2(1104,119),INK,4)
		draw_line(Vector2(176,126),Vector2(1104,126),INK,1)
		draw_line(Vector2(128,453),Vector2(1152,453),Color("#b8a78e"),2)
		draw_line(Vector2(128,456),Vector2(1152,456),Color("#fff8e7"),3)
		draw_dashed_line(Vector2(176,625),Vector2(1104,625),INK,1,5)
		return
	draw_rect(Rect2(140,38,1000,160),Color("#231b16cc"))
	draw_rect(Rect2(140,575,1000,150),Color("#231b16cc"))
	_draw_belt(Transform2D.IDENTITY)


func _draw_belt(view: Transform2D) -> void:
	draw_set_transform_matrix(view)
	plate(140,201,1000,371,Color("#10283c"))
	for i in 24:
		var x := 141+i*41
		plate(x,432,34,126,Color("#294256"),8)
		plate(x+4,438,4,112,Color("#38576a"),2)
	# Chain markings visibly travel at the parcel speed.
	for i in 14:
		var mark := fmod(now() * 834 / Shift.TRAVEL, 70.0)
		plate(145+i*70+mark,562,14,3,Color("#7593a7"),1)
	for i in Shift.COUNT:
		var color := Color("#49667b")
		if i < run.done:
			color = MINT if run.results[i] == Shift.Outcome.CORRECT else RED
		elif i == run.done:
			color = GOLD
		plate(179+116*i,185,109,7,color,3)
	for i in 3:
		var x := 340+i*300
		var color: Color = [MINT,GOLD,RED][i]
		plate(x-115,248,230,145,color.darkened(.4),17)
		plate(x-123,240,246,117,color,17)
		plate(x-113,250,226,95,Color("#081928"),11)
		plate(x-42,365,84,11,INK,5)
		draw_string(hud.font_black,Vector2(x-20,319),"ABC"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,55,color)
	if latest.is_empty():
		draw_texture_rect_region(ITEMS,Rect2(162,604,86,86),Rect2(0,512,512,512))
	else:
		draw_texture_rect(Flash.sticker(latest.id),Rect2(162,604,86,86),false)
	var age := run.age(now())
	if run.done+1 < Shift.COUNT and age >= Shift.INTERVAL:
		_draw_parcel(view,belt_position(age-Shift.INTERVAL),run.lanes[run.done+1],0,Color("#aaaab7"))
		draw_set_transform_matrix(view)
	if not run.in_flight:
		if age < 0:
			return
		pos = belt_position(age)
		var aim := get_local_mouse_position()
		if not browsing and Rect2(140,201,1000,220).has_point(aim):
			var destination := Vector2(aim.x,305)
			for j in range(1,13):
				var f := j / 13.0
				var p := pos.lerp(destination,f) - Vector2.DOWN * GRAVITY * FLIGHT * FLIGHT * f * (1-f) * .5
				draw_circle(p,3,CREAM)
			draw_circle(destination,10,CREAM,false,2)
	_draw_parcel(view,pos,run.lanes[run.done],velocity.x*.00035 if run.in_flight else 0.)


func _draw_parcel(view: Transform2D, point: Vector2, lane: int, angle: float, tint := Color.WHITE) -> void:
	draw_set_transform_matrix(view * Transform2D(angle,point))
	draw_texture_rect_region(ITEMS,Rect2(-65,-65,130,130),Rect2(0,512,512,512),tint)
	draw_circle(Vector2(17,15),18,NAVY)
	draw_string(hud.font_black,Vector2(9,23),"ABC"[lane],HORIZONTAL_ALIGNMENT_LEFT,-1,22,PAPER)


func snapshot() -> Dictionary:
	# A receipt is already paid. Only an unfinished batch needs reopening.
	if run.phase != Shift.Phase.WORK:
		return {}
	return {
		"start":run.start, "lanes":run.lanes, "results":run.results,
		"flying":run.in_flight, "pos":pos, "velocity":velocity,
		"flight_time":flight_time, "latest":latest,
	}


func restore(data: Dictionary) -> void:
	run.phase = Shift.Phase.WORK
	run.start = data.start
	run.lanes.assign(data.lanes)
	run.results.assign(data.results)
	run.hits = run.results.count(Shift.Outcome.CORRECT)
	run.in_flight = data.flying
	pos = data.pos
	velocity = data.velocity
	flight_time = data.flight_time
	latest = data.latest
	render()
