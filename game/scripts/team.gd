class_name Team
## Your eleven players on one side of the ball, their skills, and what each skill point is worth.

const OFFENSE_POINTS := 60  ## points to spend on each side before the game
const DEFENSE_POINTS := 60
const MOST := 5             ## highest any one skill can go

## Skills each kind of player has.
const SKILLS := {
	"OL": ["strength"],
	"QB": ["speed", "arm", "accuracy"],
	"WR": ["speed", "strength", "catching"],
	"RB": ["speed", "strength", "catching"],
	"TE": ["speed", "strength", "catching"],
	"K": ["leg", "aim"],
	"DL": ["rush", "tackling"],
	"LB": ["speed", "tackling", "coverage"],
	"CB": ["speed", "tackling", "coverage"],
	"NB": ["speed", "tackling", "coverage"],
	"SF": ["speed", "tackling", "coverage"],
}
const LABELS := {"speed": "Speed", "strength": "Strength", "arm": "Arm strength", "accuracy": "Accuracy",
	"catching": "Catching", "leg": "Leg", "aim": "Accuracy", "rush": "Pass rush", "tackling": "Tackling", "coverage": "Coverage"}
const NAMES := {"OL": "Lineman", "QB": "Quarterback", "WR": "Receiver", "RB": "Running Back", "TE": "Tight End", "K": "Kicker",
	"DL": "Lineman", "LB": "Linebacker", "CB": "Cornerback", "NB": "Slot Corner", "SF": "Safety"}

## The five flex men, who can be receivers, running backs or tight ends. Each has his own route color.
const CATCHERS := ["S1", "S2", "S3", "S4", "S5"]
const DEFENDERS := ["DL1", "DL2", "DL3", "DL4", "LB1", "LB2", "CB1", "NB", "CB2", "SF1", "SF2"]
const ORDER := ["L1", "L2", "L3", "L4", "L5", "QB", "S1", "S2", "S3", "S4", "S5"]
const ROSTER := ["L1", "L2", "L3", "L4", "L5", "QB", "S1", "S2", "S3", "S4", "S5", "K"]   ## ORDER, and the kicker
const COLORS := {"S1": Color("#5cc8ff"), "S2": Color("#ff9d4d"), "S3": Color("#ff7ac8"), "S4": Color("#7be07b"), "S5": Color("#b79bff")}

## Where the others start, in yards from the ball.
const SPOTS := {"L1": Vector2(-3.8, -1.2), "L2": Vector2(-1.9, -1.05), "L3": Vector2(0, -0.95), "L4": Vector2(1.9, -1.05), "L5": Vector2(3.8, -1.2),
	"QB": Vector2(0, -5)}

## Formations: five spots, and the kind of player each one suits best.
## You can only run from one that has someone in the backfield.
const FORMATIONS := {
	"Single back": [["WR", Vector2(-19, -1)], ["RB", Vector2(-2.6, -5.8)], ["TE", Vector2(5.8, -1.2)], ["WR", Vector2(12, -1.4)], ["WR", Vector2(19, -1)]],
	"Pistol": [["WR", Vector2(-19, -1)], ["WR", Vector2(-11, -1.4)], ["RB", Vector2(0, -7.8)], ["TE", Vector2(5.8, -1.2)], ["WR", Vector2(19, -1)]],
	"Slot": [["WR", Vector2(-19, -1)], ["WR", Vector2(-11, -1.4)], ["RB", Vector2(2.6, -5.8)], ["WR", Vector2(11, -1.4)], ["WR", Vector2(19, -1)]],
	"Split backs": [["WR", Vector2(-19, -1)], ["RB", Vector2(-2.6, -5.8)], ["RB", Vector2(2.6, -5.8)], ["TE", Vector2(5.8, -1.2)], ["WR", Vector2(19, -1)]],
	"I form": [["WR", Vector2(-19, -1)], ["TE", Vector2(0, -6.9)], ["RB", Vector2(0, -8.8)], ["TE", Vector2(5.8, -1.2)], ["WR", Vector2(19, -1)]],
	"Heavy": [["TE", Vector2(-5.8, -1.2)], ["TE", Vector2(5.8, -1.2)], ["RB", Vector2(-1.6, -7.6)], ["TE", Vector2(7.8, -2)], ["WR", Vector2(19, -1)]],
	"Goal line": [["TE", Vector2(-5.8, -1.2)], ["TE", Vector2(5.8, -1.2)], ["RB", Vector2(-1.6, -7.2)], ["RB", Vector2(1.6, -7.2)], ["TE", Vector2(7.8, -2)]],
	"Spread": [["WR", Vector2(-20, -1)], ["WR", Vector2(-12, -1.4)], ["TE", Vector2(7.5, -1.4)], ["WR", Vector2(13.5, -1.4)], ["WR", Vector2(20, -1)]],
	"Trips": [["WR", Vector2(-19, -1)], ["RB", Vector2(-2.6, -5.8)], ["TE", Vector2(8.5, -1.4)], ["WR", Vector2(14, -1.4)], ["WR", Vector2(20, -1)]],
	"Bunch": [["WR", Vector2(-19, -1)], ["RB", Vector2(-2.6, -5.8)], ["TE", Vector2(10, -1.4)], ["WR", Vector2(11.8, -2.8)], ["WR", Vector2(13.6, -1.4)]],
	"Empty": [["WR", Vector2(-20, -1)], ["WR", Vector2(-14, -1.4)], ["WR", Vector2(-8.5, -1.4)], ["TE", Vector2(5.8, -1.2)], ["WR", Vector2(19, -1)]],
	"Quads": [["WR", Vector2(-19, -1)], ["TE", Vector2(7, -1.4)], ["WR", Vector2(11.5, -1.4)], ["WR", Vector2(16, -1.4)], ["WR", Vector2(20.5, -1)]],
}
const BACKFIELD := -4.0     ## anyone lined up deeper than this can take a handoff

