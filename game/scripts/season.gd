class_name Season
## A season: 16 teams in four divisions. Twelve games: each division rival twice and six random teams from
## the other divisions. Then the four division winners and the next four best teams go to the playoffs.
## Team 0 is always you. It is saved after every game.

const SAVE := "user://season_v2.save"
const DIVISIONS := ["East", "North", "South", "West"]
const OTHERS := 6           ## games against teams outside your division
const WIN_POINTS := 2       ## skill points you earn on each side of the ball
const LOSS_POINTS := 1

## How good each star level is. Three stars is about the same as the single-game computer.
const OFFENSE_LEVEL := [42, 53, 63, 74, 86]         ## skill points on offense
const DEFENSE_LEVEL := [1.4, 2.0, 2.6, 3.2, 3.9]    ## average skill on defense

const PACE := [0.94, 0.97, 1.0, 1.02, 1.04]         ## how fast they are next to you with the same skills

## The rivals. You and the first three are the East, the next four the North, then the South and the West.
## style changes what they like to call: run, quick, deep on offense, and any defensive call by name.
const RIVALS := [
	{"name": "Bulls", "logo": "bull", "spare": "horseshoe", "stars": 2, "about": "Runs the ball a lot", "color": Color("#8a5a3c"), "style": {"run_more": 0.22, "run": 1.5}},
	{"name": "Foxes", "logo": "fox", "spare": "paw", "stars": 3, "about": "Quick, short passes", "color": Color("#b5652b"), "style": {"run_more": -0.12, "quick": 2.2, "press": 2.0}},
	{"name": "Miners", "logo": "picks", "spare": "hammer", "stars": 4, "about": "Hard to run against", "color": Color("#6b6f78"), "style": {"run_more": 0.12, "run": 2.4}},
	{"name": "Herons", "logo": "heron", "spare": "eagle", "stars": 1, "about": "Young team, still learning", "color": Color("#4a7fa5"), "style": {}},
	{"name": "Owls", "logo": "owl", "spare": "pine", "stars": 2, "about": "Keeps everything in front", "color": Color("#7d6b4a"), "style": {"cover 4": 2.6, "zone": 1.5}},
	{"name": "Sharks", "logo": "shark", "spare": "fin", "stars": 3, "about": "Loves to throw deep", "color": Color("#2f6f8f"), "style": {"run_more": -0.08, "deep": 2.4, "cover 2": 1.8}},
	{"name": "Yetis", "logo": "bigfoot", "spare": "snowflake", "stars": 5, "about": "Good at everything", "color": Color("#7a5fa8"), "style": {}},
	{"name": "Vipers", "logo": "viper", "spare": "skull", "stars": 2, "about": "Blitzes often", "color": Color("#4f8a4a"), "style": {"blitz": 2.6, "double blitz": 3.0}},
	{"name": "Comets", "logo": "comet", "spare": "rocket", "stars": 3, "about": "Passes on almost every down", "color": Color("#3b55a0"), "style": {"run_more": -0.25}},
	{"name": "Scorpions", "logo": "scorpion", "spare": "cactus", "stars": 3, "about": "Crowds your receivers", "color": Color("#a03b3b"), "style": {"press": 3.5, "man": 1.4}},
	{"name": "Wolves", "logo": "wolf", "spare": "moon", "stars": 4, "about": "Blitzes, then throws deep", "color": Color("#56657a"), "style": {"deep": 2.0, "blitz": 2.0, "double blitz": 2.0}},
	{"name": "Geckos", "logo": "gecko", "spare": "frog", "stars": 1, "about": "Takes big chances", "color": Color("#3f9a7c"), "style": {"deep": 2.6, "blitz": 1.8}},
	{"name": "Moose", "logo": "moose", "spare": "axe", "stars": 2, "about": "Slow and steady runs", "color": Color("#6e4a35"), "style": {"run_more": 0.18, "zone": 1.6}},
	{"name": "Knights", "logo": "helmet", "spare": "swords", "stars": 4, "about": "Gives up nothing deep", "color": Color("#8a8f3c"), "style": {"run_more": 0.08, "cover 2": 2.0, "cover 4": 2.4}},
	{"name": "Dragons", "logo": "dragon", "spare": "flame", "stars": 5, "about": "No weak spots", "color": Color("#a8402f"), "style": {"blitz": 1.4}},
]

var length := 180.0         ## seconds in a quarter
var teams: Array = []       ## name, stars, wins, losses, points scored and allowed, and each rival's players
var weeks: Array = []       ## each week: eight pairs of team numbers
var results: Array = []     ## each week played: [team, team, score, score] for every game
var stage := "season"       ## season, quarterfinal, semifinal, final or over
var pairs: Array = []       ## the playoff games to play now
var champion := -1
var offense := {}           ## your team, defense and plays, packed for saving
var defense := {}
var plays: Array = []
var extra := 0              ## skill points earned so far, on each side

