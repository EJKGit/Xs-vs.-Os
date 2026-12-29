extends Node2D
## Runs the game: title, teams, plays, then one drive or a full game. Each play itself runs in field.gd.

enum { TITLE, BUILD, SKETCH, PICK, SETUP, KICK, LIVE, RESULT, OVER }
enum { OFFENSE, DEFENSE, FULL, ONLINE, SEASON }

const TEST_LINE := 40.0    ## where every play starts in testing
const RESULT_TIME := 1.8   ## seconds before the next play menu
const UNSEEN := {"run": false, "handoff": 0, "routes": [[], [], [], [], []],
	"spots": [Vector2(-19, -1), Vector2(-2.6, -5.8), Vector2(5.8, -1.2), Vector2(12, -1.4), Vector2(19, -1)]}
const SNAP_WAIT := 8.0     ## seconds before the computer snaps on its own in a drive
const HURRY_PICK := 12.0   ## when the computer hurries, it snaps this long after the last play, ready or not
const DOUBLE_TAP := 0.28   ## seconds between two taps for a juke
const FAST := 6.0          ## how much quicker time passes while the computer runs out the clock
const SAME_PLAY := 0.65    ## chance the computer keeps its play after a timeout
const SAVE := "user://offense_v4.save"
const DEFENSE_SAVE := "user://defense_v4.save"

const HELP_OFFENSE := """TEAM
Make each flex player a receiver (WR), running back (RB) or tight end (TE), then spend all 60 points.
Click a box to fill up to it. Click the last filled box to take a point back.
Speed: runs faster. Strength: harder to tackle, better blocker.
Catching: wins contested balls, reaches farther, drops fewer hard ones.
Arm strength: faster, longer throws. Accuracy: throws land where you click.
Kicker: leg adds distance and hang time to every kick. Accuracy steadies the aim.

DRAWING PLAYS
Pick a play type and a formation, then drag from a player to draw his route. Click him to erase it: he blocks.
Run: the path you draw is the lane, and the line blocks for it. RPO: needs a run path and at least one route.
Jet: a receiver runs across before the snap and takes the ball at full speed.
Gap: the line opens a hole at your lane. Good inside. Zone: the whole line pushes to one side. Good outside.
Pull: a guard runs out in front of the back and hits the first man there. Good around the edge.
Drag from the quarterback to change who gets the ball. Move: drag a player to a new spot. Auto: draws one for you.

PLAYING
Pick a play: number key or click. Space: snap. Click any spot to throw there, so lead your receiver.
Move: WASD or arrow keys. You steer whoever has the ball. Before a handoff, the play runs by itself.
Juke: double tap left or right. Wait until he is close, then cut the opposite way he is moving. Speed helps.
Space: truck. Strength helps. Throw out of bounds to avoid a sack.
RPO: Space hands off while the back is close, click throws, or run with it. Linebackers step up? Throw. Drop back? Hand off.
The defense catches on when you repeat a play.
"""

const HELP_DEFENSE := """TEAM
Spend all 60 points. Click a box to fill up to it. Click the last filled box to take a point back.
Speed: runs faster. Tackling: brings runners down faster. Pass rush: beats blocks sooner.
Coverage: reacts to throws sooner, with more break-ups and interceptions.

PLAYING
Point at a call to see it on the field, then click to pick it. Lines show each X's job.
Red: rush. Purple: cover that man. Blue: guard that spot.
Switch players any time: click an X, or press Tab. During a play, Tab takes the X nearest the ball.
Move: WASD or arrow keys. At the snap, your X waits for you. If you switch to another one, he keeps doing his job until you move him.
Space: dive, or tap it to break a block.
You see their formation after you pick. Space starts the play.
The computer snaps by itself after a few seconds.
"""

const HELP_BOTH := """
KICKS
1. The target floats around. Space or click locks it and starts the power. Allow for the wind.
2. Press again to set the power and kick. Field goals: green clears the bar. Punts and kickoffs: stop on the gold line to reach the target, and it hangs longer too.
Red: it hooks left or right. Past the orange line, a punt is a touchback.
4th down: K kicks, P punts. F: call a fair catch on a punt. Steer away from a kick to let it bounce.
A kickoff with almost no power is an onside kick.
T: timeout, three each half. Before the snap, it lets you pick again. Esc: pause.
Clock: NFL rules. It stops for incomplete passes, scores, turnovers and the two-minute warning. Out of bounds stops it briefly, or until the snap in the last 2:00 of the 2nd quarter and 5:00 of the 4th.
You have 40 seconds to snap, or 25 after a stoppage. Overtime: both teams get the ball, then the next score wins.
Interceptions are live. Yours: run it back. Theirs: tackle him. Tab takes the closest man, Space dives.
Season: 16 teams, from one star to five. Division winners and the next four best make the playoffs. Games earn skill points.
Online: make a room and give the other player the code.
Enter: skip ahead after a play. Point at a player before the snap to see his skills.
Bottom bar: full means tackled. A longer bar is a stronger runner.
Blue line: start of the play. Yellow line: first down."""

@onready var field: Field = $Field

