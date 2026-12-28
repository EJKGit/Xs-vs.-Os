class_name DrawScreen
extends Control
## Draw your five plays right on the field.

signal done

const PLAYS := 5
const LINE := 50.0          ## where the ball sits while you draw
const REACH := 2.2          ## how close a click has to be to a player, in yards
const DEEPEST := 28.0

var team: Team
var field: Field
var plays: Array = []
var now := 0
var moving := false         ## moving players instead of drawing routes
var held := -2              ## who is being dragged: 0 to 4 a flex man, -1 the QB, -2 nobody
var stroke: Array = []
var mouse := Vector2.ZERO
var cards: Array[PlayCard] = []
var info: HoverCard
var tools: Control          ## the buttons on the right

func _init(t: Team, f: Field, saved: Array) -> void:
	team = t
	field = f
	plays = saved

func _ready() -> void:
	size = Vector2(1280, 720)
	field.clear()
	field.look_at_yard(LINE + 10)
	field.los = LINE
	while plays.size() < PLAYS:
		plays.append(blank())
	for i in PLAYS:
		var c := PlayCard.new()
		c.setup(plays[i], i + 1, Vector2(140, 112))
		c.position = Vector2(10, 76 + i * 122)
		c.pressed.connect(open.bind(i))
		add_child(c)
		cards.append(c)
	_tools()
	info = HoverCard.new()
	add_child(info)
	open(0)

func blank() -> Dictionary:
	var p := {"formation": "Single back", "run": false, "rpo": false, "block": "gap", "spots": team.line_up("Single back"), "routes": [[], [], [], [], []], "handoff": 0}
	p.handoff = _back(p)
	return p

## The deepest man in the backfield, who gets the ball unless you choose someone else.
static func _back(p: Dictionary) -> int:
	var best := 0
	for i in Team.CATCHERS.size():
		if p.spots[i].y < p.spots[best].y - 0.1:
			best = i
	return best

## A run needs a path for the runner. A pass needs at least one route. An RPO needs both.
static func ready_to_run(p: Dictionary) -> bool:
	return missing(p) == ""

## What this play still needs, or nothing if it is ready.
static func missing(p: Dictionary) -> String:
	if not p.run:
		return "" if p.routes.any(func(r): return not r.is_empty()) else "Draw a route"
	if p.routes[p.handoff].is_empty():
		return "Draw the runner's path"
	if p.get("rpo", false) and p.routes.filter(func(r): return not r.is_empty()).size() < 2:
		return "Draw a receiver's route"
	return ""

func _tools() -> void:
	if tools:
		remove_child(tools)
		tools.queue_free()
	tools = Control.new()
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tools)
	var p: Dictionary = plays[now]
	var rpo: bool = p.get("rpo", false)
	var no_back := not Team.has_back(p.spots)
	var jet := is_jet(p)
	_tool("Pass", Rect2(1130, 48, 67, 28), _set_type.bind("pass"), not p.run, 14)
	_tool("RPO", Rect2(1203, 48, 67, 28), _set_type.bind("rpo"), rpo, 14).disabled = no_back
	_tool("Run", Rect2(1130, 80, 67, 28), _set_type.bind("run"), p.run and not rpo and not jet, 14).disabled = no_back
	_tool("Jet", Rect2(1203, 80, 67, 28), _set_type.bind("jet"), jet, 14)
	var y := 118.0
	for f in Team.FORMATIONS:
		_tool(f, Rect2(1130, y, 140, 25), _set_formation.bind(f), p.formation == f, 12)
		y += 29
	_tool("Draw", Rect2(1130, 474, 67, 32), _pick.bind(false), not moving)
	_tool("Move", Rect2(1203, 474, 67, 32), _pick.bind(true), moving)
	_tool("Clear", Rect2(1130, 510, 67, 30), clear, false, 14)
	_tool("Auto", Rect2(1203, 510, 67, 30), auto, false, 14)
	if p.run:   # how the line blocks
		var x := 1130
		for b in ["gap", "zone", "pull"]:
			_tool(b.capitalize(), Rect2(x, 554, 45, 32), _set_block.bind(b), p.get("block", "gap") == b, 13)
			x += 47
	_tool("Start" if _all_drawn() else "Next", Rect2(1130, 606, 140, 50), _next, ready_to_run(p))
	var need := UI.label(tools, missing(p), 14, Rect2(1124, 662, 152, 44))
	need.add_theme_color_override("font_color", Color("#ffd166"))

