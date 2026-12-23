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
const IMPACT := {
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
var _pending := {}
var _reactions := {}
var _last_scheduled := {}


func _init(start_minute: int, run_seed := -1) -> void:
	if run_seed == -1:
		_rng.randomize()
	else:
		_rng.seed = run_seed
	_stories.seed = _rng.seed ^ 0x5A17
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
			if headlines.size() > 8:
				headlines.pop_back()


func price_of(sym: String) -> float:
	for asset in instruments:
		if asset.sym == sym:
			return asset.price
	return 0.


func _release() -> Array:
	var clock := minute % MINUTES
	if WINDOWS.has(clock):
		var choices: Array = WINDOWS[clock]
		schedule(minute + _stories.randi_range(1, 35), choices[_stories.randi_range(0, choices.size()-1)])
	var events: Array = _pending.get(minute, [])
	_pending.erase(minute)
	for story in events:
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