var team: Team
var mode := OFFENSE
var game: Game             ## the full game being played, or null
var my_defense: Team
var rival: Team            ## the computer's offense, when you play defense
var rival_play := {}
var shown_play := {}       ## the formation you have already seen, after a timeout
var their_call := "man"    ## the computer's defense on this play
var last_call := "man"     ## the last defense you picked
var notes: Computer.Notes  ## what the computer has learned about your defense
var quarter_length := 180.0
var kicking := ""          ## the kick being played: goal, extra, punt, kickoff or empty
var season: Season
var style := {}            ## what the team you are playing likes to call
var link: Online           ## the other player, in an online game
var rival_defense: Team
var rival_badge := {}
var rival_plays: Array = []
var rival_used := [0, 0, 0, 0, 0]
var guest_call := "man"
var redo := false          ## picking again after a timeout
var picking := 0.0         ## how long you have been picking a defense
var breeze := Vector2.ZERO ## this game's wind, in mph
var tap_side := 0          ## last direction tapped: -1 left, 1 right
var tap_time := -9.0
var now := 0.0
var on_offense := true
var snap_timer := 0.0
var plays: Array = []
var used := [0, 0, 0, 0, 0]    ## times each play has been run this drive
var runs := 0.0
var passes := 0.0
var current := 0
var screen := TITLE
var down := 1
var los := TEST_LINE
var sticks := TEST_LINE + 10
var plays_run := 0
var result_timer := 0.0
var tests: VBoxContainer    ## the buttons down the right side in testing

var layer: CanvasLayer
var page: Control           ## the team or drawing screen, while one is open
var hud: Label
var board: Board
var stop_button: Button     ## timeout
var pause_button: Button
var pause: PauseScreen
var spike_button: Button
var kneel_button: Button
var quit: Button
var banner: Label
var menu: HBoxContainer
var calls: Control          ## the list of defensive calls
var help: Control
var help_text: Label
var help_more: Label
var info: HoverCard         ## name and skills of the player you point at before the snap
var mouse := Vector2.ZERO

func _ready() -> void:
	randomize()
	for a in {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN]}.keys():
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			for k in {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN]}[a]:
				var e := InputEventKey.new()
				e.physical_keycode = k
				InputMap.action_add_event(a, e)
	Badge.start()
	Badge.studio = Node.new()
	Badge.pictures = {}
	add_child(Badge.studio)
	_build_ui()
	pause = PauseScreen.new()
	pause.asked.connect(func(on: bool): if online(): link.send({"t": "pause", "on": on}))
	layer.add_child(pause)
	field.play_over.connect(_on_play_over)
	field.kicked.connect(_kick_ready)
	show_title()

# ------------------------------------------------------------------ interface

func _build_ui() -> void:
	layer = CanvasLayer.new()
	add_child(layer)
	hud = UI.label(layer, "", 18, Rect2(14, 12, 148, 120), HORIZONTAL_ALIGNMENT_LEFT)
	board = Board.new()
	layer.add_child(board)
	stop_button = _side_button("Timeout", call_timeout, 300)
	spike_button = _side_button("Spike", func(): _pick({"kick": "spike"}) if online() else _announce(game.spike()), 350)
	kneel_button = _side_button("Kneel", func(): _pick({"kick": "kneel"}) if online() else _announce(game.kneel()), 400)
	pause_button = _side_button("Pause", pause_game, 450)
	tests = VBoxContainer.new()
	tests.position = Vector2(1132, 90)
	tests.add_theme_constant_override("separation", 8)
	layer.add_child(tests)
	banner = UI.label(layer, "", 28, Rect2(160, 60, 960, 150))
	banner.add_theme_constant_override("outline_size", 12)
	banner.add_theme_color_override("font_outline_color", Color("#10201a"))
	menu = HBoxContainer.new()
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 12)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.size = Vector2(1280, 170)
	layer.add_child(menu)
	calls = Control.new()
	calls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(calls)
	info = HoverCard.new()
	layer.add_child(info)
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	var key := UI.label(top, "I", 15, Rect2(1242, 12, 26, 26))
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var cap := StyleBoxFlat.new()
	cap.bg_color = Color(1, 1, 1, 0.08)
	cap.border_color = Color(1, 1, 1, 0.5)
	cap.set_border_width_all(1)
	cap.set_corner_radius_all(5)
	key.add_theme_stylebox_override("normal", cap)
	help = ColorRect.new()
	help.color = Color(0.04, 0.09, 0.07, 0.96)
	help.position = Vector2(20, 20)
	help.size = Vector2(1210, 680)
	help.visible = false
	top.add_child(help)
	help.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			toggle_help())
	quit = UI.button("Quit to Menu", func():
		toggle_help()
		show_title(), 16, false)
	quit.position = Vector2(1040, 624)
	quit.size = Vector2(150, 40)
	help.add_child(quit)
	help_text = UI.label(help, "", 13, Rect2(28, 22, 560, 640), HORIZONTAL_ALIGNMENT_LEFT)
	help_more = UI.label(help, "", 13, Rect2(622, 22, 560, 640), HORIZONTAL_ALIGNMENT_LEFT)
	for l in [help_text, help_more]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _side_button(text: String, action: Callable, y: float) -> Button:
	var b := UI.button(text, action, 16, false)
	b.position = Vector2(1135, y)
	b.size = Vector2(130, 42)
	layer.add_child(b)
	return b

func _clear_menu(y := 540) -> void:
	menu.visible = true
	menu.position.y = y
	for c in calls.get_children():
		calls.remove_child(c)
		c.queue_free()
	for c in menu.get_children():
		menu.remove_child(c)
		c.queue_free()

func _button(text: String, action: Callable, lit := true) -> void:
	var b := UI.button(text, action, 19, lit)
	b.custom_minimum_size = Vector2(230, 56)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.add_child(b)

func _small_button(text: String, action: Callable) -> void:
	_button(text, action)
	menu.get_child(-1).custom_minimum_size = Vector2(140, 64)

