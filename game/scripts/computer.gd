class_name Computer
## The computer's offense, for when you play defense: its team, its plays, and how it picks them.
## Routes are in yards from where each man lines up, in the order S1 (WR), S2 (RB), S3 (TE), S4 (WR), S5 (WR).

const FULL_GAME_POINTS := 63   ## its skill points. Lower these to make it easier
const POINTS := 60

const PLAYS := [
	# Runs
	{"type": "run", "formation": "Single back", "routes": [[Vector2(0, 8)], [Vector2(3.4, 6.6), Vector2(3.6, 18)], [], [Vector2(0, 8)], [Vector2(0, 8)]]},
	{"type": "run", "formation": "Single back", "routes": [[Vector2(0, 8)], [Vector2(7, 4.6), Vector2(12, 9), Vector2(14, 20)], [], [], [Vector2(0, 8)]]},
	{"type": "run", "formation": "Pistol", "routes": [[], [Vector2(-5, 6.4), Vector2(-9, 12), Vector2(-10, 22)], [], [], [Vector2(0, 8)]]},
	{"type": "run", "formation": "Pistol", "routes": [[Vector2(0, 8)], [Vector2(0.9, 8), Vector2(1, 24)], [], [Vector2(0, 8)], [Vector2(0, 8)]]},
	{"type": "run", "formation": "Slot", "routes": [[Vector2(0, 9)], [Vector2(-3.4, 6.4), Vector2(-3.6, 16)], [Vector2(0, 9)], [Vector2(0, 9)], [Vector2(0, 9)]]},
	{"type": "run", "formation": "I form", "routes": [[Vector2(0, 8)], [Vector2(2.8, 9), Vector2(3, 24)], [], [], [Vector2(0, 8)]]},
	{"type": "run", "formation": "I form", "short": true, "routes": [[], [Vector2(-0.9, 9), Vector2(-1, 16)], [], [], []]},
	{"type": "run", "formation": "Heavy", "short": true, "routes": [[], [Vector2(4.4, 8), Vector2(4.6, 14)], [], [], []]},
	# Jet sweeps
	{"type": "run", "formation": "Slot", "back": 3, "block": "zone", "routes": [[], [], [], [Vector2(-9, -2.6), Vector2(-20, -1.8), Vector2(-25, 5), Vector2(-25, 24)], [Vector2(0, 8)]]},
	{"type": "run", "formation": "Single back", "back": 3, "block": "zone", "routes": [[], [], [], [Vector2(-10, -2.6), Vector2(-21, -1.8), Vector2(-26, 5), Vector2(-26, 24)], [Vector2(0, 8)]]},
	# Run-pass options
	{"type": "rpo", "formation": "Single back", "routes": [[Vector2(0, 3), Vector2(10, 8)], [Vector2(3.4, 6.6), Vector2(3.6, 18)], [], [Vector2(0, 3), Vector2(-9, 7)], [Vector2(0, 7), Vector2(-1, 6)]]},
	{"type": "rpo", "formation": "Slot", "routes": [[Vector2(0, 9)], [Vector2(-3.4, 6.4), Vector2(-3.6, 16)], [Vector2(-4, 1), Vector2(-7, 4)], [Vector2(0, 5), Vector2(-7, 6.5)], [Vector2(0, 7), Vector2(-1, 6)]]},
	{"type": "rpo", "formation": "Trips", "routes": [[Vector2(0, 3), Vector2(10, 8)], [Vector2(1.2, 6.4), Vector2(1.4, 18)], [], [Vector2(0, 5), Vector2(-8, 7)], [Vector2(0, 7), Vector2(-1, 6)]]},
	# Quick passes
	{"type": "quick", "formation": "Single back", "routes": [[Vector2(0, 3), Vector2(11, 9)], [Vector2(-6, 4), Vector2(-11, 6)], [Vector2(0, 5), Vector2(4, 6)], [Vector2(0, 3), Vector2(-9, 8)], [Vector2(0, 3), Vector2(-10, 9)]]},
	{"type": "quick", "formation": "Slot", "routes": [[Vector2(0, 13), Vector2(8, 18)], [Vector2(5, 5), Vector2(9, 6)], [Vector2(0, 3), Vector2(20, 4)], [Vector2(0, 4), Vector2(-20, 5.5)], [Vector2(0, 12), Vector2(-1.5, 9.5)]]},
	{"type": "quick", "formation": "Trips", "routes": [[Vector2(0, 3), Vector2(12, 8)], [], [Vector2(0, 3), Vector2(9, 4)], [Vector2(0, 9), Vector2(5, 12)], [Vector2(0, 24)]]},
	{"type": "quick", "formation": "Quads", "routes": [[Vector2(0, 4), Vector2(9, 10)], [Vector2(0, 3), Vector2(7, 4)], [Vector2(0, 6), Vector2(-1.5, 5.5)], [Vector2(0, 7), Vector2(5, 7)], [Vector2(0, 20)]]},
	{"type": "quick", "formation": "Single back", "short": true, "routes": [[Vector2(0, 5), Vector2(-4, 9)], [Vector2(-6, 5)], [Vector2(2, 4), Vector2(7, 8)], [Vector2(0, 5), Vector2(-1.5, 4.5)], [Vector2(0, 3), Vector2(-6, 6)]]},
	# Medium passes
	{"type": "medium", "formation": "Single back", "routes": [[Vector2(0, 12), Vector2(1.5, 9)], [], [Vector2(0, 8), Vector2(-2, 6.5)], [Vector2(0, 14), Vector2(-8, 20)], [Vector2(0, 12), Vector2(-1.5, 9)]]},
	{"type": "medium", "formation": "Pistol", "routes": [[Vector2(0, 22)], [], [Vector2(0, 5), Vector2(-14, 9)], [Vector2(0, 10), Vector2(14, 15)], [Vector2(0, 13), Vector2(-9, 21)]]},
	{"type": "medium", "formation": "Bunch", "routes": [[Vector2(0, 10), Vector2(9, 14)], [], [Vector2(0, 4), Vector2(10, 6)], [Vector2(0, 12), Vector2(8, 19)], [Vector2(0, 6), Vector2(-12, 10)]]},
	{"type": "medium", "formation": "Empty", "routes": [[Vector2(0, 12), Vector2(-1, 9.5)], [Vector2(0, 5), Vector2(6, 5)], [Vector2(0, 6), Vector2(7, 8)], [Vector2(0, 14), Vector2(7, 20)], [Vector2(0, 13), Vector2(6, 13)]]},
	{"type": "medium", "formation": "Split backs", "routes": [[Vector2(0, 11), Vector2(10, 11)], [Vector2(-6, 5), Vector2(-9, 8)], [Vector2(0, 9), Vector2(6, 13)], [Vector2(6, 5)], [Vector2(0, 16), Vector2(-8, 22)]]},
	# Deep passes
	{"type": "deep", "formation": "Spread", "routes": [[Vector2(0, 28)], [Vector2(0, 10), Vector2(4, 26)], [Vector2(0, 9), Vector2(-7, 14)], [Vector2(0, 26)], [Vector2(0, 28)]]},
	{"type": "deep", "formation": "Single back", "routes": [[Vector2(0, 12), Vector2(14, 27)], [], [], [Vector2(0, 10), Vector2(-14, 13)], [Vector2(0, 28)]]},
	{"type": "deep", "formation": "Trips", "routes": [[Vector2(0, 28)], [Vector2(-6, 5)], [Vector2(0, 6), Vector2(10, 7)], [Vector2(0, 13), Vector2(8, 18)], [Vector2(0, 28)]]},
]