static func has_back(spots: Array) -> bool:
	return spots.any(func(p): return p.y < BACKFIELD)

# --- What the skills do: [value at 0 points, value at 5 points] ---
const RUN_SPEED := {"WR": [6.9, 8.4], "RB": [6.9, 8.2], "TE": [6.3, 7.6], "QB": [5.2, 7.4]}   ## yards per second
const TOUGHNESS := {"RB": [0.36, 0.56], "TE": [0.34, 0.62], "WR": [0.26, 0.46], "QB": [0.24, 0.24]}  ## seconds he stays up against one tackler
const BLOCK_LOSS := {"OL": [2.2, 0.75], "TE": [2.6, 1.3], "RB": [3.0, 1.3], "WR": [3.6, 1.8]}   ## how fast his man gets loose. Lower = better blocker
const BALL_SPEED := [18.0, 30.0]    ## arm strength: yards per second
const LONGEST := [32.0, 62.0]       ## arm strength: longest throw in yards
const SCATTER := [0.052, 0.008]     ## accuracy: throw error per yard of distance

const CATCH_BONUS := [-0.10, 0.06]  ## accuracy: change in catch chance
const DROPS := [1.7, 0.25]          ## catching: how often he drops a hard one
const WON := [1.3, 0.6]             ## catching: how often a defender on him breaks it up
const REACH := [-0.2, 0.5]          ## catching: extra yards of reach

const REACH_FG := [48.0, 78.0]      ## leg: how far a kick flies. The longest field goal is about 4 yards less
const LEG := {"punt": [0.72, 1.2], "kickoff": [0.74, 1.07]}   ## leg: how far they go, and how long they hang
const MISS := [135.0, 64.0]         ## kicker accuracy: how wide a mistimed kick goes

# Defense
const CHASE := {"DL": [6.0, 6.0], "LB": [7.3, 8.4], "CB": [8.1, 9.1], "NB": [7.9, 8.9], "SF": [7.9, 8.9]}
const RUSH := [0.65, 1.7]           ## pass rush: how fast he beats a block
const TACKLE := [0.75, 1.4]         ## tackling: how fast he brings a runner down
const REACT := [1.5, 0.45]          ## coverage: time he needs to break on a throw
const PICKS := [0.27, 0.8]           ## coverage: how often he holds on when he gets there first
const FIGHT := [0.75, 1.25]         ## coverage: how often he breaks up a contested ball


var order: Array = ROSTER
var cap := 0       ## a different number of points, for the computer's team
var kinds := {"L1": "OL", "L2": "OL", "L3": "OL", "L4": "OL", "L5": "OL", "QB": "QB", "S1": "WR", "S2": "RB", "S3": "TE", "S4": "WR", "S5": "WR", "K": "K"}
var names := {}    ## id -> the name you gave him, or empty
var skills := {}   ## id -> {skill: points}