func _open(p: Control) -> void:
	_close()
	page = p
	layer.add_child(p)
	_clear_menu()
	banner.text = ""

func _close() -> void:
	if page:
		layer.remove_child(page)
		page.queue_free()
		page = null

func _update_hud() -> void:
	hud.visible = screen in [PICK, SETUP, KICK, LIVE, RESULT]
	board.visible = hud.visible and game != null
	stop_button.visible = hud.visible and can_timeout()
	pause_button.visible = can_pause()
	tests.visible = testing() and screen == PICK
	var mine: bool = hud.visible and game != null and on_offense and screen in [PICK, SETUP] and not game.converting
	spike_button.visible = mine and game.can_spike()
	kneel_button.visible = mine and game.can_kneel()
	if not hud.visible:
		return
	board.game = game
	board.play_clock = game != null and not game.converting and (screen in [PICK, SETUP] or (screen == KICK and kicking in ["goal", "punt"]))
	board.queue_redraw()
	var need := "goal" if sticks >= 100 else str(maxi(1, ceili(sticks - los)))
	hud.text = "%s and %s\n%s" % [["1st", "2nd", "3rd", "4th"][mini(down, 4) - 1], need, _spot_text(los)]
	if game and los == 97.0 and sticks == 100.0 and (game.converting or screen == RESULT):
		hud.text = "Conversion"
	if screen in [KICK, LIVE, RESULT] and kicking != "":
		hud.text = {"goal": "Field goal\n%d yards" % _kick_distance(), "extra": "Extra point", "punt": "Punt", "kickoff": "Kickoff"}[kicking]

func _spot_text(y: float) -> String:
	var n := clampi(roundi(y), 1, 99)
	if n == 50:
		return "Midfield"
	var mine := (n < 50) == on_offense
	return "%s %d" % ["Your" if mine else "Their", mini(n, 100 - n)]

## Opens or closes the instructions. The game waits while they are open.
func toggle_help() -> void:
	quit.visible = screen != TITLE
	var defending := not on_offense and screen >= PICK
	if screen == BUILD:
		defending = page is TeamScreen and page.team == my_defense
	# Two columns: team, drawing and kicks on the left, playing and the clock on the right.
	var side := HELP_DEFENSE if defending else HELP_OFFENSE
	var cut := side.find("PLAYING")
	var end := HELP_BOTH.find("4th down:")
	help_text.text = side.left(cut) + HELP_BOTH.left(end).strip_edges()
	help_more.text = side.substr(cut) + "\n" + HELP_BOTH.substr(end)
	help.visible = not help.visible
	field.set_physics_process(not help.visible or online())

# ------------------------------------------------------------------ online

func online() -> bool:
	return link != null and link.playing

func hosting() -> bool:
	return online() and link.hosting

func guest() -> bool:
	return online() and not link.hosting

## The instructions stop a solo game. Online, the other player is still going.
func _paused() -> bool:
	return help.visible and not online()

func _unlink() -> void:
	if link:
		link.close()
		remove_child(link)
		link.queue_free()
		link = null
	field.mirror = false
	field.them = null

func _go_online() -> void:
	if online():
		_ready_for_more()
		return
	screen = SKETCH
	field.clear()
	field.look_at_yard(50)
	if link == null:
		link = Online.new(self)
		link.process_mode = Node.PROCESS_MODE_ALWAYS   # still listens while paused
		add_child(link)
	var l := Lobby.new(link, quarter_length)
	l.back.connect(show_title)
	_open(l)

func pack_team(t: Team) -> Dictionary:
	return {"kinds": t.kinds, "skills": t.skills, "names": t.names}

static func _unpack(d: Dictionary, t: Team) -> Team:
	for part in ["kinds", "names", "skills"]:   # anyone missing from an older save keeps his empty skills
		t.get(part).merge(d[part], true)
	return t

func take_rival(d: Dictionary) -> void:
	rival = _unpack(d.team, Team.new())
	rival_defense = _unpack(d.defense, Team.new(true))
	rival_plays = d.plays
	rival_badge = Badge.check(d.get("badge"))

## Both players are in. The host starts the game, and the guest gets a copy to look at.
func link_start() -> void:
	if link.hosting:
		start_game()
		return
	_close()
	_dress_field()
	game = Game.new(link.length)
	field.team = team
	game.names = ["You", "Opponent"]
	banner.text = ""
	_clear_menu()

## Whose field it is, and the names and logos on the scoreboard. Online, the room's maker is at home.
func _dress_field() -> void:
	var foe := {}
	var here := true
	if online():
		foe = rival_badge
		here = link.hosting
	elif season:
		foe = Badge.check(season.badge_of(season.opponent()))
		here = season.at_home()
	Turf.home = Badge.mine if here else foe
	board.badges = [Badge.mine, foe]

func link_sync() -> void:
	if screen in [PICK, SETUP, KICK, LIVE, RESULT]:
		down = game.down
		if screen != LIVE:
			los = 97.0 if game.converting else game.los
			sticks = 100.0 if game.converting else game.sticks

## Time to pick for the next down.
func link_pick() -> void:
	_close()
	field.mirror = false
	_sync()
	kicking = ""
	_show_pick()

func link_lineup(m: Dictionary) -> void:
	_close()
	_sync()
	screen = m.screen
	kicking = m.kicking
	field.choosing = false
	field.show_lineup(m.f)
	banner.text = ""
	_clear_menu()
	plays_run += 1

