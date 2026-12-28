class_name Defense
## The eleven Xs: where they line up and what each one does.

const TACKLE_POWER := {"DL": 1.3, "LB": 1.15, "SF": 0.95, "NB": 0.9, "CB": 0.85}   ## how fast he fills a runner's meter
const READS := {"DL": 0.05, "LB": 0.15, "SF": 0.2, "NB": 0.25, "CB": 0.3}           ## seconds before he chases a new runner
const LINE := {"DL1": Vector2(-4.9, 1.1), "DL2": Vector2(-1.2, 1.1), "DL3": Vector2(1.4, 1.1), "DL4": Vector2(4.9, 1.1)}

## The calls you can pick when you play defense, and the name each one has in line_up.
const CALLS := {
	"Man": "man", "Press Man": "press", "Cover 2": "cover 2", "Cover 3": "zone", "Cover 4": "cover 4", "Prevent": "prevent",
	"Run Stop": "run", "Goal Line": "goal", "Blitz": "blitz", "All-Out Blitz": "double blitz",
}

## Returns id -> [spot, job]. Spots are in yards from the ball.
## Jobs: "rush", "man:S1" (cover one player) or "zone:x,y" (guard a spot).
static func line_up(call_name: String, spots: Array) -> Dictionary:
	# Corners take the two widest men. Of the three inside, the one closest to the backfield
	# goes to a linebacker, the widest to the slot corner, and the last to a safety or linebacker.
	var order := [0, 1, 2, 3, 4]
	order.sort_custom(func(a, b): return spots[a].x < spots[b].x)
	var left: int = order[0]
	var right: int = order[4]
	var inside: Array = order.slice(1, 4)
	inside.sort_custom(func(a, b): return absf(spots[a].x) + (0.0 if spots[a].y < -4 else 30.0) < absf(spots[b].x) + (0.0 if spots[b].y < -4 else 30.0))
	var back: int = inside[0]
	var tight: int = inside[1]
	var slot: int = inside[2]
	var two_backs: bool = spots[tight].y < -4
	var men := {}
	for id in LINE:
		men[id] = [LINE[id], "rush"]
	var cushion := 3.0 if call_name == "press" else 5.5
	men.CB1 = [_across(spots[left], cushion), "man:S%d" % (left + 1)]
	men.CB2 = [_across(spots[right], cushion), "man:S%d" % (right + 1)]
	men.NB = [Vector2(_outside(spots[slot].x, 6), minf(cushion, 4.5)), "man:S%d" % (slot + 1)]
	# Linebackers: one covers the back. The other covers a second back, or guards the middle.
	var near := -1.0 if spots[back].x <= 0 else 1.0
	men.LB1 = [Vector2(-2.4, 4.6), ""]
	men.LB2 = [Vector2(2.4, 4.6), ""]
	var on_back := "LB1" if near < 0 else "LB2"
	var other := "LB2" if near < 0 else "LB1"
	men[on_back][1] = "man:S%d" % (back + 1)
	# The free safety shades toward the side with more men.
	var middle := 0.0
	for p in spots:
		middle += p.x / spots.size()
	var shade := clampf(middle * 0.7, -8, 8)
	men.SF1 = [Vector2(shade, 14), "zone:%d,19" % int(shade)]
	if two_backs:
		men[other][1] = "man:S%d" % (tight + 1)
		men.SF2 = [Vector2(-shade - 5, 10), "zone:%d,10" % int(-shade - 4)]
	else:
		men[other][1] = "zone:%d,6" % int(-near * 2)
		men.SF2 = [Vector2(_outside(spots[tight].x, 5), 7), "man:S%d" % (tight + 1)]
	var side := signf(spots[slot].x + 0.01)
	match call_name:
		"zone":
			men.CB1 = [Vector2(-18, 7.5), "zone:-18,14"]
			men.CB2 = [Vector2(18, 7.5), "zone:18,14"]
			men.SF1 = [Vector2(shade * 0.5, 14), "zone:%d,20" % int(shade * 0.5)]
			men.NB = [Vector2(side * 10, 5), "zone:%d,7" % int(side * 12)]
			men.SF2 = [Vector2(side * -9, 6), "zone:%d,7" % int(side * -12)]
			men.LB1[1] = "zone:-4,7"
			men.LB2[1] = "zone:4,7"
		"cover 2":
			men.CB1 = [Vector2(-19, 5), "zone:-20,6"]
			men.CB2 = [Vector2(19, 5), "zone:20,6"]
			men.SF1 = [Vector2(-10, 13), "zone:-12,18"]
			men.SF2 = [Vector2(10, 13), "zone:12,18"]
			men.NB = [Vector2(0, 7), "zone:0,11"]
			men.LB1[1] = "zone:-8,7"
			men.LB2[1] = "zone:8,7"
		"cover 4":
			men.CB1 = [Vector2(-19, 8), "zone:-19,17"]
			men.CB2 = [Vector2(19, 8), "zone:19,17"]
			men.SF1 = [Vector2(-7, 11), "zone:-7,17"]
			men.SF2 = [Vector2(7, 11), "zone:7,17"]
			men.NB = [Vector2(side * 10, 5), "zone:%d,7" % int(side * 11)]
			men.LB1[1] = "zone:%d,7" % (-5 if side > 0 else 1)
			men.LB2[1] = "zone:%d,7" % (-1 if side > 0 else 5)
		"prevent":
			men.CB1 = [Vector2(-19, 13), "zone:-19,24"]
			men.CB2 = [Vector2(19, 13), "zone:19,24"]
			men.SF1 = [Vector2(-7, 18), "zone:-7,25"]
			men.SF2 = [Vector2(7, 18), "zone:7,25"]
			men.NB = [Vector2(0, 10), "zone:0,14"]
			men.LB1 = [Vector2(-9, 8), "zone:-11,12"]
			men.LB2 = [Vector2(9, 8), "zone:11,12"]
		"run", "goal":
			# Both linebackers and a safety crowd the line. Nobody stays deep.
			var up := 1.0 if call_name == "run" else 0.6
			men.LB1 = [Vector2(-2.2, 3.4 * up), "zone:-2,3"]
			men.LB2 = [Vector2(2.2, 3.4 * up), "zone:2,3"]
			men.SF1 = [Vector2(near * 5.5, 7 * up), "man:S%d" % (back + 1)]
			men.SF2 = [Vector2(_outside(spots[tight].x, 5), 5 * up), "man:S%d" % (tight + 1)]
			if call_name == "goal":
				for id in ["CB1", "CB2", "NB"]:
					men[id][0].y = 2.6
		"blitz":
			men[other] = [Vector2(-near * 3.2, 2.2), "rush"]
			men.SF2 = [Vector2(_outside(spots[tight].x, 5), 6), "man:S%d" % (tight + 1)]
		"double blitz":
			men.LB1 = [Vector2(-3.1, 2.2), "rush"]
			men.LB2 = [Vector2(3.1, 2.2), "rush"]
			men.SF2 = [Vector2(_outside(spots[tight].x, 5), 6), "man:S%d" % (tight + 1)]
			men.SF1 = [Vector2(near * 6, 8), "man:S%d" % (back + 1)]
	return _spread_out(men)