static func exists() -> bool:
	return FileAccess.file_exists(SAVE)

static func erase() -> void:
	if exists():
		DirAccess.remove_absolute(SAVE)

func start(quarter: float) -> void:
	length = quarter
	teams = [_blank("You", 0)]
	for r in RIVALS:
		var t := _blank(r.name, r.stars)
		t.offense = _pack(Computer.build_team(OFFENSE_LEVEL[r.stars - 1], 5 if r.stars > 3 else 4))
		t.defense = _pack(_build_defense(r))
		teams.append(t)
	# Six weeks inside the divisions: everyone plays each rival twice.
	weeks = []
	for r in [[0, 1, 2, 3], [0, 2, 1, 3], [0, 3, 1, 2]]:
		var games := []
		for d in 4:
			games.append([d * 4 + r[0], d * 4 + r[1]])
			games.append([d * 4 + r[2], d * 4 + r[3]])
		weeks.append(games)
		weeks.append(games.map(func(g): return [g[1], g[0]]))   # one at each home
	# Six more against random teams from other divisions, nobody twice.
	var met := {}
	while weeks.size() < 6 + OTHERS:
		var games := _mixed_week(met)
		if games.is_empty():     # painted into a corner: begin these again
			met = {}
			weeks.resize(6)
			continue
		for g in games:
			met[[mini(g[0], g[1]), maxi(g[0], g[1])]] = true
		weeks.append(games)
	# The first team in each pair is at home. You get three of these at home.
	var mine := []
	for w in weeks.slice(6):
		for g in w:
			if randf() < 0.5:
				g.reverse()
			if 0 in g:
				mine.append(g)
	mine.shuffle()
	for i in mine.size():
		if (mine[i][0] == 0) != (i < OTHERS / 2):
			mine[i].reverse()
	_put_in_order()

static func division_of(i: int) -> int:
	return i / 4

func _mixed_week(met: Dictionary) -> Array:
	for again in 60:
		var left := range(teams.size())
		left.shuffle()
		var games := []
		while left:
			var a: int = left.pop_back()
			var can := left.filter(func(b): return division_of(a) != division_of(b) and not met.has([mini(a, b), maxi(a, b)]))
			if can.is_empty():
				break
			var b: int = can.pick_random()
			left.erase(b)
			games.append([a, b])
		if games.size() == teams.size() / 2:
			return games
	return []

## Your schedule gets harder as it goes, give or take, with some weeks between the two games against a rival.
func _put_in_order() -> void:
	var best := []
	var least := INF
	for again in 300:
		var order := {}
		for i in weeks.size():
			order[i] = teams[_other(weeks[i])].stars + randf_range(-2.0, 2.0)
		var list := order.keys()
		list.sort_custom(func(a, b): return order[a] < order[b])
		var cost := randf()
		for a in list.size():
			for b in range(a + 1, list.size()):
				var x := _other(weeks[list[a]])
				var y := _other(weeks[list[b]])
				if x == y:
					cost += maxi(0, 4 - (b - a)) * 6
				cost += maxi(0, teams[x].stars - teams[y].stars) * 0.4
		if cost < least:
			least = cost
			best = list
	weeks = best.map(func(i): return weeks[i])

func _blank(name: String, stars: int) -> Dictionary:
	return {"name": name, "stars": stars, "w": 0, "l": 0, "pf": 0, "pa": 0}

static func _pack(t: Team) -> Dictionary:
	return {"kinds": t.kinds, "skills": t.skills, "names": t.names}

## A defense with the right number of points, spread out but leaning toward what the team is known for.
static func _build_defense(r: Dictionary) -> Team:
	var t := Team.new(true)
	var spots := []
	for id in Team.DEFENDERS:
		for s in t.skills[id]:
			spots.append([id, s])
	t.cap = roundi(spots.size() * DEFENSE_LEVEL[r.stars - 1])
	for p in spots:
		t.put(p[0], p[1], 1)
	while t.left() > 0:
		var p: Array = spots.pick_random()
		if t.skills[p[0]][p[1]] < 5:
			t.put(p[0], p[1], t.skills[p[0]][p[1]] + 1)
	return t

## A rival never wears your logo. If you took his, he uses his spare one.
func rival(i: int) -> Dictionary:
	var r: Dictionary = RIVALS[i - 1]
	if Badge.mine.get("logo") == r.logo:
		r = r.duplicate()
		r.logo = r.spare
	return r

# ------------------------------------------------------------------ what is next

static func _other(games: Array) -> int:
	for g in games:
		if 0 in g:
			return g[1] if g[0] == 0 else g[0]
	return -1

func games_now() -> Array:
	return weeks[results.size()] if stage == "season" else pairs

## The team you play next, or -1 if you have no game.
func opponent() -> int:
	return -1 if stage == "over" else _other(games_now())

