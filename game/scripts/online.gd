class_name Online
extends Node
## Links two computers for an online game.
## One of them (the host, who made the room) runs the game. The other (the guest) shows it,
## and sends back what its player picks and presses.

## Only needed when you run the game from Godot instead of the web page.
## Example: "wss://xs-and-os.onrender.com/play"
const SERVER := ""
const SENDS := 40.0             ## how many times a second the host sends the field
const DEFENSE_WAIT := 12.0      ## seconds the defense has to pick once the offense has
const JOINING := 75.0           ## a sleeping server takes about a minute to wake up

signal changed                  ## the room code or a message in the lobby changed

var main: Node
var socket := WebSocketPeer.new()
var hosting := false
var playing := false            ## both players are in and the game has started
var paired := false
var code := ""
var note := ""                  ## what the lobby says
var first := {}                 ## what to ask the server once it answers
var waiting := 0.0
var opened := false
var redial := 2.0
var beat := 0.0
var send_time := 0.0
var game_time := 0.0
var length := 180.0
var their_team := {}            ## the last lineup and plays the other player sent
var my_ready := false
var their_ready := false
var picked := {}                ## host: this down's choices: {0: {...}, 1: {...}}
var defense_time := 0.0

func _init(owner: Node) -> void:
	main = owner
	socket.inbound_buffer_size = 1 << 20
	socket.outbound_buffer_size = 1 << 20

static func address() -> String:
	if OS.has_environment("XO_SERVER"):
		return OS.get_environment("XO_SERVER")
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("(location.protocol === 'https:' ? 'wss://' : 'ws://') + location.host + '/play'"))
	return SERVER

func create(quarter: float) -> void:
	hosting = true
	length = quarter
	_connect({"t": "create"})

func join(room: String) -> void:
	hosting = false
	code = room.strip_edges().to_upper()
	_connect({"t": "join", "code": code})

func _connect(ask: Dictionary) -> void:
	first = ask
	if opened:
		_ask()
		return
	if address() == "":
		note = "Play online from the web page"
	elif socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		waiting = JOINING
		note = "Connecting"
		_dial()
	changed.emit()

func _dial() -> void:
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 1 << 20
	socket.outbound_buffer_size = 1 << 20
	socket.connect_to_url(address())

func _ask() -> void:
	socket.send_text(JSON.stringify(first))

func close() -> void:
	waiting = 0
	socket.close()

func send(m: Dictionary) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.put_packet(var_to_bytes(m))

# ------------------------------------------------------------------ connection

func _process(delta: float) -> void:
	socket.poll()
	var now := socket.get_ready_state()
	if now == WebSocketPeer.STATE_OPEN:
		if not opened:
			opened = true
			waiting = 0
			if not OS.has_feature("web"):
				socket.set_no_delay(true)
			_ask()
		while socket.get_available_packet_count() > 0:
			var data := socket.get_packet()
			if socket.was_string_packet():
				_server_says(JSON.parse_string(data.get_string_from_utf8()))
			else:
				var m = bytes_to_var(data)
				if m is Dictionary and m.has("t"):
					_other_says(m)
			if not is_inside_tree():
				return
		beat += delta
		if beat > 15:
			beat = 0
			socket.send_text("{\"t\":\"hi\"}")
	elif now == WebSocketPeer.STATE_CLOSED:
		if opened:
			opened = false
			_lost("Connection lost")
			return
		redial -= delta
		if waiting > 0 and redial <= 0:
			redial = 2.0
			_dial()   # a sleeping server can refuse at first
	if waiting > 0:
		waiting -= delta
		if waiting < JOINING - 6:
			_say("Waking up the server")
		if waiting <= 0:
			socket.close()
			_say("Could not reach the server")
	if hosting and playing and not get_tree().paused:
		_host_sends(delta)

func _say(words: String) -> void:
	if note != words:
		note = words
		changed.emit()

func _server_says(m) -> void:
	if not m is Dictionary:
		return
	match m.get("t", ""):
		"room":
			code = m.code
			_say("Waiting for the other player")
			changed.emit()
		"paired":
			paired = true
			ready_up()
		"error":
			_say(m.why)
		"left":
			_lost("The other player left")

func _lost(words: String) -> void:
	paired = false
	if playing:
		playing = false
		main.link_lost(words)
	else:
		code = ""
		note = words
		changed.emit()

# ------------------------------------------------------------------ starting a game or a half

## Sends your team and plays, and says you are ready to go.
func ready_up() -> void:
	my_ready = true
	send({"t": "ready", "team": main.pack_team(main.team), "defense": main.pack_team(main.my_defense), "plays": main.plays, "badge": Badge.mine, "length": length})
	_start_if_ready()

