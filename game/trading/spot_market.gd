extends RefCounted
## Session-local market. Only the simulation clock, scenarios and its own RNGs
## move quotes. Inventory and cash are not inputs to price formation.
const MINUTES := 1440
const HISTORY := 22
const REACTION_LAG := 3
# Starting quotes seed the first candle only. Volatility is per game minute.
const INSTRUMENTS := [
	{"sym":"OIL", "start":78., "sigma":.0055},
	{"sym":"CHIP", "start":68., "sigma":.0042},
	{"sym":"NOODLE", "start":24., "sigma":.0027},
	{"sym":"DOCK", "start":42., "sigma":.0034},
]
# Signed supply/demand surprises, in basis points. These are impulses, not
# price targets. Local news and story missions can affect multiple markets.
const BASE_IMPACT := {
	"RESERVE_LOW": {"OIL":260, "DOCK":-55},
	"RESERVE_HIGH": {"OIL":-240, "DOCK":55},
	"ORDERS": {"CHIP":220, "DOCK":80},
	"CANCEL": {"CHIP":-200, "DOCK":-60},
	"FLOUR": {"NOODLE":-230, "DOCK":-55},
	"LUNCH": {"NOODLE":210},
	"DELAY": {"OIL":320, "DOCK":-190, "NOODLE":-50},
	"EARLY": {"OIL":-265, "DOCK":155},
	"CLEAR": {"OIL":-295, "DOCK":180},
	"INSPECTION": {"OIL":220, "DOCK":-175, "CHIP":-45},
	"UNLOAD": {"OIL":-170, "DOCK":125},
	"RECALL": {"OIL":255, "DOCK":-155},
	"RUMB_HEADLINE": {"CHIP":-265, "DOCK":-160, "OIL":-70},
	"RUMB_CANTEEN_SIGNED": {"CHIP":220, "DOCK":130, "OIL":55},
	"BUTIN": {"OIL":360, "DOCK":-125},
	"CHAIR": {"OIL":-340, "DOCK":130},
	"MAINTENANCE": {"OIL":225, "DOCK":-140},
}
# Local rumours adapted from game/itch/news_cards.json. Rumb and Butin
# already have dedicated arcs. Coffee uses freight, rent uses budget meals.
# A sourced report is more credible than a tip, never a certainty.
const LOCAL := {
	"SHELF": {"NOODLE":185},
	"BULK": {"CHIP":195, "DOCK":45},
	"GATE": {"DOCK":-200, "OIL":55},
	"BEAN": {"DOCK":130},
	"SPEED": {"CHIP":180},
	"HYPE": {"DOCK":165},
	"TANKER": {"OIL":195, "DOCK":-60},
	"RENT": {"NOODLE":145},
}
const LOCAL_WINDOWS := [495,665,795,870,1095,1176,1350,1410]
static var IMPACT := _impact_table()


static func _impact_table() -> Dictionary:
	var table := BASE_IMPACT.duplicate()
	for topic in LOCAL:
		for suffix in ["", "_TIP", "_OK", "_NO"]:
			var factor: float = {"":1.0, "_TIP":0.65, "_OK":0.7, "_NO":-1.25}[suffix]
			var affected := {}
			for sym in LOCAL[topic]:
				affected[sym] = roundi(LOCAL[topic][sym] * factor)
			table[topic+suffix] = affected
	return table


# One surprise per window. The clock is not a fixed release calendar.
const WINDOWS := {
	7*60:["RESERVE_LOW","RESERVE_HIGH"],
	10*60:["ORDERS","CANCEL"],
	12*60:["FLOUR","LUNCH"],
	16*60+35:["BUTIN","DELAY","EARLY"],
	21*60:["RESERVE_LOW","RESERVE_HIGH"],
}
const FOLLOW_UP := {
	"BUTIN":["CHAIR","MAINTENANCE"], "DELAY":["CLEAR","INSPECTION"], "EARLY":["UNLOAD","RECALL"],
}

var instruments: Array[Dictionary] = []
var headlines: Array[Dictionary] = []
var minute: int
var _rng := RandomNumberGenerator.new()
var _stories := RandomNumberGenerator.new()
var _local_rng := RandomNumberGenerator.new()
var _bag := []
var _pending := {}
var _reactions := {}
var _last_scheduled := {}


func _init(start_minute: int, run_seed := -1) -> void:
	if run_seed == -1:
		_rng.randomize()
	else:
		_rng.seed = run_seed
	_stories.seed = _rng.seed ^ 0x5A17
	_local_rng.seed = _rng.seed ^ 0xC017
	for spec in INSTRUMENTS:
		instruments.append({
			"sym":spec.sym, "price":spec.start, "day_open":spec.start, "sigma":spec.sigma,
			"candles":[], "flow":0., "pressure":0., "heat":0., "shares":0, "avg_cost":0.,
		})
	# Build a genuine opening price and recent history even on a late spawn.
	minute = start_minute - start_minute % MINUTES - HISTORY
	advance_to(start_minute)