## Whether your next game is on your field.
func at_home() -> bool:
	return games_now().any(func(g): return g[0] == 0)

func badge_of(i: int) -> Dictionary:
	return rival(i) if i > 0 else Badge.mine

func name_of(i: int) -> String:
	return RIVALS[i - 1].name if i > 0 else Badge.my_name()

func headline() -> String:
	match stage:
		"season":
			return "Week %d of %d" % [results.size() + 1, weeks.size()]
		"quarterfinal":
			return "Quarterfinal"
		"semifinal":
			return "Semifinal"
		"final":
			return "Championship"
	return "Season over"

func record_of(i: int) -> String:
	return "%d-%d" % [teams[i].w, teams[i].l]

## Best team first: wins, then points scored minus points allowed.
func standings() -> Array:
	return _ranked(range(teams.size()))

func division(d: int) -> Array:
	return _ranked(range(d * 4, d * 4 + 4))

## The eight playoff teams as things stand: the division winners first, then the best of the rest.
func playoff_teams() -> Array:
	var first := _ranked(range(4).map(func(d): return division(d)[0]))
	return first + standings().filter(func(i): return not i in first).slice(0, 4)

func _ranked(list: Array) -> Array:
	list.sort_custom(func(a, b):
		var x: Dictionary = teams[a]
		var y: Dictionary = teams[b]
		if x.w != y.w:
			return x.w > y.w
		if x.pf - x.pa != y.pf - y.pa:
			return x.pf - x.pa > y.pf - y.pa
		return a < b)
	return list

# ------------------------------------------------------------------ results

## Your game is over. The other games are played too, and the season moves on.
func finish_game(mine: int, theirs: int) -> void:
	extra += WIN_POINTS if mine > theirs else LOSS_POINTS
	var done := []
	for g in games_now():
		if 0 in g:
			done.append([g[0], g[1], mine if g[0] == 0 else theirs, theirs if g[0] == 0 else mine])
		else:
			done.append(_play_out(g[0], g[1]))
	_enter(done)

func _enter(done: Array) -> void:
	results.append(done)
	var winners := []
	for g in done:
		winners.append(g[0] if g[2] > g[3] else g[1])
		if stage == "season":
			_count(g[0], g[2], g[3])
			_count(g[1], g[3], g[2])
	match stage:
		"season":
			if results.size() == weeks.size():
				var top := playoff_teams()
				stage = "quarterfinal"
				pairs = [[top[0], top[7]], [top[3], top[4]], [top[1], top[6]], [top[2], top[5]]]
		"quarterfinal":
			stage = "semifinal"
			pairs = [_better_first(winners[0], winners[1]), _better_first(winners[2], winners[3])]
		"semifinal":
			stage = "final"
			pairs = [_better_first(winners[0], winners[1])]
		"final":
			stage = "over"
			champion = winners[0]
			pairs = []
	# Once you are out, the rest is played without you.
	if stage in ["quarterfinal", "semifinal", "final"] and _other(pairs) < 0:
		_enter(pairs.map(func(g): return _play_out(g[0], g[1])))

## The better team gets the home game.
func _better_first(a: int, b: int) -> Array:
	var order := playoff_teams()
	return [a, b] if order.find(a) < order.find(b) else [b, a]

func _count(i: int, us: int, them: int) -> void:
	teams[i].w += 1 if us > them else 0
	teams[i].l += 1 if us < them else 0
	teams[i].pf += us
	teams[i].pa += them

## A believable score between two computer teams.
func _play_out(a: int, b: int) -> Array:
	var gap: float = teams[a].stars - teams[b].stars
	var x := _points(20 + gap * 4)
	var y := _points(20 - gap * 4)
	if x == y:
		if randf() < 0.5 + gap * 0.12:
			x += 3
		else:
			y += 3
	return [a, b, x, y]

static func _points(about: float) -> int:
	var tds := maxi(0, roundi(randfn(about * 0.115, 1.0)))
	return tds * 7 + 3 * ([0, 1, 1, 2, 2, 3].pick_random())

# ------------------------------------------------------------------ saving

const KEPT := ["length", "teams", "weeks", "results", "stage", "pairs", "champion", "offense", "defense", "plays", "extra"]

## Remembers your team and saves the whole season.
func keep(team: Team, your_defense: Team, drawn: Array) -> void:
	offense = _pack(team)
	defense = _pack(your_defense)
	plays = drawn
	save()

func save() -> void:
	var d := {}
	for k in KEPT:
		d[k] = get(k)
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_var(d)

static func load_saved() -> Season:
	var f := FileAccess.open(SAVE, FileAccess.READ) if exists() else null
	var d = f.get_var() if f else null
	if not d is Dictionary or not d.has_all(KEPT) or d.teams.size() != RIVALS.size() + 1:
		return null
	var s := Season.new()
	for k in KEPT:
		s.set(k, d[k])
	return s