## Host: both have picked.
func link_line_up(i: int, call_name: String) -> void:
	field.choosing = false
	their_call = call_name
	field.user_offense = on_offense
	if on_offense:
		current = i
		field.known = minf(used[i] * 0.18, 0.7)
		field.setup(team, plays[i], call_name, los, sticks, rival_defense)
	else:
		current = i
		field.known = minf(rival_used[i] * 0.18, 0.7)
		field.setup(rival, rival_plays[i], call_name, los, sticks, my_defense)
	screen = SETUP
	banner.text = ""
	_clear_menu()
	link.line_up()

## Your pick for this down.
func _pick(choice: Dictionary) -> void:
	if link.hosting:
		link.take_choice(0, choice)
	else:
		link.send({"t": "choice", "c": choice})
	if screen == PICK:
		_clear_menu()
		banner.text = "Waiting"

func can_pause() -> bool:
	return game != null and screen in [PICK, SETUP, KICK, LIVE, RESULT] and not help.visible

## Online, this stops both computers, and either player can go on.
func pause_game() -> void:
	if can_pause():
		pause._ask(true)

func link_lost(words: String) -> void:
	pause.stop_now()
	_close()
	game = null
	field.clear()
	_unlink()
	screen = OVER
	banner.text = "\n" + words
	_clear_menu(270)
	_button("Menu", show_title)

## You are done with halftime, or want another game.
func _ready_for_more() -> void:
	_close()
	screen = OVER
	field.clear()
	banner.text = "\nWaiting for the other player"
	_clear_menu(290)
	_button("Menu", show_title, false)
	link.ready_up()

func timeout_by(who: int) -> void:
	if not can_timeout(who):
		return
	game.timeout(who)
	if screen == SETUP:
		_announce("Timeout, %s" % game.names[who])

## Things a player does during a play. The host does them, the guest asks for them.
func act(what: String, value = null) -> void:
	if guest():
		link.send({"t": "do", "a": what, "v": value})
	else:
		do_act(what, value)

func do_act(what: String, value) -> void:
	match what:
		"throw":
			field.user_throw_to(value)
		"space":
			field.user_action()
		"juke":
			field.user_juke(signf(value))
		"switch":
			field.user_switch()
		"next":
			field.next_defender()
		"take":
			var g: Field.Guy = field.by_id.get(value)
			if g and not g.off:
				field.take_over(g)
		"fair":
			field.wave_fair()

# ------------------------------------------------------------------ before the game

func _begin(what: int, minutes: int) -> void:
	mode = what
	if minutes > 0:
		quarter_length = minutes * 60.0
	if mode == SEASON:
		_open_season(minutes > 0)
		return
	if mode == DEFENSE:
		build_defense()
	else:
		build_team()

func show_title() -> void:
	_unlink()
	if season:   # back to your usual team
		season = null
		team = null
		my_defense = null
		plays = []
	style = {}
	Turf.home = {}
	game = null
	screen = TITLE
	_close()
	field.clear()
	field.look_at_yard(50)
	var t := TitleScreen.new(quarter_length)
	t.chosen.connect(_begin)
	t.help.connect(toggle_help)
	t.name_team.connect(name_team.bind(show_title))
	_open(t)

## Name your team and pick its logo.
func name_team(after: Callable) -> void:
	var p := BadgeScreen.new()
	p.done.connect(after)
	_open(p)

## The team screen opens with your last team already filled in.
func build_team() -> void:
	if team == null:
		team = Team.new()
		plays = _load_team(SAVE, team).get("plays", [])
	_set_caps()
	var between := season_ready()
	_team_page(team, _season_page if between else draw_plays, func():
		team = Team.new()
		if not between:
			plays = []
		build_team(), "Done" if between else "Draw your plays")

func build_defense() -> void:
	if my_defense == null:
		my_defense = Team.new(true)
		_load_team(DEFENSE_SAVE, my_defense)
	_set_caps()
	_team_page(my_defense, func():
		if mode == SEASON:
			_season_page()
			return
		_save_team(DEFENSE_SAVE, my_defense, [])
		if mode == ONLINE:
			_go_online()
		elif mode == FULL:
			start_game()
		else:
			start_defense(), func():
		my_defense = Team.new(true)
		build_defense(), "Done" if mode == SEASON else "Start")

func _team_page(t: Team, next: Callable, reset: Callable, next_text: String) -> void:
	screen = BUILD
	field.clear()
	field.look_at_yard(50)
	var p := TeamScreen.new(t, next_text)
	p.done.connect(next)
	p.cleared.connect(reset)
	_open(p)

func _save_team(path: String, t: Team, drawn: Array) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_var({"kinds": t.kinds, "skills": t.skills, "names": t.names, "plays": drawn})

func _load_team(path: String, t: Team) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	var d = f.get_var() if f else null
	if not d is Dictionary or not d.has_all(["kinds", "skills", "names", "plays"]):
		return {}
	_unpack(d, t)
	return d

func draw_plays() -> void:
	screen = SKETCH
	var p := DrawScreen.new(team, field, plays)
	plays = p.plays
	p.done.connect(_drawn.bind(p))
	_open(p)

func _drawn(p: DrawScreen) -> void:
	plays = p.plays
	if mode == SEASON:
		if game:
			season.keep(team, my_defense, plays)
			_second_half()
		elif season_ready():
			_season_page()
		else:
			build_defense()
		return
	_save_team(SAVE, team, plays)
	if mode == OFFENSE:
		start_drive()
	elif game:
		_second_half()
	else:
		build_defense()

# ------------------------------------------------------------------ the season

