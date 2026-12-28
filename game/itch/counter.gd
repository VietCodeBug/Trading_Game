extends Control
## Standalone post-office playtest inside the Jobs app.
const Shift := preload("res://game/itch/shift.gd")
const ITEMS := preload("res://game/assets/ui/hotbar.png")
const GOLD := Color("#ffcf65")
const DESK := preload("res://game/assets/district_a/textures/wood_albedo.png")
var print_font := SystemFont.new()
const ART := preload("res://game/assets/ui/margin_bay_editorial.webp")
const INK := Color("#2b2926")
const RUBY := Color("#9b3423")
const CREAM := Color("#fff3d9")
const MINT := Color("#59e3be")
const PAPER := Color("#fff6df")
const RED := Color("#ff9682")
const NAVY := Color("#121d2c")
const START := Vector2(640, 508)
const GRAVITY := 1150.
var run: Shift
var hud: CanvasLayer
var amount := 20
var clock: Label
var pos := START
var velocity := Vector2.ZERO
var flying := false
var bounced := false
var reset_in := 0.
var feedback := ""
var elapsed := 0.

func setup(owner_hud: CanvasLayer, first: bool) -> void:
	hud = owner_hud
	print_font.font_names = PackedStringArray(["Georgia","Noto Serif","Times New Roman","DejaVu Serif"])
	print_font.font_weight = 800
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	get_tree().paused = true
	restart(first)

func restart(first: bool) -> void:
	run = Shift.new(first)
	amount = 20
	feedback = ""
	reset_box()
	render()

func label_at(text: String, x: int, y: int, w: int, px: int, color := PAPER) -> Label:
	var label: Label = hud._make_label(text, px, color, hud.font_bold)
	if run.phase != Shift.Phase.WORK:
		label.add_theme_color_override("font_color", RUBY if color in [GOLD,RUBY] else INK)
	label.position = Vector2(x,y)
	label.size.x = w
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label

func button(text: String, x: int, y: int, w: int, action: Callable, tint := MINT) -> void:
	var b: Button = hud._make_button(text, 17, 52)
	b.position = Vector2(x,y)
	b.size = Vector2(w,52)
	var plain := text in ["Thoát","Không cược"]
	var ink := RUBY if tint in [GOLD,RED] else Color("#205348")
	if plain or y == 507:
		ink = INK
	if run.phase == Shift.Phase.WORK:
		ink = CREAM
	var selected := y == 507 and tint == GOLD
	for state in ["normal","hover","pressed","hover_pressed"]:
		var active: bool = selected or state != "normal"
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

func leave() -> void:
	get_tree().paused = false
	queue_free()