## What the computer has learned about you so far. A new one starts each game or drive.
class Notes:
	var calls := {}     ## kind of defense -> how often you have picked it lately
	var tried := {}     ## play number -> [times run, yards gained]

	func saw(call_name: String) -> void:
		for k in calls:
			calls[k] *= 0.85   # what you did recently counts most
		var kind: String = {"blitz": "blitz", "double blitz": "blitz", "run": "stack", "goal": "stack",
			"man": "man", "press": "man", "prevent": "deep", "cover 4": "deep"}.get(call_name, "zone")
		calls[kind] = calls.get(kind, 0.0) + 1.0

	func share(kind: String) -> float:
		var sum := 1.5
		for k in calls:
			sum += calls[k]
		return calls.get(kind, 0.0) / sum

	func gained(play: int, yards: float) -> void:
		var t: Array = tried.get(play, [0, 0.0])
		tried[play] = [t[0] + 1, t[1] + clampf(yards, -8, 25)]

	## Above 1 for plays that have worked, below 1 for plays you have stopped.
	func trust(play: int) -> float:
		var t: Array = tried.get(play, [0, 0.0])
		return clampf(1.0 + (t[1] / t[0] - 5.0) * 0.09, 0.45, 1.9) if t[0] > 0 else 1.0

## A sensible team that is a little different each time.
static func build_team(points := POINTS, most := 4) -> Team:
	var t := Team.new()
	t.cap = points
	for id in ["L1", "L2", "L3", "L4", "L5"]:
		t.put(id, "strength", 2)
	t.put("QB", "accuracy", 3)
	t.put("QB", "arm", 2)
	for id in ["S1", "S2", "S4", "S5"]:
		t.put(id, "speed", 2)
	t.put("S3", "strength", 2)
	t.put("K", "leg", 2)
	t.put("K", "aim", 2)
	while t.left() > 0:
		var id: String = Team.ROSTER.pick_random()
		var s: String = t.skills[id].keys().pick_random()
		if t.skills[id][s] < most:
			t.put(id, s, t.skills[id][s] + 1)
	return t

