extends Control
## A five-round free-play session. Animation reveals a single draw from the rules.
const Game := preload("res://game/city/second_chance.gd")
const Stage := preload("res://game/ui/club_stage.gd")
const GOLD := Color("#f4cf85")
const MINT := Color("#76ecc6")
const PAPER := Color("#fff3dc")
const MUTED := Color("#b6cbca")
const LINE := Color("#907349")
const INK := Color("#0d1928")
const BOARD := Vector2(1180, 684)
const CENTER := Vector2(380, 340)

var game: Game
var stage := Stage.new()
var board := Control.new()
var buttons: Array[Button] = []
var hud: CanvasLayer
var rule: Label
var score: Label
var best: Label
var rounds: Label
var pick: Label
var status: Label
var ticker: Label
var progress := ProgressBar.new()
var elapsed := 0.
var last_tick := 0


func setup(owner_hud: CanvasLayer, model: Game, index: int) -> void:
	hud = owner_hud
	game = model
	game.start(index)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(.01, .023, .045, .82)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(board)
	board.draw.connect(_paint)
	board.size = BOARD
	resized.connect(_fit)
	_fit()
	board.add_child(stage)
	stage.position = Vector2(20, 80)
	stage.setup(game, hud.font_bold)
	var logo := _text("SECOND CHANCE", 91, 24, 310, 39, 27, GOLD, true)
	logo.add_theme_font_override("font", _serif())
	_text(tr("CLUB_FREE"), 417, 31, 295, 26, 15, MINT, true, HORIZONTAL_ALIGNMENT_RIGHT)
	board.add_child(progress)
	progress.position = Vector2(795, 334)
	progress.size = Vector2(340, 9)
	progress.show_percentage = false
	progress.max_value = 1.
	progress.step = 0.
	for part in ["background", "fill"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = GOLD if part == "fill" else Color("#2b4651")
		bar.set_corner_radius_all(4)
		progress.add_theme_stylebox_override(part, bar)
	rounds = _text("", 785, 31, 160, 25, 16, GOLD, true)
	_button("Esc    " + tr("CLUB_LEAVE"), Rect2(962, 21, 187, 44), -1)
	var headline := _text(tr("CLUB_TITLE_%d" % index), 784, 99, 371, 61, 38, PAPER, true)
	headline.add_theme_font_override("font", _serif())
	rule = _text("", 785, 166, 355, 95, 18, MUTED)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text(tr("CLUB_SCORE"), 785, 574, 145, 26, 15, MUTED, true)
	_text(tr("CLUB_BEST"), 963, 574, 181, 26, 15, MUTED, true, HORIZONTAL_ALIGNMENT_RIGHT)
	score = _text("", 783, 596, 170, 57, 37, MINT, true)
	best = _text("", 976, 596, 170, 57, 37, GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
	pick = _text("", 785, 266, 360, 42, 19, GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
	status = _text("", 35, 596, 690, 47, 25, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	ticker = _text("", 36, 638, 690, 25, 15, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_refresh()


func _fit() -> void:
	board.scale = Vector2.ONE * minf(1., minf(size.x / (BOARD.x + 40), size.y / (BOARD.y + 40)))
	board.position = (size - BOARD * board.scale) * .5


func _serif() -> Font:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "Times New Roman"])
	font.font_weight = 700
	return font


func _text(value: String, x: int, y: int, w: int, h: int, px: int, color: Color, strong := false,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = value
	label.position = Vector2(x, y)
	label.size = Vector2(w, h)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = align
	label.add_theme_font_override("font", hud.font_bold if strong else hud.font_regular)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	board.add_child(label)
	return label


func _paint() -> void:
	board.draw_rect(Rect2(Vector2.ZERO,BOARD), INK)
	# The felt and rail stay in 2D behind the moving pieces.
	board.draw_rect(Rect2(5, 5, 750, 674), Color("#0a3638"))
	for i in 56:
		var u := i / 55.
		board.draw_circle(CENTER, 332. - i*4, Color("#0a3638").lerp(Color("#12605a"), u))
	for r in [269, 275]:
		for a in [0., PI]:
			board.draw_arc(CENTER, r, a-1., a+1., 80, Color("#32746a"), 1.5, true)
	for i in 72:
		var v := Vector2.RIGHT.rotated(TAU * i / 72.)
		if absf(v.y) > .85:
			continue
		board.draw_line(CENTER+v*280, CENTER+v*(289 if i%3 == 0 else 284), Color("#508478"), 1.5, true)
	# Soft contact shadows on the felt.
	for j in 3 if game.table <= Game.Table.HIGH_LOW else 1:
		var dice := game.table <= Game.Table.HIGH_LOW
		var offset := Vector2((j-1)*213, -12 if j == 1 else 47) if dice else Vector2(0, 16)
		board.draw_set_transform(CENTER+offset, 0, Vector2(1, .77 if dice else .96))
		for k in 18:
			board.draw_circle(Vector2.ZERO, (121 if dice else 245)-k*2, Color(0,.03,.08,.045))
	board.draw_set_transform(Vector2.ZERO)
	board.draw_rect(Rect2(2,2,1176,680), LINE, false, 3)
	board.draw_rect(Rect2(9,9,1162,666), Color("#96754c99"), false, 1)
	board.draw_line(Vector2(754,10),Vector2(754,674),LINE,2)
	board.draw_line(Vector2(32,80),Vector2(1148,80),LINE)
	board.draw_line(Vector2(785,554),Vector2(1146,554),LINE)
	var crest := Vector2(56,44)
	for i in 16:
		var v := Vector2.RIGHT.rotated(i*TAU/16)
		board.draw_line(crest+v*17, crest+v*24, GOLD, 1.6, true)
	_diamond(crest, 13, GOLD)
	_diamond(crest, 8, Color("#b53343"))
	for i in Game.ROUNDS:
		var pos := Vector2(821+i*70, 510)
		_diamond(pos, 9, LINE if i >= game.history.size() else MINT if game.history[i] else Color("#f6877e"))
		if i >= game.history.size():
			_diamond(pos, 6, INK)
		if i == game.history.size():
			board.draw_arc(pos, 16, 0, TAU, 32, GOLD, 1.7, true)
		if i < game.history.size():
			board.draw_string(hud.font_semibold, pos+Vector2(-28,32), str(game.history[i]), HORIZONTAL_ALIGNMENT_CENTER,56,14,PAPER)
	if game.table == Game.Table.SLOTS:
		for i in 3:
			if game.held[i]:
				_diamond(Vector2(368+(i-1)*136, 548), 10, MINT)
	if game.table == Game.Table.BINGO and game.pick >= 0:
		board.draw_rect(Rect2(148,268+(game.pick-1)*140,464,144), GOLD, false, 3)


func _diamond(pos: Vector2, r: float, color: Color) -> void:
	board.draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*r*1.2,pos+Vector2.RIGHT*r,
		pos+Vector2.DOWN*r*1.2,pos+Vector2.LEFT*r]), color)


func _button(value: String, rect: Rect2, index: int, icon: Texture2D = null, lit := false) -> void:
	var b := Button.new()
	board.add_child(b)
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.position = rect.position
	b.size = rect.size
	b.text = value if index < 0 else "%d   %s" % [index+1, value]
	b.icon = icon
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 38)
	b.add_theme_constant_override("h_separation", 8)
	b.add_theme_font_override("font", hud.font_semibold)
	b.add_theme_font_size_override("font_size", 16 if index < 0 else 18)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		var bright: bool = state != "normal" or lit
		style.bg_color = (MINT if state == "hover" else GOLD) if bright else Color("#1c3040")
		style.border_color = GOLD if bright else Color("#435662")
		style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		style.content_margin_left = 10
		b.add_theme_stylebox_override(state, style)
		b.add_theme_color_override("font_" + ("" if state == "normal" else state+"_") + "color", INK if bright else PAPER)
	if index == -1:
		b.pressed.connect(hud.close_dialogue)
	else:
		b.pressed.connect(choose.bind(index))
		buttons.append(b)