func render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	queue_redraw()
	var phase := run.phase
	var masthead := "Margin Bay Post"
	if phase == Shift.Phase.WORK:
		masthead = "Bưu cục Margin Bay"
	elif phase == Shift.Phase.RESULT:
		masthead = "Phiếu thanh toán"
	label_at(masthead,177,53,550,41,CREAM).add_theme_font_override("font",print_font)
	clock = label_at("",743,73,260,22,GOLD)
	button("Thoát",1000,61,110,leave,RED)
	if phase == Shift.Phase.WORK:
		label_at("Kiện %d / 8     →     Ô %s" % [run.done+1, "ABC"[run.lanes[run.done]]], 174, 132, 540, 30)
		label_at("Công  $%d     •     Đúng  %d" % [run.wages, run.hits], 822, 144, 310, 18, MINT)
		label_at("Rê chuột để ngắm • Nhấn chuột trái để ném vào ô ghi trên kiện", 174, 595, 930, 18)
		if run.ringing() and not flying:
			button("Điện thoại rung   ·   Xem manh mối   /   %s" % ("Miễn phí" if run.tutorial else "−$3"), 174, 646, 530, inspect, GOLD)
			label_at("Hoặc ném tiếp để bỏ qua", 745, 659, 344, 17)
		else:
			label_at(feedback if feedback else "Big Al   ·   Tôi từng thấy tiến sĩ ném trượt.", 174, 655, 930, 20, GOLD)
		return
	if phase == Shift.Phase.RESULT:
		label_at("Tan ca   /   %d trong 8 kiện vào đúng ô" % run.hits, 174, 167, 950, 30)
		label_at("Ví đầu lượt     $40\nTiền công      %d × $3\nXem tin          −$%d\nTin %s     %+d USD" % [run.hits, 3 if run.opened and not run.tutorial else 0, run.card.ma, run.profit], 174, 255, 905, 23)
		label_at("Còn $%d     ·     Tiền nhà tối nay $25" % run.total(), 174, 467, 925, 30, GOLD)
		label_at("Ca thử dùng ví riêng. Chơi lại với tin ngẫu nhiên, mở điện thoại ở kiện 4 tốn $3.",174,550,924,17)
		button("Chơi lại",174,645,270,restart.bind(false))
		button("Về Việc làm",476,645,270,leave,GOLD)
		return
	var news := phase == Shift.Phase.MORNING
	label_at("TIN NÓNG    /    " + run.card.ma + "     •     " + Shift.DATA.data.ngay,180,139,850,17,RUBY)
	label_at(run.card.tit,178,170,930,32,INK).add_theme_font_override("font",print_font)
	var count := 2 if news else 3 if phase == Shift.Phase.PHONE else 4
	for i in count:
		var y := 265 + i*92 if news else 248+i*50
		var field: String = run.fields[i]
		label_at("%02d    %s" % [i+1,Shift.LABELS[Shift.FIELDS.find(field)].to_upper()],182,y,190,16,RUBY)
		label_at(run.clue(i).split("   ·   ",true,1)[1],182 if news else 362,y+27 if news else y-3,565 if news else 745,19,INK)
	if news:
		label_at("Tiền cược",180,475,480,16,GOLD)
		label_at("Đúng  +$%d     /     Sai  −$%d" % [amount*9/10,amount],660,510,440,24,CREAM)
		label_at("Tin vịt chỉ sai một chi tiết. Bạn có tin bài này không?",180,581,900,21)
		for i in 4:
			var value := (i+1)*10
			button("$%d" % value,180+i*114,507,101,choose.bind(value),GOLD if value == amount else Color("#647f97"))
		button("TIN THẬT",180,642,290,begin.bind(1))
		button("TIN VỊT",490,642,290,begin.bind(-1),GOLD)
		button("Không cược",800,642,300,begin.bind(0),Color("#647f97"))
	elif phase == Shift.Phase.PHONE:
		if run.stake:
			label_at("Đã chọn %s $%d. Rút lấy lại 70%%. Phần thêm chỉ lãi 50%% nếu đúng." % ["THẬT" if run.guess == 1 else "VỊT",run.stake],174,485,940,19)
			button("Rút $%d" % (run.stake*7/10),430,642,230,decide.bind("withdraw"),GOLD)
			if run.increase():
				button("Thêm $%d" % run.increase(),690,642,230,decide.bind("add"),RED)
		button("Giữ và ném tiếp" if run.stake else "Ném tiếp",174,642,235,decide.bind("keep"))
	else:
		var joke: String = run.card.that if run.flaw.is_empty() else run.card.vit[run.flaw]
		label_at(joke,174,491,935,23,GOLD)
		label_at("THẬT   ·   Cả bốn dòng đều sạch" if run.flaw.is_empty() else "VỊT   ·   Chỗ hở ở mục " + Shift.LABELS[Shift.FIELDS.find(run.flaw)],174,570,920,18,MINT)
		button("Xem kết quả",174,642,265,settle)

func choose(value: int) -> void:
	amount = value
	render()

func begin(side: int) -> void:
	run.begin(side, amount)
	render()

func inspect() -> void:
	run.inspect()
	render()

func decide(action: String) -> void:
	run.decide(action)
	render()

func settle() -> void:
	run.settle()
	feedback = "Tin %s   ·   %+d USD" % [run.card.ma, run.profit]
	render()

func reset_box() -> void:
	flying = false
	bounced = false
	pos = START
	reset_in = 0.

func launch(aim: Vector2) -> Vector2:
	var duration := clampf((START.y - aim.y) / 300., .4, 1.15)
	return Vector2((aim.x - START.x)/duration, (aim.y - START.y)/duration - GRAVITY*duration*.5)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if run.phase == Shift.Phase.WORK and not flying and event.position.y > 190 and event.position.y < 575:
			velocity = launch(event.position)
			flying = true
			if run.ringing():
				render()