func _tool(text: String, area: Rect2, action: Callable, lit: bool, px := 16) -> Button:
	var b := UI.button(text, action, px, lit)
	b.position = area.position
	b.size = area.size
	tools.add_child(b)
	return b

## A run where the ball goes to someone who is not in the backfield.
static func is_jet(p: Dictionary) -> bool:
	return p.run and p.spots[p.handoff].y >= Team.BACKFIELD

func _set_block(b: String) -> void:
	plays[now].block = b
	_refresh()

func _set_type(kind: String) -> void:
	var p: Dictionary = plays[now]
	var was := is_jet(p)
	if was and kind == "jet":
		return
	if was:
		p.routes[p.handoff] = []   # the sweep path means nothing in another kind of play
	p.run = kind != "pass"
	p.rpo = kind == "rpo"
	if kind == "jet":
		_give_jet(_jet_man(p))
	elif was or kind != "pass":
		p.handoff = _back(p)
	_refresh()

## The closest receiver outside the line.
static func _jet_man(p: Dictionary) -> int:
	var best := -1
	for i in p.spots.size():
		var x: float = absf(p.spots[i].x)
		if p.spots[i].y >= Team.BACKFIELD and x > 6.5 and (best < 0 or x < absf(p.spots[best].x)):
			best = i
	return maxi(best, 0)

## Hands him the ball on the run, with a sweep around the far side to start from.
func _give_jet(who: int) -> void:
	var p: Dictionary = plays[now]
	var at: Vector2 = p.spots[who]
	var far := -1.0 if at.x > 0 else 1.0
	p.handoff = who
	p.routes[who] = [Vector2(-far * -1.5, -3.7), Vector2(far * 9, -3.0), Vector2(far * 14, 4), Vector2(far * 14, 20)].map(func(v): return v - at)

## Routes stay with each player when he moves to his new spot.
func _set_formation(f: String) -> void:
	var p: Dictionary = plays[now]
	var jet := is_jet(p)
	if jet:
		p.routes[p.handoff] = []
	p.formation = f
	p.spots = team.line_up(f)
	p.handoff = _back(p)
	if jet:
		_give_jet(_jet_man(p))
	_check_run()
	_refresh()

## With nobody in the backfield, the play has to be a pass.
func _check_run() -> void:
	if not Team.has_back(plays[now].spots) and not is_jet(plays[now]):
		plays[now].run = false
		plays[now].rpo = false

func _pick(move: bool) -> void:
	moving = move
	_refresh()

func _all_drawn() -> bool:
	return plays.all(func(p): return ready_to_run(p))

func open(i: int) -> void:
	now = i
	_refresh()

func clear() -> void:
	plays[now].routes = [[], [], [], [], []]
	_refresh()

## Fills in a ready-made play of the same kind.
func auto() -> void:
	var p: Dictionary = plays[now]
	var kind := "pass"
	if p.run:
		kind = "rpo" if p.get("rpo", false) else ("jet" if is_jet(p) else "run")
	var choices := Computer.PLAYS.filter(func(c):
		var its: String = "jet" if c.has("back") else (c.type if c.type in ["run", "rpo"] else "pass")
		return its == kind)
	var c: Dictionary = choices.pick_random()
	p.formation = c.formation
	p.spots = team.line_up(c.formation)
	p.routes = c.routes.duplicate(true)
	p.handoff = c.get("back", 1)
	if p.run and not is_jet(p) and p.spots[p.handoff].y >= Team.BACKFIELD:
		p.handoff = _back(p)
	if p.run and p.routes[p.handoff].is_empty():
		p.routes[p.handoff] = [Vector2(2, 7), Vector2(2, 18)]
	_refresh()