## style: what this team likes to do, from Season.RIVALS.
## hurry: it is behind and short on time. milk: it is ahead and wants the clock to run.
static func choose(team: Team, down: int, need: float, to_goal: float, notes: Notes = null, hurry := false, milk := false, style := {}) -> Dictionary:
	if notes == null:
		notes = Notes.new()
	var run_odds: float = 0.44 + style.get("run_more", 0.0)
	if need <= 2:
		run_odds = 0.62
	elif need >= 7 and down >= 3:
		run_odds = 0.10
	# Light boxes invite the run. Crowded ones and blitzes invite the pass.
	run_odds += 0.35 * notes.share("deep") + 0.10 * notes.share("zone") - 0.45 * notes.share("stack") - 0.1 * notes.share("blitz")
	if hurry:
		run_odds = 0.06
	elif milk:
		run_odds = maxf(run_odds, 0.75)
	var run := randf() < clampf(run_odds, 0.04, 0.9)
	# Now and then, a play that can be either one.
	var kind := "run" if run else "pass"
	if randf() < 0.15 and not hurry and not milk and need > 1.5 and to_goal > 5:
		kind = "rpo"
	var best := -1
	var top := -1.0
	for i in PLAYS.size():
		var p: Dictionary = PLAYS[i]
		if (p.type if p.type in ["run", "rpo"] else "pass") != kind:
			continue
		var w := 1.0
		match p.type:
			"quick":
				w = 1.0 + 2.2 * notes.share("blitz") + 0.8 * notes.share("deep")
				if need >= 9 and down >= 3:
					w *= 0.4
			"medium":
				w = 1.2 + 0.6 * notes.share("zone")
			"deep":
				w = 0.6 + 1.4 * notes.share("stack") + 0.5 * notes.share("man") - 0.6 * notes.share("deep")
				if to_goal < 24:
					w = 0.0
		if p.get("short", false):
			w *= 1.6 if need <= 2 or to_goal <= 5 else 0.05
		w *= notes.trust(i) * randf() * (style.get(p.type, 1.0) if kind == "pass" else 1.0)
		if w > top:
			top = w
			best = i
	var p: Dictionary = PLAYS[best]
	# Pull a guard against a crowded line. Otherwise mix it up.
	var block: String = p.get("block", "pull" if randf() < 0.2 + 0.6 * notes.share("stack") else ["gap", "gap", "zone"].pick_random())
	return {"formation": p.formation, "run": kind != "pass", "rpo": kind == "rpo", "routes": p.routes, "spots": team.line_up(p.formation), "handoff": p.get("back", 1), "block": block, "number": best}