func _process(delta: float) -> void:
	elapsed += delta
	if run.phase in [Shift.Phase.MORNING, Shift.Phase.WORK]:
		run.remaining = maxf(0.,run.remaining-delta)
		if run.remaining <= 0:
			if run.phase == Shift.Phase.MORNING:
				begin(0)
			else:
				run.finish()
				render()
	clock.text = "%ds   ·   Ví $%d" % [ceili(run.remaining),run.cash] if run.phase in [Shift.Phase.MORNING,Shift.Phase.WORK] else ""
	if run.phase != Shift.Phase.WORK:
		return
	queue_redraw()
	if not flying:
		return
	var previous := pos
	pos += velocity*delta + Vector2.DOWN*GRAVITY*delta*delta*.5
	velocity.y += GRAVITY*delta
	if not bounced and previous.y < 305 and pos.y >= 305:
		var x := lerpf(previous.x,pos.x,(305.-previous.y)/(pos.y-previous.y))
		for i in 3:
			if absf(x - (340+i*300)) < 104:
				if handle_hit(i):
					return
				break
	if pos.y >= 515 and velocity.y > 0:
		pos.y = 515
		velocity.y *= -.48
		velocity.x *= .65
		if not bounced:
			bounced = true
			reset_in = .48
			hud._play_ui_sfx("box_drop")
	if bounced:
		reset_in -= delta
		if reset_in <= 0:
			handle_hit(-1)

func handle_hit(i: int) -> bool:
	if i >= 0 and i != run.lanes[run.done]:
		velocity.y *= -.42
		bounced = true
		reset_in = .52
		return false
	run.land(i)
	feedback = "+$3   ·   Đúng ô!" if i >= 0 else "Trượt rồi!   ·   Không trừ tiền."
	reset_box()
	hud._play_ui_sfx("cash_register" if i >= 0 else "box_drop")
	if run.ringing():
		hud._play_ui_sfx("sms_notify")
		Input.start_joy_vibration(0,.35,.6,.35)
	render()
	return true

func plate(x: float,y: float,w: float,h: float,c: Color,r := 10) -> void:
	draw_style_box(hud._flat_style(c,r),Rect2(x,y,w,h))

func _draw() -> void:
	draw_texture_rect(DESK,Rect2(Vector2.ZERO,size),false,Color("#674736"))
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
		if run.phase == Shift.Phase.RESULT:
			return
		draw_dashed_line(Vector2(178,236),Vector2(1100,236),Color("#c7bca8"),2,7)
		if run.phase == Shift.Phase.MORNING:
			plate(764,250,343,186,Color("#dacfba"),5)
			var tile := Vector2(ART.get_size())/Vector2(2,3)
			var col := 0 if run.card.ma in ["HOME","NOODLE","BEAN"] else 1
			draw_texture_rect_region(ART,Rect2(770,255,331,174),Rect2(tile*Vector2(col,2)+Vector2(0,tile.y*.105),tile*Vector2(1,.79)))
			plate(890,245,86,19,Color("#e9c376db"),1)
		return
	draw_rect(Rect2(140,38,1000,160),Color("#231b16cc"))
	draw_rect(Rect2(140,575,1000,150),Color("#231b16cc"))
	plate(140,201,1000,371,Color("#10283c"))
	for i in 24:
		var x := 150+i*41
		plate(x,432,34,126,Color("#294256"),8)
		plate(x+4,438,4,112,Color("#38576a"),2)
	for i in 8:
		plate(179+116*i,185,109,7,MINT if i < run.done else Color("#49667b"),3)
	for i in 3:
		var x := 340+i*300
		var color: Color = [MINT,GOLD,RED][i]
		plate(x-115,248,230,145,color.darkened(.4),17)
		plate(x-123,240,246,117,color,17)
		plate(x-113,250,226,95,Color("#081928"),11)
		plate(x-42,365,84,11,INK,5)
		draw_string(hud.font_black,Vector2(x-20,319),"ABC"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,55,color)
		if i == run.lanes[run.done]:
			var y := 226+4*sin(elapsed*6)
			draw_colored_polygon(PackedVector2Array([Vector2(x-14,y-12),Vector2(x+14,y-12),Vector2(x,y+3)]),color)
	if not flying:
		var v := launch(get_local_mouse_position())
		for j in range(1,15):
			var t := j*.055
			var pt := START + v*t + Vector2.DOWN*GRAVITY*t*t*.5
			if pt.y > 545 or pt.y < 195 or pt.x < 160 or pt.x > 1120:
				break
			draw_circle(pt,3,Color(PAPER,.55))
	var shake := 4*sin(elapsed*32) if run.done == run.odd and not flying else 0.
	draw_set_transform(pos+Vector2(shake,0),velocity.x*.00035 if flying else 0.)
	draw_texture_rect_region(ITEMS,Rect2(-65,-65,130,130),Rect2(0,512,512,512))
	draw_circle(Vector2(17,15),18,NAVY)
	draw_string(hud.font_black,Vector2(9,23),"ABC"[run.lanes[run.done]],HORIZONTAL_ALIGNMENT_LEFT,-1,22,PAPER)