## Goes back to your season, or starts a new one with your usual team filled in.
func _open_season(fresh: bool) -> void:
	team = null
	my_defense = null
	plays = []
	season = null if fresh else Season.load_saved()
	if season:
		quarter_length = season.length
		team = _unpack(season.offense, Team.new())
		my_defense = _unpack(season.defense, Team.new(true))
		plays = season.plays
		_season_page()
		return
	season = Season.new()
	season.start(quarter_length)
	if Badge.mine:
		build_team()
	else:
		name_team(build_team)

## Your season team is complete, so its pages lead back to the season.
func season_ready() -> bool:
	return season != null and not season.offense.is_empty()

## Points you have earned this season count on both sides of the ball.
func _set_caps() -> void:
	var extra := season.extra if season else 0
	if team:
		team.cap = Team.OFFENSE_POINTS + extra
	if my_defense:
		my_defense.cap = Team.DEFENSE_POINTS + extra

func _season_page() -> void:
	season.keep(team, my_defense, plays)
	_set_caps()
	screen = BUILD
	field.clear()
	var p := SeasonScreen.new(season, [team.left(), my_defense.left()])
	p.play.connect(start_game)
	p.leave.connect(show_title)
	p.edit.connect(func(what: String): {"offense": build_team, "plays": draw_plays, "defense": build_defense, "badge": name_team.bind(_season_page)}[what].call())
	p.restart.connect(func():
		Season.erase()
		show_title()
		page.new_season())
	_open(p)

# ------------------------------------------------------------------ the full game

func start_game() -> void:
	_close()
	if online():
		field.mirror = false
		field.them = Field.Human.new()
	else:
		field.them = null
		if season:
			var foe := season.opponent()
			var r := season.rival(foe)
			rival = _unpack(season.teams[foe].offense, Team.new())
			rival_defense = _unpack(season.teams[foe].defense, Team.new(true))
			rival.pace = Season.PACE[r.stars - 1]
			rival_defense.pace = rival.pace
			style = r.style
		else:
			rival = Computer.build_team(Computer.FULL_GAME_POINTS)
	_dress_field()
	game = Game.new(quarter_length)
	breeze = Vector2.from_angle(randf() * TAU) * randf_range(2, 14)
	if online():
		game.names = ["You", "Opponent"]
	elif season:
		game.names = ["You", season.rival(season.opponent()).name]
	rival_used = [0, 0, 0, 0, 0]
	notes = Computer.Notes.new()
	redo = false
	plays_run = 0
	used = [0, 0, 0, 0, 0]
	runs = 0.0
	passes = 0.0
	show_plays()

## Copies the ball position from the game, and puts you on the right side of it.
func _sync() -> void:
	on_offense = game.side == 0
	field.user_offense = on_offense
	down = game.down
	los = 97.0 if game.converting else game.los
	sticks = 100.0 if game.converting else game.sticks

## The field already shows words like Dropped where it happened, so the banner leaves them out.
func _not_twice(words: String) -> String:
	var first := words.get_slice("\n", 0)
	if field.state == Field.DEAD and field.word != "" and (first == field.word or (field.kick == "goal" and first.contains("oal") or first.begins_with("Extra point"))):
		return words.substr(first.length() + 1)
	return words

## Shows how a play or kick ended, then moves on.
func _announce(words: String) -> void:
	if hosting():
		link.send_game()
		link.send_field()
		link.send({"t": "say", "words": words})
	words = _not_twice(words)
	screen = RESULT
	result_timer = RESULT_TIME + (0.8 if words.contains("\n") or game.phase != Game.PLAY or game.side != (0 if on_offense else 1) else 0.0)
	banner.text = words
	_clear_menu()

func _halftime() -> void:
	screen = OVER
	field.clear()
	if hosting():
		link.send_game()
		link.send({"t": "half"})
	banner.text = "\nHalftime\n%d - %d" % game.score
	_clear_menu(290)
	_button("Start 2nd Half", _second_half)
	_button("Change Plays", draw_plays, false)

func _second_half() -> void:
	if online():
		_ready_for_more()
		return
	next_half()

func next_half() -> void:
	_close()
	game.phase = Game.PLAY
	used = [0, 0, 0, 0, 0]
	rival_used = [0, 0, 0, 0, 0]
	plays_run = 0
	show_plays()

func _final() -> void:
	screen = OVER
	field.clear()
	if hosting():
		link.send_game()
		link.send({"t": "final"})
	var won: bool = game.score[0] > game.score[1]
	banner.text = "\n%s\n%d - %d" % (["You win!" if won else "You lose"] + game.score)
	_clear_menu(290)
	if season:
		season.finish_game(game.score[0], game.score[1])
		season.save()
		game = null
		_button("Continue", _season_page)
		return
	game = null
	_button("Play Again", _ready_for_more if online() else start_game)
	_button("Change Teams", build_team, false)
	_button("Menu", show_title, false)

## After your touchdown: kick for one, or run a play for two.
func _show_conversion() -> void:
	screen = PICK
	field.clear()
	field.look_at_yard(99, true)
	field.show_lines(los, sticks)
	banner.text = ""
	_clear_menu()
	_button("Extra Point", _pick.bind({"kick": "extra"}) if online() else start_kick.bind("extra", true))
	_button("Go for 2", _show_cards, false)

# ------------------------------------------------------------------ timeouts and the clock

func _timeouts_left(who := 0) -> int:
	return game.timeouts[who] if game else 0

## At the line, a timeout lets you pick again. Between plays, it stops the clock.
func can_timeout(who := 0) -> bool:
	if _timeouts_left(who) <= 0 or (game and game.called[who]):
		return false
	if screen == SETUP:
		return true
	return game != null and screen in [PICK, RESULT] and game.ticking and not game.expired()