func _option(i: int) -> String:
	match game.table:
		Game.Table.LUCKY: return tr("CLUB_ANIMAL_%d" % i)
		Game.Table.HIGH_LOW: return tr(["CLUB_LOW","CLUB_HIGH","CLUB_TRIPLE"][i])
		Game.Table.ROULETTE: return tr(["CLUB_RED","CLUB_BLACK","CLUB_ZERO"][i])
		Game.Table.SLOTS: return tr("CLUB_SPIN")
		Game.Table.BINGO: return "%02d    %02d    %02d" % [1+i*3,2+i*3,3+i*3]
		Game.Table.PRIZE: return tr("CLUB_ICON_%d" % i)
	return ""


func _options() -> void:
	for button in buttons:
		button.hide()
		button.queue_free()
	buttons.clear()
	if game.phase == Game.Phase.RESULT:
		_button(tr("CLUB_REPLAY" if game.history.size() == Game.ROUNDS else "CLUB_NEXT"), Rect2(785,322,360,68), 0, null, true)
		if game.can_retry():
			_button(tr("CLUB_RETRY"), Rect2(785,400,360,60), 1)
	elif game.phase == Game.Phase.HOLD:
		for i in 3:
			_button(tr("CLUB_RELEASE" if game.held[i] else "CLUB_KEEP").format({"n":i+1}),
				Rect2(785,246+i*46,360,40), i, Stage.FRUIT[game.values[i]], game.held[i])
		_button(tr("CLUB_RESPIN"), Rect2(785,394,174,59), 3, null, true)
		_button(tr("CLUB_BANK"), Rect2(969,394,176,59), 4)
	elif game.phase == Game.Phase.CHOOSE:
		var count := game.option_count()
		for i in count:
			var icon: Texture2D
			if game.table == Game.Table.LUCKY:
				icon = Stage.ANIMALS[i]
			elif game.table == Game.Table.PRIZE:
				icon = Stage.FRUIT[i]
			var rect := Rect2(785, 322 if count == 1 else 255+i*70, 360, 60)
			if count > 3:
				rect = Rect2(785+(i%2)*185, 255+floori(i/2.)*70, 175, 61)
			_button(_option(i),rect,i,icon,count==1)
			if game.table == Game.Table.ROULETTE:
				var style := buttons[i].get_theme_stylebox("normal") as StyleBoxFlat
				style.bg_color = Color(["#9e2435", "#090d14", "#0d6454"][i])