## Keeps a defender at least this far from the middle, on his man's side.
static func _outside(x: float, least: float) -> float:
	return x if absf(x) > least else signf(x + 0.01) * least

## Nobody lines up on top of a teammate.
static func _spread_out(men: Dictionary) -> Dictionary:
	var ids := men.keys()
	for again in 4:
		for a in ids.size():
			for b in range(a + 1, ids.size()):
				var p: Vector2 = men[ids[a]][0]
				var q: Vector2 = men[ids[b]][0]
				if p.distance_to(q) < 1.6:
					var push := 0.5 if q.x >= p.x else -0.5
					if not LINE.has(ids[a]):
						men[ids[a]][0].x -= push
					men[ids[b]][0].x += push
	return men

static func _across(p: Vector2, y: float) -> Vector2:
	return Vector2(p.x * 0.97 if absf(p.x) > 7 else signf(p.x + 0.01) * 7.5, y)

## Guesses from the situation and from how often you have run the ball so far.
static func choose(down: int, need: float, runs: float, passes: float, style := {}) -> String:
	var run_share: float = (runs + 1.5) / (runs + passes + 3.0)
	var odds := {"man": 2.6, "zone": 2.4, "cover 2": 1.6, "cover 4": 0.8, "blitz": 1.5, "double blitz": 0.4, "press": 1.1, "run": 7.0 * run_share * run_share}
	if need <= 3:
		odds.run *= 2.0
	elif need >= 8 and down >= 3:
		odds.run *= 0.15
		odds.zone *= 1.5
		odds["cover 4"] *= 2.0
	for k in odds:
		odds[k] *= style.get(k, 1.0)
	var pick: float = randf() * odds.values().reduce(func(a, b): return a + b)
	for k in odds:
		pick -= odds[k]
		if pick <= 0:
			return k
	return "man"