func _next() -> void:
	if _all_drawn():
		done.emit()
		return
	for i in range(1, PLAYS):
		if not ready_to_run(plays[(now + i) % PLAYS]):
			open((now + i) % PLAYS)
			return

func _refresh() -> void:
	for i in PLAYS:
		cards[i].play = plays[i]
		cards[i].lit = i == now
		cards[i].queue_redraw()
	_tools()
	queue_redraw()

func _from_ball(screen: Vector2) -> Vector2:
	return field.to_field(screen) - Vector2(Field.MID, LINE)

func _to_view(p: Vector2) -> Vector2:
	return field.to_screen(p + Vector2(Field.MID, LINE))

## The id of any player under a point, linemen included.
func _id_at(p: Vector2) -> String:
	var best := ""
	var reach := 1.3
	for id in Team.ORDER:
		var i := Team.CATCHERS.find(id)
		var at: Vector2 = plays[now].spots[i] if i >= 0 else Team.SPOTS[id]
		if at.distance_to(p) < reach:
			reach = at.distance_to(p)
			best = id
	return best

## The player under a point: a flex man's number, -1 for the QB, -2 for nobody.
func _who(p: Vector2) -> int:
	var best := -2
	var reach := REACH
	for i in range(-1, Team.CATCHERS.size()):
		var at: Vector2 = Team.SPOTS.QB if i < 0 else plays[now].spots[i]
		if at.distance_to(p) < reach:
			reach = at.distance_to(p)
			best = i
	return best

func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouse:
		return
	mouse = _from_ball(e.position)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			held = _who(mouse)
			if held >= 0 and not moving:
				stroke = [plays[now].spots[held]]
			elif held == -1 and (moving or not plays[now].run):
				held = -2
		else:
			_release()
	elif e is InputEventMouseMotion and held > -2:
		if moving:
			plays[now].spots[held] = _legal(mouse, held)
			plays[now].formation = ""   # no longer a standard formation
			cards[now].queue_redraw()
		elif held >= 0:
			var p := mouse.clamp(Vector2(-Field.MID + 1, -8), Vector2(Field.MID - 1, DEEPEST))
			if p.distance_to(stroke[-1]) > 0.4:
				stroke.append(p)
	info.show_for(team, _id_at(mouse) if held == -2 else "", e.position)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and info:
		info.visible = false

func _release() -> void:
	if held > -2 and not moving:
		if held == -1:
			var to := _who(mouse)
			if to >= 0:
				var p: Dictionary = plays[now]
				if is_jet(p):
					p.routes[p.handoff] = []
				if p.spots[to].y >= Team.BACKFIELD:
					p.rpo = false
					_give_jet(to)
				else:
					p.handoff = to
		else:
			var at: Vector2 = plays[now].spots[held]
			var line := tidy(stroke)
			# A plain click wipes his route.
			var play: Dictionary = plays[now]
			play.routes[held] = line.slice(1).map(func(p): return p - at) if line.size() > 1 and _length(stroke) > 1.5 else []
			# Drawing for another back makes him the runner, if the first one has no path.
			if play.run and not is_jet(play) and at.y < Team.BACKFIELD and play.routes[play.handoff].is_empty() and not play.routes[held].is_empty():
				play.handoff = held
	held = -2
	stroke = []
	_check_run()
	_refresh()

## Everyone starts behind the line, in bounds, and not on top of a teammate.
func _legal(p: Vector2, who: int) -> Vector2:
	p = p.clamp(Vector2(-Field.MID + 1.5, -9), Vector2(Field.MID - 1.5, -1))
	if absf(p.x) < 5.4 and p.y > -2.4:
		p.y = -2.4
	for i in range(-1, Team.CATCHERS.size()):
		if i == who:
			continue
		var at: Vector2 = Team.SPOTS.QB if i < 0 else plays[now].spots[i]
		if p.distance_to(at) < 1.6:
			return plays[now].spots[who]
	return p