func _outcome() -> String:
	var v := game.values
	match game.table:
		Game.Table.LUCKY: return "%s   /   %s   /   %s" % [_option(v[0]-1),_option(v[1]-1),_option(v[2]-1)]
		Game.Table.HIGH_LOW:
			var total := v[0]+v[1]+v[2]
			return tr("CLUB_SUM").format({"n":total}) + "   ·   " + _option(2 if v.count(v[0]) == 3 else int(total>=11))
		Game.Table.ROULETTE: return "%02d   ·   %s" % [v[0], _option(Game.color_index(v[0]))]
		Game.Table.SLOTS: return tr({0:"CLUB_MISS",40:"CLUB_PAIR",250:"CLUB_TRIPLE"}[game.history.back()])
		Game.Table.BINGO: return "   ".join(v)
		Game.Table.PRIZE: return tr("CLUB_AWARD_%d" % (v[0]%4))
	return ""


func _refresh() -> void:
	progress.visible = game.phase == Game.Phase.MOVING
	progress.value = 0.
	rounds.text = tr("CLUB_ROUND").format({"n":game.history.size() + int(game.phase != Game.Phase.RESULT)})
	score.text = str(game.score)
	best.text = str(game.records[game.table])
	rule.text = tr("CLUB_HOLD") if game.phase == Game.Phase.HOLD else tr("CLUB_RULE_%d" % game.table)
	pick.text = tr("CLUB_PICK").format({"pick":_option(game.pick)}) if game.pick >= 0 and game.table != Game.Table.SLOTS else ""
	status.modulate = Color.WHITE
	ticker.text = tr("CLUB_SELECT")
	match game.phase:
		Game.Phase.CHOOSE: status.text = tr("CLUB_PLAY")
		Game.Phase.MOVING:
			status.text = tr("CLUB_ROLL" if game.table < 2 else "CLUB_DRAW" if game.table == Game.Table.BINGO else "CLUB_SPINNING")
			ticker.text = ""
			if game.table == Game.Table.SLOTS:
				pick.text = tr("CLUB_RESPIN" if game.rerolled else "CLUB_SLOT_LINE")
		Game.Phase.HOLD: status.text = tr("CLUB_SLOT_LINE")
		Game.Phase.RESULT:
			status.text = _outcome() + "     +%d" % game.history.back()
			status.modulate = MINT if game.history.back() else PAPER
			if game.can_retry():
				ticker.text = tr("CLUB_RETRY_INFO")
			elif game.history.size() == Game.ROUNDS:
				ticker.text = tr("CLUB_DONE")
	_options()
	board.queue_redraw()


func choose(index: int) -> void:
	if index < 0 or index >= game.option_count():
		return
	game.choose(index)
	hud._play_ui_sfx("ui_click")
	elapsed = 0.
	last_tick = 0
	if game.phase != Game.Phase.MOVING:
		stage.refresh()
	elif game.table == Game.Table.BINGO:
		stage.animate(0.)
	_refresh()


func _process(delta: float) -> void:
	if game.phase != Game.Phase.MOVING:
		return
	elapsed += delta
	var t := minf(1., elapsed / Game.DURATION[game.table])
	progress.value = t
	stage.animate(t)
	var tick := floori(t*4.5) if game.table == Game.Table.BINGO else floori(15*(1.-pow(1.-t,2.)))
	if tick > last_tick and t < 1.:
		hud._play_ui_sfx("ui_click", -12., 1.5-.65*t)
		last_tick = tick
	if t >= 1.:
		game.settle()
		stage.refresh()
		_refresh()
		if game.phase == Game.Phase.RESULT and game.history.back() > 0:
			hud._play_ui_sfx("sms_notify", -8., 1.25)