func _init(defense := false) -> void:
	if defense:
		order = DEFENDERS
		kinds = {}
		for id in DEFENDERS:
			kinds[id] = id.rstrip("1234")
	for id in order:
		names[id] = ""
		skills[id] = {}
		for s in SKILLS[kinds[id]]:
			skills[id][s] = 0

## The name you gave him, or his position if you did not.
func name_of(id: String) -> String:
	return names[id] if names[id] != "" else NAMES[kinds[id]]

func spent() -> int:
	var sum := 0
	for id in skills:
		for s in skills[id]:
			sum += skills[id][s]
	return sum

func left() -> int:
	return budget() - spent()

func budget() -> int:
	if cap > 0:
		return cap
	return DEFENSE_POINTS if order == DEFENDERS else OFFENSE_POINTS

## Sets a skill, as far as the points go.
func put(id: String, skill: String, points: int) -> void:
	var now: int = skills[id][skill]
	skills[id][skill] = clampi(points, 0, mini(MOST, now + left()))

static func _scale(pair: Array, points: int) -> float:
	return lerpf(pair[0], pair[1], points / float(MOST))

var pace := 1.0     ## season teams with more stars are a touch faster, and with fewer, slower

func speed(id: String) -> float:
	return 5.6 if kinds[id] == "OL" else _scale(RUN_SPEED[kinds[id]], skills[id].speed)

## Any defensive or catching value, by the skill it comes from.
func value(pair: Array, id: String, skill: String) -> float:
	return _scale(pair, skills[id].get(skill, 0))

## An even defense: the same number of points in every skill.
static func even_defense() -> Team:
	var t := Team.new(true)
	for id in DEFENDERS:
		for s in t.skills[id]:
			t.skills[id][s] = 2
	return t

## The computer's defense when you have the ball. Raise these to make it harder.
static func computer_defense() -> Team:
	var t := even_defense()
	for id in DEFENDERS:
		for s in ["speed", "rush", "coverage"]:
			if t.skills[id].has(s):
				t.skills[id][s] = 3
	return t

## Skill points for the moves a ball carrier makes, 0 to 5.
func points(id: String, skill: String) -> int:
	return skills[id].get(skill, 0)

func toughness(id: String) -> float:
	return 0.3 if not TOUGHNESS.has(kinds[id]) else _scale(TOUGHNESS[kinds[id]], skills[id].get("strength", 0))

func block_loss(id: String) -> float:
	return 4.0 if id == "QB" else _scale(BLOCK_LOSS[kinds[id]], skills[id].strength)

func ball_speed() -> float:
	return _scale(BALL_SPEED, skills.QB.arm)

func longest() -> float:
	return _scale(LONGEST, skills.QB.arm)

## Accurate throws are easier to catch.
func catch_bonus() -> float:
	return _scale(CATCH_BONUS, skills.QB.accuracy)

func kick_reach() -> float:
	return _scale(REACH_FG, skills.K.leg)

func kick_leg(what: String) -> float:
	return _scale(LEG[what], skills.K.leg) if LEG.has(what) else 1.0

func kick_miss() -> float:
	return _scale(MISS, skills.K.aim)

func scatter() -> float:
	return _scale(SCATTER, skills.QB.accuracy)

## Puts the five flex men in a formation, each in the spot that suits him best.
func line_up(formation: String) -> Array:
	var spots: Array = FORMATIONS[formation]
	var best := [INF, []]
	_try_spots(spots, [], 0.0, best)
	return best[1].map(func(n): return spots[n][1])

func _try_spots(spots: Array, pick: Array, cost: float, best: Array) -> void:
	var i := pick.size()
	if cost >= best[0]:
		return
	if i == spots.size():
		best[0] = cost
		best[1] = pick
		return
	for n in spots.size():
		if not n in pick:
			var bad := 0.0 if kinds[CATCHERS[i]] == spots[n][0] else 10.0
			_try_spots(spots, pick + [n], cost + bad + absi(n - i) * 0.1, best)   # otherwise keep them in order

## A player's route in yards from the ball, starting where he lines up and kept on the field.
static func path(play: Dictionary, i: int) -> Array:
	var at: Vector2 = play.spots[i]
	var list := [at]
	for r in play.routes[i]:
		list.append((at + r).clamp(Vector2(-Field.MID + 1.5, -8), Vector2(Field.MID - 1.5, 28)))
	return list

static func color_for(id: String) -> Color:
	return COLORS.get(id, Color.WHITE)