func call_timeout() -> void:
	if not can_timeout():
		return
	if online():
		if guest():
			link.send({"t": "timeout"})
		else:
			timeout_by(0)
		return
	game.timeout(0)
	if screen == SETUP:
		redo = true
		shown_play = rival_play
		_show_cards()

func _run_clock(dt: float) -> void:
	if game == null or _paused() or guest():
		return
	match screen:
		LIVE:
			# A kickoff takes no time until someone fields it. Extra points take none at all.
			if kicking != "kickoff":
				game.tick(dt)
			elif field.stage == Field.RETURN:
				game.ticking = true
				game.tick(dt)
			return
		RESULT:
			game.tick(dt)
			game.play_clock -= dt
			return
		PICK, SETUP, KICK:
			if screen == KICK and not kicking in ["goal", "punt"]:
				return
			if game.converting:
				return
			if screen == SETUP and _milking():
				dt *= FAST
			game.tick(dt)
			game.play_clock -= dt
		_:
			return
	if not online() and not on_offense and screen != KICK and not game.expired() and game.notice == "":
		# The computer has to beat the play clock too, so it will not wait for you forever.
		picking += dt
		if screen == PICK and (game.play_clock <= 2 or (game.computer_hurries() and picking > HURRY_PICK)):
			choose_defense(last_call)
			snap_timer = 0.8
		elif screen == SETUP and game.play_clock <= 1:
			go_live()
		return
	if game.expired():
		_announce(game.end_quarter())
	elif game.notice != "":
		_announce(game.notice)
		game.notice = ""
	elif game.play_clock <= 0:
		_announce(game.delay_of_game())

func _computer_special() -> bool:
	if game.converting:
		if game.computer_goes_for_two():
			return false
		start_kick("extra", false)
		return true
	if game.computer_last_kick():
		start_kick("goal", false)
		return true
	if game.computer_kneel():
		_announce(game.kneel())
		return true
	if game.computer_spike():
		_announce(game.spike())
		return true
	if game.down < 4:
		return false
	match game.computer_fourth():
		"kick":
			start_kick("goal", false)
		"punt":
			start_kick("punt", false)
		_:
			return false
	return true

func _punt() -> void:
	if online():
		_pick({"kick": "punt"})
		return
	start_kick("punt", true)

# ------------------------------------------------------------------ kicks

## Sets up a kick. yours: you are the one kicking.
func start_kick(what: String, yours: bool) -> void:
	kicking = what
	_clear_menu()
	banner.text = ""
	var kind := "goal" if what == "extra" else what
	var line := los
	if what == "extra":
		line = 85.0
	elif what == "kickoff":
		line = game.kick_line if game else 35.0
	var plan := {}
	if not yours and not online():
		if kind == "goal":
			var yards := 110 - (line - 7)
			plan = Field.computer_plan("goal", randf() < (0.93 if what == "extra" else Game.odds_for(roundi(yards), rival)), yards)
		else:
			plan = Field.computer_plan(kind, true, (104 - line) / rival.kick_leg("punt") + 9, game != null and game.computer_onside())
	field.setup_kick(kind, line, yours, null if kind == "goal" else (rival if yours else team), plan, team if yours else rival)
	if yours or online():   # the computer already allowed for it
		field.wind = _wind()
	screen = KICK
	snap_timer = 1.5
	if hosting():
		link.line_up()

## Each game has its own wind, and it shifts a little from kick to kick. Testing changes it every time.
func _wind() -> Vector2:
	if game == null:
		breeze = Vector2.from_angle(randf() * TAU) * randf_range(0, 16)
	return (breeze + Vector2(randfn(0, 1.5), randfn(0, 1.5))).limit_length(18)

func _press_kick() -> void:
	if field.user_kicks:
		field.press_meter()

func _kick_ready() -> void:
	if screen != KICK:
		return
	if guest():
		link.send({"t": "boot", "aim": field.aim, "power": field.power, "loft": field.loft, "clean": field.clean})
	else:
		_start_kick_play()

func _start_kick_play() -> void:
	screen = LIVE
	if hosting():
		link.send({"t": "live"})
	if game and kicking != "extra":
		game.snap()
		game.ticking = kicking != "kickoff"
	field.snap()

func _on_kick_over(kind: String, spot: float, text: String) -> void:
	var what := kicking
	var words := ""
	if game == null:
		if what == "punt":
			text = "%d-yard punt\n%s" % [roundi(field.kick_far), text]
		_test_over(text)
		result_timer += 0.6
		return
	match what:
		"extra":
			words = game.extra_point(kind == "good")
		"goal":
			words = game.field_goal(kind == "good")
		"punt":
			words = game.punted(kind, clampf(spot, 1, 100))
		"kickoff":
			words = game.kicked_off(kind, clampf(spot, 1, 100))
	_announce(words)

# ------------------------------------------------------------------ the drive

## Testing has no game: every play starts from the same place, for as long as you like.
func testing() -> bool:
	return game == null and mode in [OFFENSE, DEFENSE]

func start_defense() -> void:
	start_drive(false)