func _start_if_ready() -> void:
	if not (my_ready and their_ready):
		return
	my_ready = false
	their_ready = false
	main.take_rival(their_team)
	if not hosting:
		length = their_team.length
		if not playing or main.game == null:
			playing = true
			main.link_start()
		return
	if main.game and main.game.phase == Game.HALFTIME:
		main.next_half()
	else:
		playing = true
		main.quarter_length = length
		main.link_start()

# ------------------------------------------------------------------ host

## Asks both players for this down: a play or a kick from one, a defense from the other.
func ask() -> void:
	picked = {}
	defense_time = 0
	send_game()
	send({"t": "pick"})

func take_choice(who: int, choice: Dictionary) -> void:
	if main.screen != main.PICK or main.game == null:
		return
	var attacking: bool = main.game.side == who
	if attacking and choice.has("kick"):
		match choice.kick:
			"spike":
				if main.game.can_spike():
					main._announce(main.game.spike())
			"kneel":
				if main.game.can_kneel():
					main._announce(main.game.kneel())
			"goal", "punt":
				if not main.game.converting and (main.game.down == 4 or (main.game.last_second() and choice.kick == "goal")):
					main.start_kick(choice.kick, who == 0)
			"extra":
				if main.game.converting:
					main.start_kick("extra", who == 0)
		return
	if choice.has("play" if attacking else "call"):
		picked[who] = choice
	if picked.size() == 2:
		main.link_line_up(picked[main.game.side].play, picked[1 - main.game.side].call)

func line_up(kick_plan := {}) -> void:
	send_game()
	send({"t": "lineup", "f": main.field.describe(), "screen": main.screen, "kicking": main.kicking, "plan": kick_plan})
	send_field()

func send_game() -> void:
	if main.game:
		send({"t": "game", "g": main.game.dump()})

func send_field() -> void:
	send({"t": "f", "f": main.field.picture()})

func _host_sends(delta: float) -> void:
	send_time += delta
	game_time += delta
	if main.field.guys and main.screen in [main.SETUP, main.KICK, main.LIVE, main.RESULT] and send_time > 1 / SENDS:
		send_time = fmod(send_time, 1 / SENDS)
		if socket.get_current_outbound_buffered_amount() < 30000:   # skip a few if the line is slow
			send_field()
	if game_time > 0.2 and main.game:
		game_time = 0
		send_game()
	if main.screen == main.PICK and main.game and picked.has(main.game.side) and not picked.has(1 - main.game.side):
		defense_time += delta
		if defense_time > DEFENSE_WAIT:
			take_choice(1 - main.game.side, {"call": main.last_call if main.game.side == 1 else main.guest_call})

# ------------------------------------------------------------------ messages from the other player

func _other_says(m: Dictionary) -> void:
	if m.t == "ready":
		their_team = m
		their_ready = true
		_start_if_ready()
		return
	if not playing:
		return
	if m.t == "pause":
		main.pause.turn(m.on == true)
		return
	if hosting:
		_guest_says(m)
	else:
		_host_says(m)

func _guest_says(m: Dictionary) -> void:
	match m.t:
		"choice":
			take_choice(1, m.c)
		"dir":
			if main.field.them:
				main.field.them.raw = m.v
				main.field.echo = m.get("k", -1.0)
				main.field.echo_at = main.field.now_time
		"do":
			if main.screen in [main.SETUP, main.LIVE]:
				main.field.as_them(func(): main.do_act(m.a, m.v))
		"snap":
			if main.screen == main.SETUP and main.game.side == 1:
				main.go_live()
		"boot":
			if main.screen == main.KICK and not main.field.user_kicks:
				main.field.aim = clampf(m.aim, -4, 4)
				main.field.power = clampf(m.power, 0, 1)
				main.field.loft = clampf(m.get("loft", 6.0), 0, 14)
				main.field.clean = m.get("clean", false)
				main._start_kick_play()
		"timeout":
			main.timeout_by(1)
		"skip":
			if main.screen == main.RESULT:
				main.show_plays()

func _host_says(m: Dictionary) -> void:
	match m.t:
		"game":
			if main.game:
				main.game.load_other_side(m.g)
				main.link_sync()
		"pick":
			main.link_pick()
		"lineup":
			main.link_lineup(m)
		"f":
			main.field.show_picture(m.f)
		"live":
			main.screen = main.LIVE
			main.banner.text = ""
		"say":
			main._announce(_flip_names(m.words))
		"half":
			main._halftime()
		"final":
			main._final()

## The host's words, from the guest's side.
static func _flip_names(words: String) -> String:
	return words.replace("Timeout, You", "Timeout, ?").replace("Timeout, Opponent", "Timeout, You").replace("Timeout, ?", "Timeout, Opponent")
