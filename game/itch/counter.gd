extends Control
## Standalone post-office playtest inside the Jobs app.
const Shift := preload("res://game/itch/shift.gd")
const ITEMS := preload("res://game/assets/ui/hotbar.png")
const GOLD := Color("#ffcf65")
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
	label.position = Vector2(x,y)
	label.size.x = w
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label

func button(text: String, x: int, y: int, w: int, action: Callable, tint := MINT) -> void:
	var b: Button = hud._make_button(text, 17, 52)
	b.position = Vector2(x,y)
	b.size = Vector2(w,52)
	hud._style_button(b, true, tint)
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
	label_at("MARGIN BAY   /   BƯU CỤC     •     CA THỬ", 172, 77, 600, 17, GOLD)
	clock = label_at("", 794, 77, 220, 17, MINT)
	button("Thoát", 1010, 65, 96, leave, RED)
	var phase := run.phase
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
	label_at("%s   /   %s" % [run.card.ma, Shift.DATA.data.ngay],174,134,890,17,MINT)
	label_at(run.card.tit,174,171,945,27)
	var count := 2 if phase == Shift.Phase.MORNING else 3 if phase == Shift.Phase.PHONE else 4
	for i in count:
		label_at(run.clue(i),174,240+i*62,930,17, GOLD if i == 2 else PAPER)
	if phase == Shift.Phase.MORNING:
		label_at("Một chỗ hở là tin vịt. Đúng lãi 90%, sai mất tiền đặt. Ví thử riêng $40.",174,405,930,19)
		for i in 4:
			var value := (i+1)*10
			button(("$%d" if value != amount else "✓   $%d") % value,174+i*156,500,140,choose.bind(value),GOLD if value == amount else Color("#647f97"))
		button("THẬT",174,642,246,begin.bind(1))
		button("VỊT",443,642,246,begin.bind(-1),GOLD)
		button("Không cược",713,642,246,begin.bind(0),Color("#647f97"))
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

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#081421ee"))
	draw_style_box(hud._harbor_panel(0,0),Rect2(136,44,1008,694))
	if run.phase != Shift.Phase.WORK:
		return
	for i in 3:
		var x := 340+i*300
		var color: Color = [MINT,GOLD,RED][i]
		draw_style_box(hud._flat_style(color.darkened(.71),16,color,3),Rect2(x-115,248,230,112))
		draw_string(hud.font_black,Vector2(x-16,317),"ABC"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,44,color)
		draw_line(Vector2(x-104,354),Vector2(x+104,354),color,6)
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