func start_drive(offense := true) -> void:
	_close()
	mode = OFFENSE if offense else DEFENSE
	Turf.home = Badge.mine
	on_offense = offense
	field.user_offense = offense
	if rival == null or not offense:
		rival = Computer.build_team()
	if team == null:   # someone has to return the kicks
		team = Computer.build_team()
	notes = Computer.Notes.new()
	redo = false
	plays_run = 0
	used = [0, 0, 0, 0, 0]
	runs = 0.0
	passes = 0.0
	for c in tests.get_children():
		tests.remove_child(c)
		c.queue_free()
	if offense:
		_test_button("Edit Plays", draw_plays)
		_test_button("Edit Team", build_team)
		_test_button("Field Goal", func():
			los = randf_range(62, 84)
			start_kick("goal", true))
		_test_button("Punt", func():
			los = randf_range(20, 55)
			start_kick("punt", true))
		_test_button("Kickoff", start_kick.bind("kickoff", true))
	else:
		_test_button("Edit Team", build_defense)
		_test_button("Punt Return", func():
			los = randf_range(20, 45)
			start_kick("punt", false))
		_test_button("Kick Return", start_kick.bind("kickoff", false))
	show_plays()

func _test_button(text: String, action: Callable) -> void:
	var b := UI.button(text, action, 15, false)
	b.custom_minimum_size = Vector2(136, 40)
	tests.add_child(b)

func _test_over(text: String) -> void:
	screen = RESULT
	result_timer = RESULT_TIME
	banner.text = _not_twice(text)

func show_plays() -> void:
	if guest():
		link.send({"t": "skip"})
		return
	redo = false
	kicking = ""
	if game:
		if game.phase == Game.HALFTIME:
			return _halftime()
		if game.phase == Game.OVER:
			return _final()
		if game.expired():
			return _announce(game.end_quarter())
		if game.notice != "":
			_announce(game.notice)
			game.notice = ""
			return
		_sync()
		if game.kickoff:
			start_kick("kickoff", not on_offense)
			return
		if online():
			link.ask()
			_show_pick()
			return
		if game.computer_timeout():
			game.timeout(1)
			return _announce("Timeout, " + game.names[1])
		if on_offense and game.converting:
			return _show_conversion()
		if not on_offense and _computer_special():
			return
	else:
		# On defense, the computer faces a different down each time.
		down = 1 if on_offense else [1, 1, 2, 2, 3].pick_random()
		los = TEST_LINE
		sticks = los + (10.0 if on_offense or down == 1 else float([2, 4, 7, 10].pick_random()))
	_show_cards()

## Online: the choices for this down, whichever side of the ball you are on.
func _show_pick() -> void:
	if on_offense and game.converting:
		_show_conversion()
	else:
		_show_cards()

func _show_cards() -> void:
	screen = PICK
	field.choosing = false
	field.clear()
	banner.text = ""
	_clear_menu()
	if not on_offense:
		_show_calls()
		return
	field.look_at_yard(clampf(los + 4, 11, 99), plays_run > 0)
	field.show_lines(los, sticks)
	for i in plays.size():
		var card := PlayCard.new()
		card.setup(plays[i], i + 1, Vector2(172, 160))
		card.pressed.connect(choose_play.bind(i))
		menu.add_child(card)
	if _can_kick():
		_small_button("Field Goal\n%d yards" % _kick_distance(), kick)
	if game and down == 4 and los < 70 and not game.converting:
		_small_button("Punt", _punt)

## You pick a defense without seeing their formation. The preview uses an ordinary one.
func _show_calls() -> void:
	var fresh := plays_run == 0
	picking = 0.0
	if not online() and (not redo or randf() > SAME_PLAY):
		rival_play = Computer.choose(rival, down, sticks - los, 100 - los, notes,
			game != null and game.computer_hurries(), game != null and game.computer_milks(), style)
	field.secret = not redo
	field.known = 0.0
	field.choosing = true
	_preview("man")
	field.previewing = false
	if fresh:
		field.look_at_yard(clampf(los + 10, 11, 99))
	_list_calls()

## The calls run down the left side. Pointing at one shows it on the field.
func _list_calls() -> void:
	var y := 100.0
	for name in Defense.CALLS:
		var b := UI.button(name, choose_defense.bind(Defense.CALLS[name]), 15, false)
		b.position = Vector2(8, y)
		b.size = Vector2(144, 42)
		b.mouse_entered.connect(_preview.bind(Defense.CALLS[name]))
		calls.add_child(b)
		y += 52

func _preview(call_name: String) -> void:
	field.previewing = true
	field.user_offense = false
	field.setup(rival, shown_play if redo else UNSEEN, call_name, los, sticks, my_defense)

func choose_defense(call_name: String) -> void:
	last_call = call_name
	if online():
		_pick({"call": call_name})
		return
	field.choosing = false
	their_call = call_name
	last_call = call_name
	field.setup(rival, rival_play, call_name, los, sticks, my_defense)
	screen = SETUP
	snap_timer = SNAP_WAIT
	if game:
		snap_timer = 2.0 if game.computer_hurries() else randf_range(4.0, 7.0)
		if game.computer_milks() and game.ticking:
			snap_timer = INF   # waits for the play clock, which passes quickly on screen
	_clear_menu()

func choose_play(i: int) -> void:
	if online():
		_pick({"play": i})
		return
	current = i
	field.known = minf(used[i] * 0.18, 0.7)
	if not redo or randf() > SAME_PLAY:
		their_call = Defense.choose(down, sticks - los, runs, passes, style)
	field.user_offense = true
	field.setup(team, plays[i], their_call, los, sticks, rival_defense if season else null)
	screen = SETUP
	_clear_menu()