func schedule(at: int, story: String) -> bool:
	# Story callbacks may be repeated on refresh. Each story ID is chronological.
	if not IMPACT.has(story) or at <= minute or at <= int(_last_scheduled.get(story, -1)):
		return false
	_last_scheduled[story] = at
	if not _pending.has(at):
		_pending[at] = []
	_pending[at].append(story)
	return true


func advance_to(now: int, on_quote := Callable()) -> void:
	# Sleeping crosses news and stop levels in order, with no duplicate fills.
	while minute < now:
		minute += 1
		var releases := _release()
		var reactions: Array = _reactions.get(minute, [])
		_reactions.erase(minute)
		var common := _rng.randfn(0., .0013)
		for asset in instruments:
			if minute % MINUTES == 0:
				asset.day_open = asset.price
			_step(asset, common, releases, reactions)
			if on_quote.is_valid() and asset.shares > 0:
				on_quote.call(asset)
		for story in releases:
			# Record the last public quote with the story. The HUD only compares
			# observed prices, even when multiple events affect the same symbol.
			var sym: String = IMPACT[story].keys()[0]
			headlines.push_front({"at":minute, "id":story, "sym":sym, "price":price_of(sym)})
			if headlines.size() > 16:
				headlines.pop_back()


func price_of(sym: String) -> float:
	for asset in instruments:
		if asset.sym == sym:
			return asset.price
	return 0.


func _release() -> Array:
	var clock := minute % MINUTES
	if clock in LOCAL_WINDOWS:
		if _bag.is_empty():
			_bag = LOCAL.keys()
		var topic: String = _bag.pop_at(_local_rng.randi_range(0, _bag.size()-1))
		var tip := _local_rng.randf() < .5
		schedule(minute + _local_rng.randi_range(1, 16), topic + ("_TIP" if tip else ""))
	if WINDOWS.has(clock):
		var choices: Array = WINDOWS[clock]
		schedule(minute + _stories.randi_range(1, 35), choices[_stories.randi_range(0, choices.size()-1)])
	var events: Array = _pending.get(minute, [])
	_pending.erase(minute)
	for story in events:
		var topic := str(story).trim_suffix("_TIP")
		if LOCAL.has(topic):
			var confirmed := _local_rng.randf() < (.35 if topic != story else .70)
			schedule(minute + _local_rng.randi_range(12, 23), topic + ("_OK" if confirmed else "_NO"))
		if FOLLOW_UP.has(story):
			schedule(minute + _stories.randi_range(14, 26), FOLLOW_UP[story][_stories.randi_range(0,1)])
	if not events.is_empty():
		_reactions[minute + REACTION_LAG] = events
	return events


func _step(asset: Dictionary, common: float, releases: Array, reactions: Array) -> void:
	var impulse := 0.
	var news := PackedStringArray()
	for story in releases:
		if IMPACT[story].has(asset.sym):
			news.append(story)
	for story in reactions:
		impulse += float(IMPACT[story].get(asset.sym, 0)) / 10000.
	var sigma := float(asset.sigma)
	# Persistent order flow creates short trends. A surprise is partially
	# priced after the headline, with decaying pressure and volatility afterwards.
	asset.flow = .84 * asset.flow + sigma * .16 * _rng.randfn()
	asset.heat = minf(2.5, .81 * asset.heat + absf(impulse) * 50.)
	var surprise := impulse * _rng.randf_range(.40, 1.25)
	asset.pressure = .78 * asset.pressure + surprise * .11
	var noise: float = sigma * (1. + asset.heat) * _rng.randfn()
	var change := clampf(common + asset.flow + noise + .62 * surprise + asset.pressure, -.14, .14)
	var open := float(asset.price)
	var close := _quote(open * exp(change))
	var wick := sigma * (1. + float(asset.heat))
	var high := _quote(maxf(open, close) * (1. + wick * _rng.randf()))
	var low := _quote(minf(open, close) * (1. - wick * _rng.randf()))
	asset.price = close
	asset.candles.append({"o":open, "h":high, "l":low, "c":close, "at":minute, "news":news})
	if asset.candles.size() > HISTORY:
		asset.candles.pop_front()


static func _quote(value: float) -> float:
	# Keep quotes positive and representable by the existing whole-dollar ticket.
	return clampf(roundf(value * 100.) / 100., 1., 9999.)


static func change_pct(asset: Dictionary) -> float:
	return (float(asset.price) / float(asset.day_open) - 1.) * 100.


static func time_label(at: int) -> String:
	return "%02d:%02d" % [(at % MINUTES) / 60, at % 60]


# Persist the three independent streams, including any pending reaction lag.
# Restoring just the last price or seed would change tomorrow's news.
func snapshot() -> Dictionary:
	return {
		"minute": minute, "instruments": instruments, "headlines": headlines,
		"rng": [_rng.state, _stories.state, _local_rng.state],
		"pending": _pending, "reactions": _reactions, "scheduled": _last_scheduled, "bag": _bag,
	}


func restore(data: Dictionary) -> void:
	minute = data.minute
	instruments.assign(data.instruments)
	headlines.assign(data.headlines)
	_rng.state = data.rng[0]
	_stories.state = data.rng[1]
	_local_rng.state = data.rng[2]
	_pending = data.pending
	_reactions = data.reactions
	_last_scheduled = data.scheduled
	_bag = data.bag