static func _length(line: Array) -> float:
	var sum := 0.0
	for i in range(1, line.size()):
		sum += line[i].distance_to(line[i - 1])
	return sum

## Turns a hand-drawn stroke into a clean route: no hook at the start, no tiny legs,
## no slight kinks, and nearly straight lines made straight.
static func tidy(raw: Array) -> Array:
	if raw.size() < 2:
		return raw
	var start: Vector2 = raw[0]
	var first := 1
	while first < raw.size() - 1 and start.distance_to(raw[first]) < 1.2:
		first += 1
	var line := smooth([start] + raw.slice(first))
	# Drop legs too short to be a real cut.
	var i := 1
	while i < line.size() - 1:
		if line[i].distance_to(line[i - 1]) < 1.6:
			line.remove_at(i)
		else:
			i += 1
	if line.size() > 2 and line[-1].distance_to(line[-2]) < 1.6:
		line.remove_at(line.size() - 1)
	# Merge bends too slight to be a real cut.
	i = 1
	while i < line.size() - 1:
		if absf((line[i] - line[i - 1]).angle_to(line[i + 1] - line[i])) < deg_to_rad(16):
			line.remove_at(i)
		else:
			i += 1
	# Straight up the field, or straight across it.
	for n in range(1, line.size()):
		var leg: Vector2 = line[n] - line[n - 1]
		if absf(leg.x) < absf(leg.y) * 0.16:
			line[n].x = line[n - 1].x
		elif absf(leg.y) < absf(leg.x) * 0.16:
			line[n].y = line[n - 1].y
	return line

## Drops the wobble from a line and keeps the corners.
static func smooth(line: Array, slack := 0.8) -> Array:
	if line.size() < 3:
		return line
	var far := 0.0
	var at := 0
	for i in range(1, line.size() - 1):
		var on := Geometry2D.get_closest_point_to_segment(line[i], line[0], line[-1])
		if on.distance_to(line[i]) > far:
			far = on.distance_to(line[i])
			at = i
	if far < slack:
		return [line[0], line[-1]]
	return smooth(line.slice(0, at + 1), slack) + smooth(line.slice(at), slack).slice(1)

func _draw() -> void:
	var p: Dictionary = plays[now]
	draw_line(_to_view(Vector2(-Field.MID, 0)), _to_view(Vector2(Field.MID, 0)), Color("#8fb8d8"), 2.5)
	for i in Team.CATCHERS.size():
		var c := Team.color_for("S%d" % (i + 1))
		var line := PackedVector2Array([_to_view(p.spots[i])])
		if held == i and not moving:
			for q in stroke:
				if q.distance_to(stroke[0]) > 1.2 or line.size() > 1:
					line.append(_to_view(q))
		else:
			line = PackedVector2Array(Team.path(p, i).map(_to_view))
		if line.size() > 1:
			Field.route(self, line, c, 4, 11)
	var qb := _to_view(Team.SPOTS.QB)
	if held == -1:
		draw_dashed_line(qb, _to_view(mouse), Color.WHITE, 3, 8)
	elif p.run:
		draw_dashed_line(qb, _to_view(p.spots[p.handoff]), Color.WHITE, 3, 8)
	var near := _who(mouse) if held == -2 else held
	if p.run and p.routes[p.handoff].is_empty() and held == -2:
		near = p.handoff if near == -2 else near
	for id in Team.SPOTS:
		_o(_to_view(Team.SPOTS[id]), Color.TRANSPARENT, id == "QB" and near == -1 and p.run and not moving)
	for i in Team.CATCHERS.size():
		_o(_to_view(p.spots[i]), Team.color_for("S%d" % (i + 1)), near == i)

func _o(at: Vector2, fill: Color, ring: bool) -> void:
	if ring:
		draw_arc(at, 19, 0, TAU, 28, Color("#ffd166"), 3, true)
	draw_circle(at, 10, Color("#1f3b31"))
	draw_circle(at, 6, fill)
	draw_arc(at, 10, 0, TAU, 24, Color.WHITE, 3.5, true)