func go_live() -> void:
	if guest():
		link.send({"t": "snap"})
		return
	screen = LIVE
	if hosting():
		link.send({"t": "live"})
		if not on_offense:
			rival_used[current] += 1
			for i in rival_used.size():
				if i != current:
					rival_used[i] *= 0.7
	banner.text = ""
	if on_offense:
		used[current] += 1
		if game:   # over a full game, the defense forgets what it has not seen lately
			for i in used.size():
				if i != current:
					used[i] *= 0.7
		if plays[current].get("rpo", false):
			runs += 0.5
			passes += 0.5
		elif plays[current].run:
			runs += 1
		else:
			passes += 1
	elif not online():
		notes.saw(their_call)
	if game:
		game.snap()
	field.snap()

func _on_play_over(kind: String, spot: float, text: String) -> void:
	if kicking != "":
		_on_kick_over(kind, spot, text)
		return
	plays_run += 1
	if not on_offense and not online():
		notes.gained(rival_play.number, 0.0 if kind == "incomplete" else spot - los)
	if game:
		_announce(game.play(kind, spot, text))
		return
	match kind:
		"td", "int_td":
			text = "Touchdown!" if kind == "td" else "Returned for a touchdown"
		"int", "incomplete":
			pass
		_:
			var gain := roundi(spot - los)
			text = ("Sacked, " if text.contains("sacked") else "") + ("No gain" if gain == 0 else "%+d" % gain)
	_test_over(text)


func _can_kick() -> bool:
	return (down == 4 or (game != null and game.last_second())) and los >= 60 and not (game and game.converting)

func _kick_distance() -> int:
	return roundi(100 - los) + 17

func kick() -> void:
	if online():
		_pick({"kick": "goal"})
		return
	start_kick("goal", true)

# ------------------------------------------------------------------ input

## The computer is ahead and letting the clock run, so you cannot rush it.
func _milking() -> bool:
	return game != null and not online() and game.computer_milks() and game.ticking

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		mouse = event.position

func _process(delta: float) -> void:
	now += delta
	_run_clock(delta)
	_update_hud()
	var who := field.player_at(mouse) if screen == SETUP and not help.visible and field.guys else null
	if who and not (on_offense and not who.off):
		info.show_for((team if on_offense else rival) if who.off else my_defense, who.id, mouse)
	else:
		info.visible = false
	if guest():
		_send_keys(delta)
	if screen == KICK and not field.user_kicks and not _paused() and not online():
		snap_timer -= delta
		if snap_timer <= 0:
			_start_kick_play()
	if screen == SETUP and not on_offense and not _paused() and not online():
		snap_timer -= delta * (FAST if _milking() else 1.0)
		if snap_timer <= 0:
			go_live()
	if screen == RESULT and not _paused() and not guest():
		result_timer -= delta
		if result_timer <= 0:
			show_plays()

var sent_dir := Vector2.ZERO
var sent_age := 0.0

## Guest: tells the host which way you are steering.
func _send_keys(delta: float) -> void:
	sent_age += delta
	var dir := Input.get_vector("left", "right", "down", "up") if screen == LIVE and not help.visible else Vector2.ZERO
	if field.flip:
		dir = -dir
	field.me.raw = dir
	if dir != sent_dir or (sent_age > 0.05 and screen == LIVE):
		sent_dir = dir
		sent_age = 0
		link.send({"t": "dir", "v": dir, "k": field.now_time})

func _take(at: Vector2) -> void:
	var g := field.defender_at(at)
	if g:
		act("take", g.id)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k == KEY_I or (k == KEY_ESCAPE and help.visible):
			toggle_help()
		elif not help.visible:
			_key(k)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not help.visible:
		if screen == KICK:
			_press_kick()
		elif screen == LIVE and kicking != "":
			if not field.user_offense:
				_take(event.position)
		elif not on_offense and screen in [SETUP, LIVE]:
			_take(event.position)
		elif screen == LIVE:
			act("throw", field.to_field(event.position))
		elif screen == RESULT:
			show_plays()

## Two quick taps the same way make a juke.
func _tap(side: int) -> void:
	if side == tap_side and now - tap_time < DOUBLE_TAP:
		act("juke", side)
		tap_side = 0
	else:
		tap_side = side
		tap_time = now

func _key(k: int) -> void:
	if k == KEY_T:
		call_timeout()
		return
	if k == KEY_ESCAPE:
		pause_game()
		return
	var n := k - KEY_1
	match screen:
		PICK:
			if on_offense and menu.get_child_count() >= plays.size() and n >= 0 and n < plays.size():
				choose_play(n)
			elif k == KEY_K and on_offense and _can_kick():
				kick()
			elif k == KEY_P and game and on_offense and down == 4 and los < 70 and not game.converting:
				_punt()
		SETUP:
			if k == KEY_SPACE and (on_offense or not (_milking() or online())):
				go_live()
			elif k == KEY_TAB and not on_offense:
				act("next")
			elif k == KEY_BACKSPACE:
				call_timeout()
		KICK:
			if k == KEY_SPACE:
				_press_kick()
		LIVE:
			if k == KEY_F:
				act("fair")
			elif k == KEY_SPACE:
				act("space")
			elif k in [KEY_A, KEY_LEFT]:
				_tap(-1)
			elif k in [KEY_D, KEY_RIGHT]:
				_tap(1)
			elif k == KEY_TAB:
				act("switch")
		RESULT:
			if k in [KEY_ENTER, KEY_KP_ENTER]:   # not Space, which is the skill move
				show_plays()
		OVER:
			if k in [KEY_ENTER, KEY_KP_ENTER] and menu.visible:
				if link:
					pass   # online, use the buttons
				elif season:
					if game:
						_second_half()
					else:
						_season_page()
				elif mode == FULL:
					if game:
						_second_half()
					else:
						start_game()
				elif on_offense:
					start_drive()
				else:
					start_defense()
