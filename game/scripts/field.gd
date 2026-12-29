class_name Field
extends Node2D
## Runs one play at a time and draws the field.
## World units are yards. x: 0 to 53.3 across. y: 0 (own goal) to 100 (touchdown).

signal kicked                   ## your meter is finished
signal play_over(kind: String, spot: float, text: String)

enum { IDLE, SET, LIVE, DEAD }
enum { WAIT, FLIGHT, LOOSE, RETURN }   ## Kick stages

const CAM_PULL := 4.2          ## camera quickness. Lower = lazier
const WIDTH := 53.3
const MID := WIDTH / 2
const PX := 18.0            ## pixels per yard
const VIEW := Vector2(1280, 720)
const EDGE := (VIEW.x - WIDTH * PX) / 2  ## grass outside each sideline

# --- Easy things to tune ---
const ZONE_READ := 0.55        ## men guarding a spot see a run sooner than men chasing receivers
const RUN_SHED := 1.35          ## how much faster Xs get off blocks to stop a run
const RUN_READ := 0.72         ## how long defenders take to spot a run
const HURRY_RANGE := 4.0       ## a rusher this close makes the throw worse
const CARRIER_SPEED := 0.85   ## running with the ball is a little slower
const USER_SPEED_BONUS := 1.05

# --- Contact meter: a tackle happens when it is full ---
const CONTACT_RANGE := 1.15
const HIT := 0.15              ## meter added by the first bump at full speed
const DIVE_HIT := 0.35         ## meter added by a dive that lands
const CONTACT_SLOW := 0.35      ## runner's speed while someone has hold of him
const CATCH_HIT := 0.45         ## meter already filled when he catches it with a defender on him
const RECOVER := 0.25          ## meter lost per second once he is clear

# --- Skill moves ---
const SKILL_WAIT := 2.5         ## seconds before a runner can juke or truck again
const JUKE_TIME := 0.25
const JUKE_WIDTH := 8.0         ## sideways speed of a juke, plus a bit for each speed point
const JUKE_ODDS := 0.75         ## chance a good juke works, plus a bit for each speed point
const JUKE_NEAR := 0.7          ## a juke works on defenders between these distances
const JUKE_FAR := 3.5
const TRUCK_TIME := 0.30
const DOWN_TIME := 1.1          ## how long a beaten defender is out of the play

# --- Run game ---
const HAND_REACH := 1.8         ## the QB can hand it over from this far. Farther is a pitch
const PITCH_SPEED := 17.0       ## yards per second
const DRIVE := 1.25             ## how fast an average lineman moves his man out of the lane
const LEAD_SPEED := 8.8         ## a pulling guard runs this fast
const LEAD_GAP := 4.0           ## the back stays about this many yards behind him
const MOTION_SNAP := 4.2        ## the ball is snapped when the man in motion is this close to the QB

# --- Kicks ---
const POST := 3.1               ## half the width of the goal posts
const AIM := {"goal": 12.0, "punt": 32.0, "kickoff": 17.0}      ## how far you can aim to a side, in degrees
const POWER_TIME := 0.85        ## seconds for the power bar to fill
const TAP := 0.26               ## less than this is an onside kick
const TOO_HARD := 0.92          ## past this, it hooks one way or the other
const CROSSBAR := 3.33          ## yards off the ground
const DROP := 0.9               ## a kick that barely gets there is coming down: height for each spare yard
const SPREAD := 20.0            ## how far to each side a punt or kickoff target floats, in yards
const CLEAN := 0.02             ## power this close to the target gets extra hang time
const FLOAT := {"wide": [8.5, 6.3], "tall": [1.0, 0.72], "speed": [1.0, 0.8], "pull": [5.8, 9.4]}   ## how the target floats, by kicker accuracy 0 and 5
const GOAL_DRIFT := 1.25         ## the target moves this much faster on field goals
const WIND_CARRY := 0.004      ## share of distance each mph behind or against you adds or takes
const WIND_PUSH := 0.18         ## yards a 1 mph crosswind moves a 45-yard kick
const SPECIAL_HOLD := 0.6       ## how long blocks last on returns. Lower = longer

# --- RPO ---
const RPO_MESH := 1.05          ## when a computer QB hands it off if nobody is open
const RPO_REACH := 3.2          ## you can still give it to the back while he is this close
const RPO_BITE := 0.55          ## how often the linebackers step up to stop the run

# --- Passing feel ---
const RECEIVER_REACT := 0.12   ## keeps running the route this long after the throw
const RECEIVER_TURN := 13.0    ## how fast he can change speed or direction for the ball. Lower = harder
const CHASE_BURST := 1.12      ## extra speed when running down a pass
const DEFENDER_REACT := 0.22    ## seconds before the man in coverage breaks on a throw
const HELP_REACT := 0.5       ## same, for everyone else
const DEFENDER_TURN := 20.0
const RUSH_HELP := 1.3         ## how much faster your Xs beat blocks when you play defense
const HANDS := 1.3            ## a defender this close to the ball can make a play on it
const CLEAR_WIN := 0.85         ## this much closer to the ball = got there first
const CONTESTED := 0.80        ## break-up chance when the defender has the edge. 
const DRAPED := 0.22           ## same, when the receiver is there first but the defender is right on him
const DIVE_DROP := 0.5         ## drop chance at a full stretch
const OPEN := 3.0              ## no defender within this many yards = wide open
const OPEN_DROP := 0.08        ## share of the usual drop chance when he is wide open
const COVER_LAG := 0.06         ## how late a man in coverage reacts to a cut, in seconds
const TURN_AT := 1.1           ## when a receiver gets this close, his man turns and runs with him
const CUT := 34.0              ## how sharply a man changes direction on his route. Higher = quicker
const CATCH_REACH := 1.3       ## easy catch inside this many yards
const DIVE_REACH := 2.2        ## low-chance catch out to here
const BREAK_STRIDE := 0.35     ## most a drop chance rises when he has to stop or turn back
const WANDER_RANGE := 4.0      ## how far he drifts from the end of a finished route
const WANDER_SPEED := 0.55     ## share of full speed while drifting

class Guy:
	var id := ""
	var off := true
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var start := Vector2.ZERO
	var speed := 7.0
	var kind := ""
	var route: Array = []
	var leg := 0
	var drift := Vector2.ZERO   ## open spot he drifts to after his route
	var drift_time := 0.0
	var job := "rush"
	var blocked := false
	var block_time := 0.0   ## how long he has been held
	var shed_at := 2.5      ## breaks the block after this long
	var free := 0.0         ## while above 0, the man he just beat cannot block him again
	var beat: Guy
	var blocker: Guy
	var stun := 0.0
	var mark: Guy           ## who he blocks on a run
	var drive := Vector2.ZERO   ## which way he pushes him
	var pulls := false      ## leaves his spot to lead the runner
	var hit := false        ## he has landed his running start on somebody
	var burst := 0.0        ## juke or dive in progress
	var cooldown := 0.0
	var contact := 0.0      ## 0 = free, 1 = tackled
	var toughness := 0.5    ## seconds he stays up against one average tackler
	var power := 1.0        ## how fast he fills a runner's meter
	var touching := false
	var seen := Vector2.ZERO    ## online guest: where the host last said he was
	var seen_vel := Vector2.ZERO
	var top := 0.0          ## top speed and grip right now, for the guest to steer him with
	var grip := 26.0
	var hold := 1.0         ## how fast the man he blocks gets loose. Lower = better blocker
	var hands := 1.0        ## how often a contested ball gets broken up on him. Lower = better hands
	var drops := 1.0        ## how often he drops a hard catch
	var reach := 0.0        ## extra yards of reach
	var rush := 1.0         ## how fast he beats blocks
	var cover := 1.0        ## how long he takes to break on a throw
	var picks := 0.4        ## how often he holds on when he gets there first
	var fight := 1.0        ## how often he breaks up a contested ball
	var power_points := 0   ## strength points, for trucking
	var quick_points := 0   ## speed points, for juking
	var move := ""          ## the skill move he is making now
	var move_time := 0.0
	var move_dir := Vector2.ZERO
	var trail: Array = []   ## where he just was, drawn as a blur during a move
	var stick := 0.0        ## a defender who read the juke stays right with the runner for a moment
	var grabbed := 0.0      ## how long somebody has had hold of him
	var react := 0.3        ## delay before chasing a new ball carrier

## One person playing: who he controls and what his hands are doing.
class Human:
	var guy: Guy
	var offense := true
	var moved := false      ## his player runs the play for him until he steers
	var idle := 0.0
	var stale := Vector2.ZERO   ## keys still held from the last player he controlled
	var last := Vector2.ZERO
	var raw := Vector2.ZERO     ## the direction he is pressing
	var dir := Vector2.ZERO     ## the same, once old keys are ignored
	var follow := false     ## control jumps to whoever has the ball
	var ring := Vector2.ZERO    ## lets the ring slide to a new player instead of jumping

	var hold := false       ## a defender he picked before the snap stands still until he does something

	func rest() -> void:
		moved = false
		hold = false
		idle = 0.0
		stale = Vector2.ZERO
		last = Vector2.ZERO
		ring = Vector2.ZERO

var me := Human.new()       ## the person at this computer
var them: Human             ## the other person in an online game, or null
var hand := me              ## whose actions are being carried out right now
var mirror := false         ## an online guest: the other computer runs the play, this one shows it
var state := IDLE
var guys: Array[Guy] = []
var by_id := {}
var kick := ""              ## "", "goal", "punt" or "kickoff"
var stage := 0              ## where the kick is up to: see the Kick stages below
var user_kicks := false
var meter := 0              ## 1 = aiming, 2 = power, 0 = done
var meter_time := 0.0
var aim := 0.0              ## -1 to 1
var power := 0.0            ## 0 to 1
var kick_spot := Vector2.ZERO   ## where the ball is kicked from
var kick_time := 1.2        ## when it is kicked, after the snap
var hang := 3.0
var fair := false           ## the returner waved for a fair catch
var still := 0.0            ## how long a loose punt has sat there
var leave_it := false       ## the returner lets it bounce
var roll := Vector2.ZERO
var post_glow := 0.0
var kick_reach := 60.0      ## longest field goal, at full power. From the kicker's leg
var kick_leg := 1.0         ## the same for punts and kickoffs, as a multiple
var kick_miss := 65.0       ## how far wide it hooks when you swing too hard
var wind := Vector2.ZERO    ## in mph, as the kicker sees it: x to his right, y behind him
var kick_dir := 0.0         ## the kick on its way: angle and distance
var kick_far := 0.0
var loft := 6.0             ## how high you aimed at the posts, in yards
var mark_far := 45.0        ## how far away the target you locked is, on a punt or kickoff
var clean := false          ## struck well enough to hang
var cross := 0.0            ## how high the ball really is when it gets there
var kick_skill := 0.4       ## kicker accuracy, 0 to 1
var sure := false           ## a computer kick that is meant to go in
var float_at := Vector2.ZERO     ## the drifting target, from -1 to 1 each way
var float_vel := Vector2.ZERO
var float_goal := Vector2.ZERO   ## where it is wandering to
var float_lead := Vector2.ZERO   ## runs ahead of the target, so its turns are round
var float_wait := 0.0
var float_pull := 3.0
var strike_time := 0.0      ## keeps the bar on screen after the kick
var doink := false          ## it hit an upright
var after := 0.0            ## seconds since the kick was decided
var flip := false           ## the field is turned around, so your kicks go up the screen
var swapped := false        ## the kicking team is drawn as Os
var user: Guy:
	get: return hand.guy
	set(v): hand.guy = v
var user_offense: bool:
	get: return hand.offense
	set(v):
		hand.offense = v
		if them and hand == me:
			them.offense = not v
var user_moved: bool:
	get: return hand.moved
	set(v): hand.moved = v
var user_idle: float:
	get: return hand.idle
	set(v): hand.idle = v
var stale_dir: Vector2:
	get: return hand.stale
	set(v): hand.stale = v
var last_dir: Vector2:
	get: return hand.last
	set(v): hand.last = v
var follow_ball: bool:
	get: return hand.follow
	set(v): hand.follow = v
var lines_only := false
var team: Team
var runner: Guy             ## who gets the handoff, if there is one
var rpo := false            ## the QB can still pull it back and throw
var give := false           ## you pressed Space to hand off on an RPO
var returning := false      ## an interception is being run back, down the field
var bite := false           ## on an RPO, the linebackers are stepping up
var stacked := false        ## the defense called a run stop, so it reads runs sooner
var jet := false            ## a receiver is taking the handoff on the run
var motion := false         ## a receiver is running across before the snap
var lane := MID             ## where the run is meant to cross the line
var scheme := "gap"         ## how the line blocks a run: gap, zone or pull
var pitching := 0.0         ## time left on a pitch to the back
var pitch_time := 0.1
var pitch_from := Vector2.ZERO
var word := ""              ## what just happened to the pass, shown where it happened
var word_at := Vector2.ZERO
var word_time := 0.0
var word_color := Color.WHITE
var slow := 0.0             ## a beat of slow motion as a pass arrives
var hitter: Guy             ## who knocked the ball away
var show_move := 0.0        ## keeps a move's blur on screen for a moment
var taker: Guy              ## who intercepted it
var ball_vel := Vector2.ZERO
var hop := 0.0
var wound := 0.0
var known := 0.0            ## how well the defense knows this play. It learns when you repeat one
var choosing := false       ## you are still picking a defense
var secret := false         ## their formation is a secret until you pick
var previewing := false     ## you are pointing at a call, so its jobs are shown
var cpu_wait := 1.2        ## when the computer passer starts to look. Sometimes he holds the ball too long
var cpu_read := {}         ## how the computer passer misjudges each receiver this play
var auto := false           ## the computer plays your side too (used for testing)
var los := 35.0
var first_down := 45.0
var carrier: Guy
var ball := Vector2.ZERO
var in_air := false
var stride := Vector2.ZERO  ## how the receiver was moving when the ball was thrown
var target: Guy
var throw_from := Vector2.ZERO
var land := Vector2.ZERO
var air_time := 0.0
var air_total := 1.0
var clock := 0.0
var carry_clock := 0.0
var handed_off := false
var wants_ball := false
var cam := 45.0
var cam_speed := 0.0
var cam_rest := 45.0        ## where the camera sits between plays
var ring_off: Vector2:
	get: return hand.ring
	set(v): hand.ring = v
var font := ThemeDB.fallback_font

# ------------------------------------------------------------------ setup

## play: {formation, run: true or false, spots: five starting spots, routes: five lists of points, handoff: who carries on a run}
func setup(your_team: Team, play: Dictionary, call_name: String, line: float, sticks: float, defenders: Team = null) -> void:
	var xs := defenders if defenders else Team.computer_defense()
	team = your_team
	los = line
	first_down = sticks
	_reset()
	var origin := Vector2(MID, los)
	for id in Team.ORDER:
		var i := Team.CATCHERS.find(id)
		var g := _make(id, team.kinds[id], true, origin + (play.spots[i] if i >= 0 else Team.SPOTS[id]), team.speed(id) * team.pace)
		g.toughness = team.toughness(id)
		g.power_points = team.points(id, "strength")
		g.quick_points = team.points(id, "speed")
		g.hold = team.block_loss(id)
		if i >= 0:
			g.hands = team.value(Team.WON, id, "catching")
			g.drops = team.value(Team.DROPS, id, "catching")
			g.reach = team.value(Team.REACH, id, "catching")
			for p in Team.path(play, i).slice(1):
				g.route.append(Vector2(origin.x + p.x, minf(origin.y + p.y, 108.5)))
	var men := Defense.line_up(call_name, play.spots)
	for id in men:
		var kind: String = id.rstrip("1234")
		var p: Vector2 = origin + men[id][0]
		p.y = minf(p.y, 108.0)
		p.x = clampf(p.x, 1, WIDTH - 1)
		var g := _make(id, kind, false, p, xs.value(Team.CHASE[kind], id, "speed") * xs.pace)
		g.job = men[id][1]
		g.react = Defense.READS[kind]
		g.power = Defense.TACKLE_POWER[kind] * xs.value(Team.TACKLE, id, "tackling")
		g.rush = xs.value(Team.RUSH, id, "rush") if kind == "DL" else 1.0
		if kind != "DL":
			g.cover = xs.value(Team.REACT, id, "coverage")
			g.picks = xs.value(Team.PICKS, id, "coverage")
			g.fight = xs.value(Team.FIGHT, id, "coverage")
	runner = by_id[Team.CATCHERS[play.handoff]] if play.run else null
	scheme = play.get("block", "gap")
	stacked = call_name in ["run", "goal"]
	jet = play.run and play.spots[play.handoff].y >= Team.BACKFIELD
	motion = jet
	rpo = play.run and play.get("rpo", false)
	bite = randf() < RPO_BITE + (0.25 if call_name in ["run", "goal"] else (-0.25 if call_name in ["cover 4", "prevent"] else 0.0))
	carrier = by_id.QB
	if runner:
		_assign_blocks()
	ball = origin
	state = SET
	cpu_wait = 1.2 if randf() < 0.78 else randf_range(2.4, 3.6)
	for id in Team.CATCHERS:
		cpu_read[id] = randfn(0, 0.8)
	if auto:
		user = null
		follow_ball = false
	else:
		for h in humans():
			h.guy = by_id["QB" if h.offense else "LB1"]
			h.follow = h.offense

func humans() -> Array:
	return [me, them] if them else [me]

## The person controlling this player, or null.
func human(g: Guy) -> Human:
	if me.guy == g and not auto:
		return me
	return them if them and them.guy == g else null

func steered(g: Guy) -> bool:
	var h := human(g)
	return h != null and h.moved

## Does something on behalf of the other person.
func as_them(what: Callable) -> void:
	hand = them
	what.call()
	hand = me

## Everyone following the ball now controls g.
func _follow(g: Guy) -> void:
	for h in humans():
		if h.follow:
			hand = h
			_give_control(g)
	hand = me

func _reset() -> void:
	guys.clear()
	by_id.clear()
	kick = ""
	meter = 0
	doink = false
	after = 0.0
	flip = false
	swapped = false
	runner = null
	rpo = false
	give = false
	returning = false
	motion = false
	jet = false
	target = null
	taker = null
	hitter = null
	word = ""
	word_time = 0
	slow = 0
	pitching = 0
	ball_vel = Vector2.ZERO
	hop = 0
	wound = 0
	in_air = false
	handed_off = false
	wants_ball = false
	for h in humans():
		h.rest()
	clock = 0.0
	carry_clock = 0.0

## Decides who each blocker takes on a run, and which way he pushes him.
##   gap    everyone pushes his man away from the lane you drew
##   zone   the whole line steps and pushes toward the run, and the back finds a crease
##   pull   same as gap, and the guard from the far side runs over to lead the way
func _assign_blocks() -> void:
	var path := [runner.start] + runner.route
	lane = path[-1].x
	for i in range(1, path.size()):
		if path[i].y >= los and path[i - 1].y < los:
			lane = lerpf(path[i - 1].x, path[i].x, (los - path[i - 1].y) / (path[i].y - path[i - 1].y))
			break
	var side := signf(lane - MID) if absf(lane - MID) > 0.6 else signf(lane - runner.start.x + 0.01)
	var blockers := guys.filter(func(g): return g.off and g != runner and g.id != "QB" and g.route.is_empty())
	if scheme == "pull":
		var guard: Guy = by_id["L2" if side > 0 else "L4"]
		guard.pulls = true
		blockers.erase(guard)
	var front := guys.filter(func(g): return not g.off and g.pos.y < los + 8.5)
	var step := side * 1.1 if scheme == "zone" else 0.0
	var pairs := []
	for b in blockers:
		for d in front:
			var cost: float = Vector2(b.pos.x + step, b.pos.y).distance_to(d.pos) + 0.15 * absf(d.pos.x - lane)
			pairs.append([cost, b, d])
	pairs.sort_custom(func(a, b): return a[0] < b[0])
	var taken := []
	for p in pairs:
		if p[0] > 9 or p[1].mark or p[2] in taken:
			continue
		p[1].mark = p[2]
		taken.append(p[2])
		var away := signf(p[2].pos.x - lane + 0.01)
		p[1].drive = Vector2(side * 0.8, 0.6) if scheme == "zone" else Vector2(away, 0.35)
		if scheme == "gap" and absf(p[2].pos.x - lane) < 2.5:
			p[1].drive *= 2.0   # the push is hardest where the hole has to open

## Runs to the outside take longer to read: everyone steps up toward the line first.
func _wide() -> float:
	if runner == null:
		return 1.0
	if rpo:
		return 0.15 if bite else 1.5   # already stepping up, or already dropping back
	var late := lerpf(0.7, 2.0, clampf((absf(lane - MID) - 3.5) / 4.5, 0, 1))
	return late * (0.72 if scheme == "pull" else 1.0) * (1.4 if jet else 1.0) * (0.5 if stacked else 1.0)   # a pulling guard gives it away

## Where a blocker goes on a run, or null if he has nobody left to block.
func _run_block(g: Guy):
	if g.pulls and carrier and carrier.pos.y < los + 9:
		return _pull(g)
	if g.mark and g.mark.stun <= 0 and g.mark.pos.distance_to(g.pos) < 9 and carrier and carrier.pos.y < g.mark.pos.y + 1:
		# Get between him and the lane.
		return g.mark.pos + Vector2(signf(lane - g.mark.pos.x) * 0.45, -0.55)
	return null

## The back waits for his guard to clear the way, a little.
func _patience(g: Guy) -> float:
	if absf(lane - MID) < 2:
		return 1.0   # straight ahead there is no time to wait
	for o in guys:
		if o.pulls and not o.hit:
			return lerpf(0.55, 1.0, clampf((o.pos.distance_to(g.pos) if absf(lane - o.pos.x) < absf(lane - g.pos.x) else 0.0) / LEAD_GAP, 0, 1))
	return 1.0

## The pulling guard: a step back, flat behind the line to the lane, then through the first
## defender nobody has blocked. He hits him from the lane side, so the man is driven out of the way.
func _pull(g: Guy) -> Vector2:
	var turn := lane - signf(lane - g.start.x) * 0.8
	var there := g.hit or absf(g.pos.x - turn) < 1.6 or signf(turn - g.pos.x) != signf(lane - g.start.x)
	if not there:
		return Vector2(lerpf(g.pos.x, turn, 0.35) if g.pos.y > los - 1.7 else turn, los - 2.3)
	var man: Guy = null
	var low := 8.0
	for d in guys:
		if d.off or d.stun > 0 or (d.blocked and d.blocker != g):
			continue
		if (d.pos.x - lane) * signf(lane - g.start.x) < -2.0 and absf(lane - MID) > 2:
			continue   # already behind the play
		var gap := d.pos.distance_to(Vector2(lane, maxf(los + 1.0, g.pos.y))) + (3.0 if d.pos.y < g.pos.y - 1.5 else 0.0)
		if d.blocker == g and d.blocked:
			gap -= 3   # stay on the man he already has
		if gap < low:
			low = gap
			man = d
	if man == null:
		return g.pos + Vector2(clampf(lane - g.pos.x, -1, 1), 3)
	g.mark = man
	g.drive = Vector2(signf(man.pos.x - lane + 0.01 * signf(lane - MID)), 0.6)
	return man.pos + Vector2(signf(lane - man.pos.x) * 0.3, -0.3)

## The man in motion runs across, and his man goes with him. Then the ball is snapped.
func _move_in_motion(dt: float) -> void:
	clock += dt
	var goal: Vector2 = runner.route[runner.leg] if runner.leg < runner.route.size() else runner.pos
	if runner.pos.distance_to(goal) < 0.7:
		runner.leg += 1
	runner.vel = runner.vel.move_toward((goal - runner.pos).limit_length(1.0) * runner.speed * 0.95, 26 * dt)
	runner.pos += runner.vel * dt
	runner.pos.y = minf(runner.pos.y, los - 0.8)
	for d in guys:
		if d.job == "man:" + runner.id and not (human(d) and human(d).hold):
			d.vel = d.vel.move_toward(Vector2(clampf(runner.pos.x - d.pos.x, -1, 1) * d.speed * 0.8, 0), 20 * dt)
			d.pos += d.vel * dt
	if absf(runner.pos.x - by_id.QB.pos.x) < MOTION_SNAP or clock > 3.0 or runner.leg >= runner.route.size():
		motion = false
		clock = 0
		for g in guys:
			g.start = g.pos if g == runner else g.start

func _make(id: String, kind: String, off: bool, p: Vector2, speed: float) -> Guy:
	var g := Guy.new()
	g.id = id
	g.kind = kind
	g.off = off
	g.pos = p
	g.start = p
	g.speed = speed
	g.shed_at = randf_range(2.0, 4.6)
	guys.append(g)
	by_id[id] = g
	return g

func snap() -> void:
	if state == SET:
		state = LIVE
		for h in humans():
			h.hold = h.guy != null and not h.guy.off and not auto and kick in ["", "goal"]

## Keeps the two lines on the field while you pick a play.
func show_lines(line: float, sticks: float) -> void:
	los = line
	first_down = sticks
	lines_only = true

func clear() -> void:
	lines_only = false
	_reset()
	for h in humans():
		h.guy = null
	carrier = null
	state = IDLE

# ------------------------------------------------------------------ user actions



## The player under a point on the screen, or null.
func player_at(at: Vector2) -> Guy:
	var best: Guy = null
	var reach := 1.3 * PX
	for g in guys:
		if to_screen(g.pos).distance_to(at) < reach:
			reach = to_screen(g.pos).distance_to(at)
			best = g
	return best

## The X under a point on the screen, or null.
func defender_at(at: Vector2) -> Guy:
	var best: Guy = null
	var reach := 2.0 * PX
	for g in guys:
		if not g.off and to_screen(g.pos).distance_to(at) < reach:
			reach = to_screen(g.pos).distance_to(at)
			best = g
	return best

## Takes control of another X, before the snap or during the play.
func take_over(g: Guy) -> void:
	if g and g != user and state != DEAD and state != IDLE:
		_give_control(g)

## Tab before the snap: go through the Xs from left to right.
func next_defender() -> void:
	var line := guys.filter(func(g): return not g.off)
	line.sort_custom(func(a, b): return a.pos.x < b.pos.x)
	take_over(line[(line.find(user) + 1) % line.size()])

## F: the returner will take the punt where he catches it, with no return.
func wave_fair() -> void:
	if kick == "punt" and stage != RETURN and user and user.id == "R":
		fair = true

func can_throw() -> bool:
	return state == LIVE and kick == "" and not motion and not in_air and carrier == by_id.QB and not handed_off \
		and (runner == null or rpo) and carrier.pos.y < los + 0.5

## Throw to a spot on the field. The receiver who can best reach it goes after the ball.
func user_throw_to(spot: Vector2) -> void:
	if can_throw() and user == carrier:
		_throw(spot)

## On an RPO: the chance to hand off is gone, so the QB throws or runs.
func pull_ball() -> void:
	runner = null
	rpo = false

## Space: truck with the ball, hand off on an RPO, call for a pass as a receiver, dive on defense.
func user_action() -> void:
	hand.hold = false
	if state != LIVE or user == null or user.stun > 0:
		return
	if user == carrier and returning:
		truck(user)
	elif user.off and not returning:
		if user != carrier:
			wants_ball = user.id in Team.CATCHERS
		elif rpo and not handed_off:
			give = true
		else:
			truck(user)
	elif user.blocked:
		user.block_time += 0.4  # tap to fight off the block
	elif user.cooldown <= 0:
		user.burst = 0.3
		user.cooldown = 1.3

## Q and E: a hard cut to one side.
func user_juke(side: float) -> void:
	if state == LIVE and user and user == carrier and user.stun <= 0 and not (rpo and not handed_off):
		juke(user, side)

func _start_move(g: Guy, what: String, wait: float) -> bool:
	if g.cooldown > 0 or g.move != "":
		return false
	g.move = what
	g.move_time = 0
	g.cooldown = wait
	g.trail.clear()
	show_move = 0.5
	return true

## It beats a defender who is close and committed. If he is already moving the way you cut,
## he stays with you. Too early, and he has time to adjust.
func juke(g: Guy, side: float) -> void:
	if not _start_move(g, "juke", SKILL_WAIT):
		return
	g.move_dir = Vector2(side, 0)
	for d in guys:
		if d.off == g.off or d.blocked or d.stun > 0:
			continue
		var gap := g.pos - d.pos
		var far := gap.length()
		var closing := (d.vel - g.vel).dot(gap.normalized())
		if far < JUKE_NEAR or far > JUKE_FAR or closing < 1.0:
			continue
		var with_you := d.vel.x * side   # above 0 = already going your way
		var beat := with_you < 2.5 and (absf(d.pos.x - g.pos.x) < 1.6 or with_you < -1.0)
		if beat and randf() < JUKE_ODDS + 0.04 * g.quick_points:
			_beaten(d, 0.75)
		else:
			# He read it and goes with you.
			d.stick = 0.45
			d.vel = Vector2(side * JUKE_WIDTH, d.vel.y * 0.5)

## Shoulder down. Strength against the tackling of the man in front of you.
func truck(g: Guy) -> void:
	if not _start_move(g, "truck", SKILL_WAIT):
		return
	g.move_dir = g.vel.normalized() if g.vel.length() > 1 else Vector2(0, -1 if returning else 1)

## He keeps sliding the way he was going and is out of it for a moment.
func _beaten(d: Guy, share: float) -> void:
	d.stun = DOWN_TIME * share
	d.touching = false
	d.burst = 0

## Runs the move a ball carrier is making, one step at a time.
func _update_move(g: Guy, dt: float) -> void:
	g.move_time += dt
	if g.trail.is_empty() or g.trail[-1].distance_to(g.pos) > 0.35:
		g.trail.append(g.pos)
		if g.trail.size() > 6:
			g.trail.pop_front()
	match g.move:
		"juke":
			g.vel = Vector2(g.move_dir.x * (JUKE_WIDTH + 0.45 * g.quick_points), g.vel.y * 0.97)
			if g.move_time > JUKE_TIME:
				g.vel.x *= 0.45
				g.move = ""
		"truck":
			for d in guys:
				if d.off == g.off or d.blocked or d.stun > 0:
					continue
				var gap := d.pos - g.pos
				if gap.length() < 1.35 and gap.normalized().dot(g.move_dir) > 0.35:
					var win := 0.34 + 0.11 * g.power_points - 0.35 * (d.power - 1.0)
					if randf() < win:
						_beaten(d, 1.0)
						# Knocked back and off to the side.
						var aside := signf((d.pos - g.pos).dot(Vector2(g.move_dir.y, -g.move_dir.x)) + randf_range(-0.2, 0.2))
						d.vel = g.move_dir * 4.0 + Vector2(g.move_dir.y, -g.move_dir.x) * aside * 4.5
						g.vel *= 0.7
						g.contact = maxf(0, g.contact - 0.1)
					else:
						g.contact += 0.22          # he stood you up
						g.vel *= 0.35
					g.move = ""
					return
			if g.move_time > TRUCK_TIME:
				g.move = ""

## The computer's runners use the same moves.
func _computer_move(g: Guy) -> void:
	if g.cooldown > 0 or g.move != "":
		return
	if guys.any(func(d): return d.touching):
		if g.grabbed > 0.12 and randf() < 0.03:
			truck(g)
		return
	for d in guys:
		if d.off == g.off or d.blocked or d.stun > 0:
			continue
		var gap := d.pos - g.pos
		if gap.length() < 2.3 and gap.y * (-1 if returning else 1) > -0.3 and randf() < 0.035:
			if g.power_points > g.quick_points and absf(gap.x) < 0.7:
				truck(g)
			else:
				juke(g, -signf(d.vel.x) if absf(d.vel.x) > 1.5 else -signf(gap.x + 0.01))
			return

## Tab during a play: jump to the X nearest the ball, or where it is coming down.
func user_switch() -> void:
	if state != LIVE or (user_offense and not returning):
		return
	var spot := land if in_air else ball
	var others := guys.filter(func(g): return g.off == (returning and user_offense) and g != user and g != carrier and g.stun <= 0)
	var free := others.filter(func(g): return not g.blocked)   # skip anyone stuck on a block
	take_over(_nearest(free if free else others, spot))

# ------------------------------------------------------------------ simulation

func _physics_process(delta: float) -> void:
	now_time += delta
	strike_time = maxf(0, strike_time - delta)
	if state == SET and meter > 0:
		_run_meter(delta)
	if mirror:
		_follow_host(delta)
		_move_camera(delta)
		queue_redraw()
		return
	if slow > 0:
		slow -= delta
		delta *= 0.35
	if state == LIVE:
		var dir := Input.get_vector("left", "right", "down", "up") if InputMap.has_action("left") else Vector2.ZERO
		step(delta, -dir if flip else dir)
	elif state == DEAD:
		_wind_down(delta)
	_move_camera(delta)
	queue_redraw()

## Ignores a key you were already holding when control moved to a new player,
## and hands a receiver back to his route when you stop steering him.
func _fresh_input(dir: Vector2, dt: float) -> Vector2:
	last_dir = dir
	if stale_dir != Vector2.ZERO:
		if dir.distance_to(stale_dir) < 0.1:
			return Vector2.ZERO
		stale_dir = Vector2.ZERO
	if dir != Vector2.ZERO:
		hand.hold = false
		user_moved = true
		user_idle = 0
	elif user_moved and user and user.off and user != carrier and not in_air:
		user_idle += dt
		if user_idle > 0.3:
			user_moved = false
	return dir

## Eases in and out, so the camera never jerks when the ball or your player changes.
func _move_camera(dt: float) -> void:
	var goal := cam_rest if state == IDLE else _cam_goal()
	cam_speed += ((goal - cam) * CAM_PULL * CAM_PULL - cam_speed * 2 * CAM_PULL) * dt
	cam += cam_speed * dt
	ring_off *= exp(-9 * dt)

## Moves the camera to a yard line, right away or with a glide.
func look_at_yard(y: float, glide := false) -> void:
	cam_rest = y
	if not glide:
		cam = y
		cam_speed = 0

func _give_control(g: Guy) -> void:
	if user:
		ring_off += user.pos - g.pos
	user = g
	hand.hold = false
	user_moved = false
	user_idle = 0
	stale_dir = last_dir

func _cam_goal() -> float:
	var y := ball.y + (-7 if returning else 8)
	if kick != "":
		if stage == WAIT:
			y = kick_spot.y + (12 if kick == "goal" else -11)
		elif stage != RETURN:
			y = ball.y + (0 if kick == "goal" else -4)
	elif state == SET:
		y = los + 10   # deep routes and a deep back both fit
	elif motion or (carrier and carrier.id == "QB" and not handed_off and ball.y < los):
		y = minf(los + 10, ball.y + 15)  # look downfield before the throw
	elif in_air:
		y = maxf(ball.y, land.y - 6)
	return clampf(y, 11, 99)

func step(dt: float, user_dir := Vector2.ZERO) -> void:
	if motion:
		_move_in_motion(dt)
		return
	clock += dt
	carry_clock += dt
	show_move = maxf(0, show_move - dt)
	word_time = maxf(0, word_time - dt)
	me.raw = user_dir
	for h in humans():
		hand = h
		h.dir = _fresh_input(h.raw, dt)
	hand = me
	_update_blocks(dt)
	for g in guys:
		g.stun = maxf(0, g.stun - dt)
		g.burst = maxf(0, g.burst - dt)
		g.cooldown = maxf(0, g.cooldown - dt)
		g.free = maxf(0, g.free - dt)
		g.stick = maxf(0, g.stick - dt)
		var want := Vector2.ZERO
		var top := g.speed
		var h := human(g)
		if h and h.moved and not (in_air and g == target and h.follow) and not (runner and not handed_off and not rpo):
			want = h.dir.limit_length(1.0)
			top *= USER_SPEED_BONUS
		elif h and h.hold:
			want = Vector2.ZERO
		else:
			want = _think(g) - g.pos
			want = want.limit_length(1.0)
			if _wandering(g):
				want *= WANDER_SPEED
		if rpo and g == runner and not handed_off:
			if not give:   # rides through slowly so the QB can read it
				top *= 0.5 if g.pos.distance_to(by_id.QB.pos) > HAND_REACH else 0.3
		if g == runner and scheme == "pull" and not jet and g.pos.y < los - 1 and not steered(g):
			top *= _patience(g)
		if g.pulls:
			top = maxf(top, LEAD_SPEED if not g.hit else 7.2)
		if g == carrier:
			if not (g == runner and g.pos.y < los + 1):   # full speed until he is through the line
				top *= CARRIER_SPEED
			if guys.any(func(d): return d.touching):
				top *= CONTACT_SLOW
		if g.burst > 0:
			top *= 1.7
		if g.blocked:
			top *= 0.14
		if g.stun > 0:
			top = 0
		if g.move != "" and g == carrier:
			_update_move(g, dt)
			g.pos += g.vel * dt
			continue
		var grip := CUT if g.off and g != carrier and not g.route.is_empty() else 26.0
		if g.pulls and not g.hit:
			grip = 60.0
		if in_air:
			if g == target and air_time > RECEIVER_REACT:
				# Leaving a route costs time: he has to bend his run toward the ball.
				grip = RECEIVER_TURN
				top *= CHASE_BURST
				if (h == null or h.follow or not h.moved) and top > 0:
					want = _chase(g.pos, top, air_total - air_time)
			elif not g.off and g.job != "rush":
				grip = DEFENDER_TURN
		if g.stick > 0:
			top *= 1.3
			grip = 70.0
		if g.stun > 0:
			grip = 7.0   # sliding, off balance
		g.top = top if h == null or h.moved else top * USER_SPEED_BONUS
		g.grip = grip
		g.vel = g.vel.move_toward(want * top, grip * dt)
		g.pos += g.vel * dt
		if g != carrier:
			g.pos = g.pos.clamp(Vector2(-1, -10), Vector2(WIDTH + 1, 110))
	_push_apart()
	if kick != "" and stage != RETURN:
		_kick_ball(dt)
	elif in_air:
		_fly(dt)
	else:
		_ball_rules(dt)

func _think(g: Guy) -> Vector2:
	if returning:
		return _think_return(g)
	if kick != "" and (stage != RETURN or not g.off):
		return _think_kick(g)
	return _think_offense(g) if g.off else _think_defense(g)

func _think_offense(g: Guy) -> Vector2:
	if g == carrier:
		if g.id == "QB" and not handed_off:
			return _think_qb(g)
		return _run_to_daylight(g)
	# The runner starts down his path at the snap, and the QB meets him on the way.
	if g == runner and not handed_off:
		if g.leg < g.route.size() - 1 and g.pos.distance_to(g.route[g.leg]) < 0.9:
			g.leg += 1
		return g.route[g.leg] if g.leg < g.route.size() else g.pos + Vector2(0, 3)
	if runner:
		var block = _run_block(g) if g.id != "QB" else null
		if block != null:
			return block
	var downfield := carrier != null and (handed_off or carrier.id != "QB" or carrier.pos.y > los)
	if not g.route.is_empty() and not downfield:
		if g.leg < g.route.size() and g.pos.distance_to(g.route[g.leg]) < 0.7:
			g.leg += 1
		if _route_done(g) and clock > g.drift_time:
			_pick_drift(g)
		return _route_aim(g, g.pos, g.leg)
	# Everyone else blocks the most dangerous defender near him.
	var guard: Guy = carrier if carrier else by_id.QB
	var best: Guy = null
	var low := 14.0
	for d in guys:
		if d.off or d.stun > 0:
			continue
		# While the QB has it, worry about the rush, not men in coverage.
		if guard.id == "QB" and d.job != "rush" and d.pos.distance_to(guard.pos) > 5:
			continue
		var taken := 0.0 if d.blocked else -4.0
		for mate in guys:
			if mate.off and mate != g and mate != guard and mate.pos.distance_to(d.pos) < g.pos.distance_to(d.pos):
				taken += 2.5
		var s := g.pos.distance_to(d.pos) + 0.25 * d.pos.distance_to(guard.pos) + taken
		if s < low:
			low = s
			best = d
	if best:
		return best.pos + (guard.pos - best.pos).limit_length(0.7)
	return g.pos + Vector2(0, 2)

## Where a receiver runs next: every point of his route, then an open spot nearby.
func _route_aim(g: Guy, from: Vector2, leg: int) -> Vector2:
	if leg < g.route.size():
		return g.route[leg]
	if g.route.is_empty():
		return g.pos
	return g.drift if g.drift != Vector2.ZERO else g.route[-1]

func _route_done(g: Guy) -> bool:
	return not g.route.is_empty() and g.leg >= g.route.size()

func _wandering(g: Guy) -> bool:
	return g.off and g != carrier and _route_done(g) and not (in_air and g == target) \
		and runner == null and (carrier == null or (carrier.id == "QB" and carrier.pos.y <= los))

## After the route, look for space close to where it ended.
func _pick_drift(g: Guy) -> void:
	g.drift_time = clock + randf_range(0.7, 1.2)
	var top := -INF
	for i in 8:
		var p: Vector2 = g.route[-1] + Vector2(randf_range(0.4, 1), 0).rotated(randf() * TAU) * WANDER_RANGE
		p = p.clamp(Vector2(1.5, los + 1), Vector2(WIDTH - 1.5, 108.5))
		var room := 7.0
		for d in guys:
			if not d.off:
				room = minf(room, d.pos.distance_to(p))
		room -= g.pos.distance_to(p) * 0.15
		if room > top:
			top = room
			g.drift = p

## Speed and direction (0 to 1) that meets the ball exactly as it lands.
func _chase(from: Vector2, top: float, left: float) -> Vector2:
	return ((land - from) / maxf(0.08, left) / top).limit_length(1.0)

## One small step along the route, used to look ahead.
func _peek(g: Guy, p: Vector2, v: Vector2, leg: int, dt: float) -> Array:
	if leg < g.route.size() and p.distance_to(g.route[leg]) < 0.7:
		leg += 1
	var top := g.speed * (WANDER_SPEED if leg >= g.route.size() else 1.0)
	v = v.move_toward((_route_aim(g, p, leg) - p).limit_length(1.0) * top, CUT * dt)
	return [p + v * dt, v, leg]

## Where a receiver will be t seconds from now if he stays on his route.
func _predict(g: Guy, t: float) -> Vector2:
	if steered(g) or g.route.is_empty():
		return g.pos + g.vel * t
	var now := [g.pos, g.vel, g.leg]
	while t > 0:
		now = _peek(g, now[0], now[1], now[2], 0.04)
		t -= 0.04
	return now[0]

## How he would be moving t seconds from now if he stayed on his route. A cut he was
## already going to make does not count as breaking stride.
func _route_vel(g: Guy, t: float) -> Vector2:
	if steered(g) or g.route.is_empty():
		return g.vel
	var now := [g.pos, g.vel, g.leg]
	while t > 0:
		now = _peek(g, now[0], now[1], now[2], 0.04)
		t -= 0.04
	return now[1]

## How far from the landing spot he would end up if he went after the ball.
## Counts the direction he is already running, so nobody is sent back for a ball a teammate can reach.
func _chase_gap(g: Guy) -> float:
	var p := g.pos
	var v := g.vel
	var leg := g.leg
	var t := 0.0
	while t < air_total:
		if t < RECEIVER_REACT:
			var now := _peek(g, p, v, leg, 0.04)
			p = now[0]
			v = now[1]
			leg = now[2]
		else:
			var top := g.speed * CHASE_BURST
			v = v.move_toward(_chase(p, top, air_total - t) * top, RECEIVER_TURN * 0.04)
			p += v * 0.04
		t += 0.04
	return p.distance_to(land) + (v - g.vel).length() * 0.08

func _think_qb(q: Guy) -> Vector2:
	var drop := q.start + Vector2(0, -2.0)
	if handed_off:
		return q.start
	if runner:
		if rpo and human(q) == null and clock > 0.7:
			# The computer reads it: linebackers up means there is room behind them.
			var open_man: Guy = null
			var most := 3.0 if bite else 4.6
			for id in Team.CATCHERS:
				var r: Guy = by_id[id]
				if r != runner and not r.route.is_empty() and _openness(r) > most:
					most = _openness(r)
					open_man = r
			if open_man:
				_throw(_lead(open_man), open_man)
				return q.pos
		# Reach the closest point of his path, but never chase him far.
		var on := Geometry2D.get_closest_point_to_segment(q.start, runner.pos, runner.route[runner.leg] if runner.leg < runner.route.size() else runner.pos)
		var spot := on + (q.start - on).normalized() * 0.9
		return q.start + (spot - q.start).limit_length(1.8)
	if steered(q):
		return q.pos
	var heat := 99.0
	for d in guys:
		if not d.off and not d.blocked and d.stun <= 0:
			heat = minf(heat, d.pos.distance_to(q.pos))
	# The computer throws for its own QB, and for yours if you control someone else.
	if human(q) == null:
		if wants_ball and clock > 0.5 and user.off:
			_throw(_lead(user), user)
			return q.pos
		if clock > (1.1 if user_offense else cpu_wait):
			var best: Guy = null
			var most := -9.0
			for id in Team.CATCHERS:
				var r: Guy = by_id[id]
				var o := _openness(r) + clampf(r.pos.y - los, -3, 18) * 0.09
				if not user_offense:
					# He looks downfield first, and does not see everything.
					o = minf(_openness(r), 4.5) + clampf(r.pos.y - los, -3, 18) * 0.13 + cpu_read[id]
				if o > most:
					most = o
					best = r
			var need := lerpf(4.6, 2.2, clampf((clock - 1.1) / 2.2, 0, 1)) + (0.0 if user_offense else 1.0)
			if most > need or ((heat < (2.6 if user_offense else 1.6) or clock > 4.0) and most > (1.2 if user_offense else 2.2)):
				_throw(_lead(best) + (Vector2.ZERO if user_offense else Vector2(randfn(0, 0.6), randfn(0, 0.8)) * (1.7 if heat < 3 else 1.0)), best)
				return q.pos
			if not user_offense and heat < 1.7 and clock > 2.2 and most < 1.6:
				# Nobody open and about to be hit: throw it away.
				var side := -2.5 if q.pos.x < MID else WIDTH + 2.5
				_throw(Vector2(side, los + 6))
				return q.pos
			if clock > (4.4 if user_offense else 3.4) and heat > 2:
				return q.pos + Vector2(0, 5)  # nobody open, so run
	if heat < (3.0 if user_offense else 1.9):
		var n := _nearest(guys.filter(func(d): return not d.off and not d.blocked), q.pos)
		if n:
			return q.pos + (q.pos - n.pos).normalized() * 3 + Vector2(0, 1.5)
	return drop

func _openness(r: Guy) -> float:
	var spot := _lead(r)
	var near := 9.0
	for d in guys:
		if not d.off:
			near = minf(near, minf(d.pos.distance_to(spot), d.pos.distance_to(r.pos) + 0.8))
	return near

## Picks the running lane with the most upfield room.
func _run_to_daylight(g: Guy) -> Vector2:
	if g == runner and g.leg < g.route.size() and g.pos.y < los + (-1.2 if scheme == "zone" else 1.0):
		if g.pos.distance_to(g.route[g.leg]) < 0.9 or g.pos.y > g.route[g.leg].y + 0.5:
			g.leg += 1
		if g.leg < g.route.size():
			return g.route[g.leg]
	var best := Vector2.UP
	var top := -INF
	for i in range(-4, 5):
		var dir := Vector2(0, -1 if returning else 1).rotated(i * 0.33)
		var s := absf(dir.y) * 2.0
		for d in guys:
			if d.off == g.off or d.stun > 0:
				continue
			for ahead in [1.5, 4.0]:
				var gap: float = (g.pos + dir * ahead).distance_to(d.pos)
				s -= maxf(0, 3.2 - gap) * (0.5 if d.blocked else 1.0)
		var x: float = g.pos.x + dir.x * 4
		if x < 1.5 or x > WIDTH - 1.5:
			s -= 3
		if s > top:
			top = s
			best = dir
	if human(g) == null:
		_computer_move(g)
	return g.pos + best * 4

func _think_defense(g: Guy) -> Vector2:
	if in_air:
		if g.pos.distance_to(land) < 11 and g.job != "rush" and air_time > (DEFENDER_REACT if target and g.job == "man:" + target.id else HELP_REACT) * g.cover * (1 - known):
			return land
	elif carrier and (carrier.id != "QB" or carrier.pos.y > los) and carry_clock > g.react + (RUN_READ * (1 - known) * (ZONE_READ if g.job.begins_with("zone") else 1.0) * _wide() if handed_off else 0.0):
		return _cut_off(g)
	if g.job == "rush":
		if runner and handed_off and g.free > 0:   # he beat his man and sees the ball
			return _cut_off(g)
		if runner and handed_off:   # still charging at the backfield, not at the back
			return by_id.QB.start + Vector2(clampf(g.start.x - MID, -4, 4) * 0.8, 1.5)
		return carrier.pos if carrier else ball
	if rpo and not handed_off and g.kind == "LB" and clock > 0.3:
		# Read them: they step up to stop the run, or drop back into the passing lanes.
		return Vector2(lerpf(g.pos.x, MID, 0.3), los + 1.2) if bite else Vector2(g.start.x, los + 8.5)
	if g.job.begins_with("man:"):
		var r: Guy = by_id[g.job.substr(4)]
		# Once he has seen the play, he runs to where the route is going. Otherwise he is
		# always reacting a moment late, so a sharp cut leaves him a step behind.
		var next := _predict(r, known * 0.8) if known > 0 else r.pos - r.vel * COVER_LAG * g.cover
		var turned := g.pos.y - r.pos.y < TURN_AT or r.pos.y > los + 9
		if not turned:
			# Backing up in front of him until he gets close.
			return Vector2(next.x + signf(MID - next.x) * 0.6, maxf(next.y + TURN_AT, lerpf(g.pos.y, next.y + TURN_AT, 0.5)))
		# Then he turns and runs on the inside hip, even with him or half a step behind.
		return Vector2(next.x + signf(MID - next.x + 0.01) * 0.85, next.y + 0.3) + r.vel * 0.12

	var z := g.job.substr(5).split(",")
	var home := Vector2(MID + float(z[0]), minf(los + float(z[1]), 106))
	var threat: Guy = null
	var reach := 10.0
	for id in Team.CATCHERS:
		var r: Guy = by_id[id]
		var d := r.pos.distance_to(home)
		if d < reach:
			reach = d
			threat = r
	if threat:
		home = home.lerp(threat.pos + Vector2(0, 1.0), 0.7)
	if float(z[1]) > 12:  # deep zones stay behind every receiver on their side
		for id in Team.CATCHERS:
			var r: Guy = by_id[id]
			if absf(r.pos.x - g.pos.x) < 13:
				home.y = maxf(home.y, r.pos.y + 1.5)
	return home

## The spot where a defender can meet the runner, not where the runner is now.
func _cut_off(g: Guy) -> Vector2:
	for i in range(0, 26):
		var t := i * 0.1
		var spot := carrier.pos + carrier.vel * t
		if g.pos.distance_to(spot) <= g.speed * t + 0.6:
			return spot
	return carrier.pos + carrier.vel * 2.5

func _update_blocks(dt: float) -> void:
	if returning:
		_return_blocks(dt)
		return
	for d in guys:
		if d.off:
			continue
		var held := false
		if d.stun <= 0 and not in_air:
			for o in guys:
				if o.off and o != carrier and not (d.free > 0 and (o == d.beat or (o.kind == "OL" and runner == null) or clock > 4.5)) and not o.id in ["QB", "H", "K"] and o.stun <= 0 and o.pos.distance_to(d.pos) < 1.35:
					# Men running routes only block once a teammate is running with the ball.
					if not o.route.is_empty() and (carrier == null or (carrier.id == "QB" and not handed_off)):
						continue
					held = true
					if o.pulls and not o.hit and absf(o.pos.x - o.start.x) > 1.2:
						# He arrives running, and it shows.
						o.hit = true
						d.vel = o.drive.normalized() * 6.0
						d.stun = 0.7
						d.block_time = 0
					d.blocker = o
					d.block_time += dt * o.hold * d.rush * (1.0 if user_offense or them else RUSH_HELP) * ((RUN_SHED + known * 2.0) if handed_off else 1.0) * (1 + maxf(0, (carry_clock if kick != "" else clock) - 3) * 0.6)  # nobody holds a block forever
					break
		d.blocked = held
		if held and d.blocker.mark == d and runner:
			# A stronger lineman moves him farther.
			d.pos += d.blocker.drive * DRIVE * clampf(2.4 - 1.0 * d.blocker.hold, 0.1, 1.7) / d.rush * dt
		if held and d.block_time > d.shed_at:
			d.blocked = false
			d.block_time = 0
			d.free = 2.2
			d.beat = d.blocker
			d.shed_at = randf_range(1.4, 3.2)

func _push_apart() -> void:
	for i in guys.size():
		for j in range(i + 1, guys.size()):
			var a := guys[i]
			var b := guys[j]
			if (a.free > 0 and (b == a.beat or (b.kind == "OL" and runner == null))) or (b.free > 0 and (a == b.beat or (a.kind == "OL" and runner == null))):
				continue  # he has beaten his block and slips past
			if a.off and b.off and (a.pulls and not a.hit or b.pulls and not b.hit):
				continue  # his own line lets the pulling guard through
			if (a.stun > 0 and b == carrier) or (b.stun > 0 and a == carrier):
				continue  # you run by a man who is down
			var gap := b.pos - a.pos
			if gap.length() < 0.9 and gap != Vector2.ZERO:
				var push := gap.normalized() * (0.9 - gap.length()) * 0.5
				a.pos -= push
				b.pos += push

## The spot that hits a receiver in stride.
func _lead(r: Guy) -> Vector2:
	var spot := r.pos
	for i in 3:
		spot = _predict(r, maxf(0.3, by_id.QB.pos.distance_to(spot) / team.ball_speed()))
	return spot.clamp(Vector2(0.8, -9), Vector2(WIDTH - 0.8, 109))

func _throw(spot: Vector2, to: Guy = null) -> void:
	if rpo:
		pull_ball()
	throw_from = carrier.pos
	var rusher := _nearest(guys.filter(func(g): return not g.off and not g.blocked and g.stun <= 0), throw_from)
	var hurried := rusher != null and rusher.pos.distance_to(throw_from) < HURRY_RANGE
	spot = throw_from + (spot - throw_from).limit_length(team.longest())
	var miss := throw_from.distance_to(spot) * team.scatter() * (2.6 if hurried else 1.0)
	land = spot + Vector2(randfn(0, miss), randfn(0, miss))
	air_total = maxf(0.3, throw_from.distance_to(land) / team.ball_speed())
	air_time = 0
	in_air = true
	carrier = null
	target = to
	if target == null and _in_bounds(land):
		var low := INF
		for id in Team.CATCHERS:
			var gap := _chase_gap(by_id[id])
			if gap < low:
				low = gap
				target = by_id[id]
	if target:
		stride = _route_vel(target, air_total)
		_follow(target)

func _in_bounds(p: Vector2) -> bool:
	return p.x >= 0 and p.x <= WIDTH and p.y >= -10 and p.y <= 110

func _fly(dt: float) -> void:
	air_time += dt
	ball = throw_from.lerp(land, minf(1, air_time / air_total))
	if air_time < air_total:
		return
	in_air = false
	if target == null or not _in_bounds(land):
		_end("incomplete", los, "Thrown away")
		return
	_settle_pass()

## Who wins the ball depends on who gets to it, not on luck:
##   nobody near the receiver      he catches it
##   receiver there first          he nearly always catches it
##   both there together           a real fight for the ball
##   defender there first          he knocks it away or picks it off
func _settle_pass() -> void:
	var reach := target.pos.distance_to(land)
	var defender := _nearest(guys.filter(func(g): return not g.off and g.stun <= 0), land)
	var cover := defender.pos.distance_to(land) if defender else 99.0
	var can_catch := reach <= DIVE_REACH + target.reach
	if cover < HANDS and (not can_catch or cover < reach - CLEAR_WIN):
		# He beat your man to it.
		if randf() < defender.picks:
			_intercept(defender)
		else:
			_knock_away(defender, "Broken up")
		return
	if not can_catch:
		_loose_ball(ball_dir() * 9.0)
		_say("Overthrown" if throw_from.distance_to(land) > throw_from.distance_to(target.pos) else "Underthrown", land, Color("#c8d2ce"))
		_end("incomplete", los, "Overthrown" if throw_from.distance_to(land) > throw_from.distance_to(target.pos) else "Underthrown")
		return
	if cover < HANDS:
		var edge := clampf((cover - reach) / CLEAR_WIN, -1, 1)   # 1 = receiver clearly there first
		if randf() < minf(0.92, lerpf(CONTESTED, DRAPED, (edge + 1) / 2) * target.hands * defender.fight):
			if edge < -0.2 and randf() < defender.picks * 0.9:
				_intercept(defender)
			else:
				_knock_away(defender, "Broken up")
			return
	# The ball is his. Only a hard catch can be dropped.
	var broke := clampf((target.vel - stride).length() / target.speed - 0.35, 0, 1)
	var hard := BREAK_STRIDE * broke
	var easy := CATCH_REACH + target.reach
	if reach > easy:
		hard = maxf(hard, DIVE_DROP * (reach - easy) / (DIVE_REACH - CATCH_REACH))
	hard *= target.drops
	# With nobody around he can take his time, so drops are rare.
	hard *= lerpf(OPEN_DROP, 1.0, clampf((OPEN - cover) / (OPEN - HANDS), 0, 1))
	if hard > 0.02 and randf() < hard * (1 - team.catch_bonus() * 3):
		# Straight off his hands and down at his feet.
		_loose_ball(target.vel.normalized().rotated(randf_range(-0.4, 0.4)) * 4.5)
		hop = 0.55
		_say("Dropped", target.pos, Color("#c8d2ce"))
		_end("incomplete", los, "Dropped")
		return
	for d in guys:
		d.touching = false
	carrier = target
	carry_clock = 0
	ball = carrier.pos
	_say("Caught", carrier.pos, Color("#7be07b"))
	if cover < HANDS and defender.pos.y > carrier.pos.y - 0.3:
		carrier.contact = CATCH_HIT   # hit by a man in front of him as he catches it

## One word where it happened, with a beat of slow motion so you can see it.
func _say(what: String, at: Vector2, c: Color) -> void:
	word = what
	word_at = at
	word_color = c
	word_time = 1.0 if what == "Caught" else 1.8
	slow = 0.3 if what == "Caught" else 0.45

func ball_dir() -> Vector2:
	return (land - throw_from).normalized()

func _intercept(d: Guy) -> void:
	taker = d
	ball = d.pos
	_say("Intercepted", d.pos, Color("#ffd166"))
	if d.pos.y >= 100:
		_end("int", 100, "Intercepted")   # in the end zone: touchback
		return
	# Now everything runs the other way.
	returning = true
	carrier = d
	carry_clock = 0
	d.toughness = 0.34
	d.cooldown = 0
	d.burst = 0
	for g in guys:
		g.blocked = false
		g.touching = false
		g.block_time = 0
		g.free = 0
		g.contact = 0
		g.power = 1.0
	if auto:
		return
	for h in humans():
		hand = h
		h.follow = false
		h.hold = false
		if h.offense:
			_give_control(_nearest(guys.filter(func(g): return g.off and g.stun <= 0), d.pos + Vector2(0, -4)))
		elif h.guy != d:
			_give_control(d)
		h.stale = Vector2.ZERO
	hand = me

func _think_return(g: Guy) -> Vector2:
	if g == carrier:
		return _run_to_daylight(g)
	if g.off:
		return _cut_off(g) if carry_clock > 0.3 else g.pos + g.vel * 0.3
	# His teammates turn and block whoever is most likely to get him.
	var foe: Guy = null
	var low := 12.0
	for o in guys:
		if not o.off or o.stun > 0 or o.pos.y > carrier.pos.y + 2:
			continue
		var cost := g.pos.distance_to(o.pos) + 0.4 * o.pos.distance_to(carrier.pos) + (3.0 if o.blocked else 0.0)
		if cost < low:
			low = cost
			foe = o
	if foe:
		return foe.pos + (carrier.pos - foe.pos).limit_length(0.7)
	return carrier.pos + Vector2(signf(g.pos.x - carrier.pos.x) * 3, -5)

func _return_blocks(dt: float) -> void:
	for o in guys:
		if not o.off:
			continue
		var held := false
		if o.stun <= 0 and o.free <= 0:
			for d in guys:
				if not d.off and d != carrier and d.stun <= 0 and d.pos.distance_to(o.pos) < 1.3:
					held = true
					o.block_time += dt
					break
		o.blocked = held
		if held and o.block_time > 0.9:
			o.blocked = false
			o.block_time = 0
			o.free = 2.0

func _knock_away(d: Guy, why: String) -> void:
	# Off his hands and a couple of paces away, never back toward him.
	var away := (land - d.pos).normalized() + ball_dir() * 0.5
	_loose_ball(away.normalized().rotated(randf_range(-0.9, 0.9)) * randf_range(8.0, 10.0))
	hitter = d
	_say("Broken up", land, Color("#ff6b5e"))
	_end("incomplete", los, why)

## The ball bounces away so you can see what happened to it.
func _loose_ball(v: Vector2) -> void:
	ball_vel = v
	hop = 1.0

## After the whistle everyone slows down instead of freezing.
func _wind_down(dt: float) -> void:
	after += dt
	wound += dt
	word_time = maxf(0, word_time - dt)
	for g in guys:
		# A man who picks it off runs a few steps the other way with it.
		var going := Vector2(0, -g.speed) if g == taker and not returning and wound < 1.7 else Vector2.ZERO
		g.vel = g.vel.move_toward(going, 14 * dt)
		g.pos += g.vel * dt
	_push_apart()
	if taker:
		ball = taker.pos + Vector2(0.35, 0)
	elif carrier:
		ball = carrier.pos + Vector2(0.35, 0)
	else:
		ball += ball_vel * dt
		ball_vel = ball_vel.move_toward(Vector2.ZERO, 7 * dt)
		hop = maxf(0, hop - dt * 0.8)

func _ball_rules(dt: float) -> void:
	if runner and not handed_off:
		var gap := runner.pos.distance_to(by_id.QB.pos)
		var leaving: bool = gap > HAND_REACH and (runner.pos - by_id.QB.pos).dot(runner.vel) > 0
		var ready := (gap < HAND_REACH and clock > 0.15) or (leaving and clock > 0.35) or clock > 1.3
		if rpo and human(by_id.QB):
			# Yours to decide. Once the back is out of reach, you have kept it.
			if leaving and gap > RPO_REACH:
				pull_ball()
				return
			ready = give and gap < RPO_REACH and clock > 0.15 and (gap < HAND_REACH or leaving)
		elif rpo:
			ready = clock > RPO_MESH
		if ready:
			handed_off = true
			carrier = runner
			carry_clock = 0
			pitch_from = by_id.QB.pos
			pitch_time = 0.1 + maxf(0, gap - 1.0) / PITCH_SPEED
			pitching = pitch_time
			_follow(carrier)
			for h in humans():
				if h.guy == carrier:
					h.stale = Vector2.ZERO   # a key you are already holding works right away
	ball = carrier.pos + Vector2(0.35, 0)
	if pitching > 0:
		pitching -= dt
		ball = pitch_from.lerp(ball, clampf(1 - pitching / pitch_time, 0, 1))
	if returning and carrier.pos.y <= 0:
		_end("int_td", 0, "Returned for a touchdown")
		return
	if carrier.pos.y >= 100 and not returning:
		_end("td", 100, "%s scores!" % Team.NAMES[carrier.kind])
		return
	if carrier.pos.x < 0 or carrier.pos.x > WIDTH:
		_end("int" if returning else "tackle", carrier.pos.y, "%s goes out of bounds" % Team.NAMES[carrier.kind])
		return
	_update_contact(dt)

## Every X touching the runner fills his meter. Tougher runners fill more slowly.
func _update_contact(dt: float) -> void:
	var tackler: Guy = null
	var loose := {"juke": 0.22, "truck": 0.6}.get(carrier.move, 1.0) as float   # hard to grab in the middle of a move
	for d in guys:
		if d.off == carrier.off:
			continue
		var gap := d.pos.distance_to(carrier.pos)
		var diving := d.burst > 0
		if d.blocked or d.stun > 0 or gap > (1.75 if diving else CONTACT_RANGE):
			d.touching = false
			continue
		if diving:
			carrier.contact += DIVE_HIT * 0.5 / carrier.toughness * loose
			d.burst = 0
			d.stun = 0.9  # he is on the ground either way
			tackler = d
			continue
		if not d.touching:
			d.touching = true
			var closing := (d.vel - carrier.vel).dot((carrier.pos - d.pos).normalized())
			carrier.contact += HIT * clampf(closing / 8.0, 0, 1.5) * 0.5 / carrier.toughness
		carrier.contact += d.power * dt / carrier.toughness * (1.6 if d.stick > 0 else loose)
		tackler = d
	carrier.grabbed = carrier.grabbed + dt if tackler else 0.0
	if tackler == null:
		carrier.contact = maxf(0, carrier.contact - RECOVER * dt)
	elif carrier.contact >= 1:
		carrier.contact = 1
		var sack: bool = carrier.id == "QB" and carrier.pos.y < los
		_end("int" if returning else "tackle", carrier.pos.y, ("%s sacked by %s" if sack else "%s tackled by %s") % [Team.NAMES[carrier.kind], Team.NAMES[tackler.kind].to_lower()])

func _end(kind: String, spot: float, text: String) -> void:
	state = DEAD
	play_over.emit(kind, spot, text)

func _nearest(list: Array, p: Vector2) -> Guy:
	var best: Guy = null
	for g in list:
		if best == null or g.pos.distance_squared_to(p) < best.pos.distance_squared_to(p):
			best = g
	return best

# ------------------------------------------------------------------ drawing

func to_screen(p: Vector2) -> Vector2:
	if flip:
		p = Vector2(WIDTH - p.x, 2 * cam - p.y)
	return Vector2(EDGE + p.x * PX, VIEW.y * 0.5 - (p.y - cam) * PX)

func to_field(screen: Vector2) -> Vector2:
	var p := Vector2((screen.x - EDGE) / PX, cam - (screen.y - VIEW.y * 0.5) / PX)
	return Vector2(WIDTH - p.x, 2 * cam - p.y) if flip else p

func _band(from: float, to: float, c: Color) -> void:
	draw_rect(Rect2(to_screen(Vector2(0, from)), Vector2.ZERO).expand(to_screen(Vector2(WIDTH, to))), c)

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	Turf.paint(self)
	if state == IDLE and not lines_only:
		return
	if kick == "":
		_line_across(los, Color("#8fb8d8"))
	if first_down < 100 and kick == "":
		_line_across(first_down, Color("#ffd166"))
	if state == IDLE:
		return
	if state == SET and kick == "":   # routes and jobs disappear at the snap
		_draw_assignments()
	if in_air:
		draw_arc(to_screen(land), 14, 0, TAU, 24, Color.WHITE, 2, true)
	elif can_throw() and user == carrier:
		var m := get_viewport().get_mouse_position()
		draw_arc(m, 14, 0, TAU, 24, Color.WHITE, 2, true)
		draw_circle(m, 2.5, Color.WHITE)
	for g in guys:
		if not (choosing and secret and g.id in Team.CATCHERS):   # no peeking at their formation
			_draw_guy(g)
	_draw_ball()
	if kick != "":
		KickView.paint(self)
	_draw_word()
	if state == LIVE or state == DEAD:
		_draw_contact_bar()

## Longer bar = tougher runner. Full = tackled.
func _draw_contact_bar() -> void:
	var g: Guy = carrier if carrier else target
	if g == null:
		return
	var wide := 70 + 200 * g.toughness
	var bar := Rect2((VIEW.x - wide) / 2, VIEW.y - 22, wide, 9)
	draw_rect(bar.grow(3), Color("#10201a"))
	draw_rect(bar, Color(1, 1, 1, 0.14))
	var fill := clampf(g.contact, 0, 1)
	var c := Color("#7be07b").lerp(Color("#ffd166"), minf(1, fill * 2)) if fill < 0.5 else Color("#ffd166").lerp(Color("#ff4b3e"), fill * 2 - 1)
	draw_rect(Rect2(bar.position, Vector2(wide * fill, bar.size.y)), c)
	draw_rect(bar, Color.WHITE, false, 1)

func _draw_word() -> void:
	if word_time <= 0:
		return
	if kick == "goal":
		KickView.verdict(self)
		return
	var s := to_screen(taker.pos if taker else (carrier.pos if word == "Caught" and carrier else word_at))
	var age := (1.0 if word == "Caught" else 1.8) - word_time
	var fade := clampf(word_time * 3, 0, 1)
	draw_arc(s, 16 + age * 60, 0, TAU, 36, Color(word_color, maxf(0, 0.9 - age * 1.8)), 5, true)
	if hitter and age < 0.5:   # his arm coming through the ball
		var from := to_screen(hitter.pos)
		var turn := (s - from).angle()
		draw_arc(from, 24, turn - 1.3 + age * 3, turn + 0.2 + age * 3, 14, Color(word_color, 1 - age * 2), 7, true)
	var px := 24
	var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(clampf(s.x - wide / 2, EDGE, VIEW.x - EDGE - wide), s.y - 34 - minf(age, 0.3) * 30)
	draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 9, Color(0.06, 0.12, 0.1, fade))
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(word_color, fade))

func _line_across(y: float, c: Color) -> void:
	draw_line(to_screen(Vector2(0, y)), to_screen(Vector2(WIDTH, y)), c, 2.5)

## Your routes. They stay up during the play until the ball is thrown or handed off.
func _draw_assignments() -> void:
	if not user_offense:
		_draw_jobs()
		return
	if state == LIVE and (in_air or handed_off or carrier != by_id.QB or carrier.pos.y > los):
		return
	for id in Team.CATCHERS:
		var g: Guy = by_id[id]
		var c := Color(Team.color_for(id), 0.5 if state == LIVE else 0.9)
		var line := PackedVector2Array([to_screen(g.start)])
		for p in g.route:
			line.append(to_screen(p))
		if line.size() > 1:
			route(self, line, c, 3, 9)
		if g == runner:
			draw_dashed_line(to_screen(by_id.QB.start), to_screen(g.start), Color(1, 1, 1, 0.6), 2.5, 7)

## What each X will do: red = rush, purple dashes = cover that man, blue = guard that spot.
## During the play you only see your own job, until you start moving.
func _draw_jobs() -> void:
	if (choosing and not previewing) or carrier == null or (state == LIVE and (user_moved or handed_off or carrier != by_id.QB)):
		return
	for g in guys:
		if g.off or (state == LIVE and g != user):
			continue
		var mine := g == user
		var wide := 3.5 if mine else 2.0
		var at := to_screen(g.pos)
		if g.job.begins_with("man:"):
			var man := at + Vector2(0, 4.5 * PX) if choosing and secret else to_screen(by_id[g.job.substr(4)].pos)
			draw_dashed_line(at, man, Color(Color("#c9a6ff"), 1.0 if mine else 0.55), wide, 8)
		elif g.job.begins_with("zone:"):
			var z := g.job.substr(5).split(",")
			var home := to_screen(Vector2(MID + float(z[0]), minf(los + float(z[1]), 106)))
			var c := Color(Color("#5cc8ff"), 1.0 if mine else 0.55)
			draw_line(at, at.move_toward(home, maxf(0, at.distance_to(home) - 44)), c, wide, true)
			draw_arc(home, 44, 0, TAU, 36, c, wide, true)
		else:
			var c := Color(Color("#ff6b5e"), 1.0 if mine else 0.55)
			route(self, PackedVector2Array([at, to_screen(Vector2(lerpf(g.pos.x, MID, 0.4), minf(g.pos.y, los) - 2.6))]), c, wide, 7)

## Draws a route at an even thickness, with rounded corners and an arrow at the end.
static func route(on: CanvasItem, points: PackedVector2Array, c: Color, wide: float, head: float) -> void:
	var line := PackedVector2Array([points[0]])
	for p in points:
		if p.distance_to(line[-1]) > 0.5:
			line.append(p)
	if line.size() < 2:
		return
	var path := PackedVector2Array([line[0]])
	for i in range(1, line.size() - 1):
		var a := line[i - 1]
		var b := line[i]
		var d := line[i + 1]
		var cut := minf(wide * 4.5, minf(a.distance_to(b), b.distance_to(d)) * 0.45)
		var from := b.move_toward(a, cut)
		var to := b.move_toward(d, cut)
		for k in 7:
			var t := k / 6.0
			path.append(from.lerp(b, t).lerp(b.lerp(to, t), t))
	path.append(line[-1])
	on.draw_polyline(path, c, wide, true)
	arrow(on, line[-2], line[-1], c, head)

static func arrow(on: CanvasItem, from: Vector2, to: Vector2, c: Color, big: float) -> void:
	if from.distance_to(to) < 0.1:
		return
	var d := (to - from).normalized() * big
	on.draw_colored_polygon([to + d, to - d * 0.4 + d.orthogonal() * 0.75, to - d * 0.4 - d.orthogonal() * 0.75], c)

func _draw_guy(g: Guy) -> void:
	var s := to_screen(g.pos)
	var circle := g.off != swapped
	var c := Color.WHITE if circle else Color("#ff8a7a")
	draw_set_transform(s + Vector2(3, 6), 0, Vector2(1, 0.7))   # shadow
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.22))
	draw_set_transform(Vector2.ZERO)
	if g == taker:
		c = Color("#ffd166")
		draw_circle(s, 20, Color(c, 0.3))
	if g.stun > 0:
		c.a = 0.4
	if g == user and (taker == null or returning) and not choosing:
		var at := to_screen(g.pos + ring_off)
		draw_circle(at, 19, Color(1, 0.82, 0.4, 0.28))
		draw_arc(at, 19, 0, TAU, 28, Color("#ffd166"), 3, true)
	if g.id == "R" and fair:   # hand in the air
		draw_line(s, s + Vector2(0, -26), Color.WHITE, 4, true)
	if g == carrier and (g.move != "" or show_move > 0):
		_draw_move(g, s)
	if circle:
		draw_circle(s, 10, Color("#1d4231"))
		if g.id in Team.CATCHERS:
			draw_circle(s, 6, Team.color_for(g.id))  # matches his route
		draw_arc(s, 10, 0, TAU, 24, c, 3.5, true)
	elif g.stun > 0:   # knocked down: tipped over and faded
		draw_line(s - Vector2(11, 0), s + Vector2(11, 0), c, 4.5, true)
		draw_line(s - Vector2(0, 6), s + Vector2(0, 6), c, 4.5, true)
	else:
		draw_line(s - Vector2(9, 9), s + Vector2(9, 9), c, 4.5, true)
		draw_line(s + Vector2(-9, 9), s + Vector2(9, -9), c, 4.5, true)

## A blur behind a juke, a shield in front of a truck.
func _draw_move(g: Guy, s: Vector2) -> void:
	for i in g.trail.size():
		draw_arc(to_screen(g.trail[i]), 10, 0, TAU, 20, Color(1, 1, 1, 0.08 + 0.05 * i), 3, true)
	if g.move == "truck":
		var ahead := (Vector2(g.move_dir.x, -g.move_dir.y) * (-1 if flip else 1)).angle()
		draw_arc(s, 26, ahead - 0.95, ahead + 0.95, 16, Color.WHITE, 7, true)

func _draw_ball() -> void:
	var s := to_screen(ball)
	var grow := 1.0
	if in_air:
		var t := air_time / air_total
		draw_circle(s, 4, Color(0, 0, 0, 0.35))
		var arc := sin(t * PI) * throw_from.distance_to(land)
		s.y -= arc * 1.6
		grow += arc * 0.025
	elif kick != "" and stage == FLIGHT:
		var t := clampf((clock - kick_time) / hang, 0, 1)
		draw_circle(s, 5, Color(0, 0, 0, 0.4))
		if kick != "goal":
			var spot := to_screen(land)
			draw_circle(spot, 17, Color(1, 0.82, 0.4, 0.14))
			draw_arc(spot, 17, 0, TAU, 30, Color("#ffd166"), 2.5, true)
			draw_arc(spot, 17 + (1 - t) * 46, 0, TAU, 40, Color(1, 1, 1, 0.25 + 0.55 * t), 2, true)   # closes in as it comes down
		for i in range(1, 6):   # a streak behind it
			var b := maxf(0, t - i * 0.018)
			var p := to_screen(_flight(b)) - Vector2(0, sin(b * PI) * (60 if kick == "goal" else 110))
			draw_circle(p, 5.0 - i * 0.7, Color(1, 0.9, 0.75, 0.32 - i * 0.05))
		var up := sin(t * PI)
		s.y -= up * (60 if kick == "goal" else 110)
		grow += up * (1.0 if kick == "goal" else 1.6)
	elif state == DEAD and hop > 0:
		# Two or three bounces, each lower than the last.
		draw_circle(s, 4, Color(0, 0, 0, 0.35))
		var up := absf(cos((1 - hop) * PI * 2.5)) * hop
		s.y -= up * 26
		grow += up * 0.35
	football(self, s, grow, hop * 14 if state == DEAD else 0.0)

## The ball, the same everywhere it is shown.
static func football(on: CanvasItem, at: Vector2, grow: float, turn := 0.0) -> void:
	on.draw_set_transform(at, -0.6 + turn, Vector2(1.5, 1) * grow)
	on.draw_circle(Vector2.ZERO, 5, Color("#c9753d"))
	on.draw_line(Vector2(-2.5, 0), Vector2(2.5, 0), Color.WHITE, 1.2)
	on.draw_set_transform(Vector2.ZERO)

# ------------------------------------------------------------------ kicks
# Punts and kickoffs are seen from the returner's side: he runs up, the ball comes down.
# When you kick, the drawing is turned around so your kick still goes up the screen.

## line: for a field goal, the line of scrimmage. For a punt or kickoff, the kicking team's own yard line.
func setup_kick(what: String, line: float, yours: bool, returners: Team = null, plan := {}, kicker: Team = null) -> void:
	_reset()
	kick_reach = kicker.kick_reach() if kicker else 60.0
	kick_leg = kicker.kick_leg(what) if kicker else 1.0
	kick_miss = kicker.kick_miss() if kicker else 65.0
	kick_skill = kicker.points("K", "aim") / 5.0 if kicker else 0.4
	loft = plan.get("loft", 6.0)
	clean = plan.get("clean", randf() < 0.4)
	sure = plan.get("good", false)
	_start_float()
	strike_time = 0
	kick = what
	stage = WAIT
	user_kicks = yours
	meter = 1 if yours and not auto else 0
	meter_time = 0
	aim = plan.get("aim", 0.0)
	power = plan.get("power", 0.0)
	fair = false
	leave_it = false
	still = 0
	post_glow = 0
	known = 0
	carrier = null
	for h in humans():
		h.follow = false
	if what == "goal":
		_line_up_goal(line)
	else:
		flip = yours
		swapped = what == "punt"
		user_offense = not yours
		if what == "punt":
			_line_up_punt(100 - line)
		else:
			_line_up_kickoff(100 - line)
		var r: Guy = by_id.R
		if returners:
			# The fastest flex man returns kicks.
			var best := "S1"
			for id in Team.CATCHERS:
				if returners.speed(id) > returners.speed(best):
					best = id
			r.speed = returners.speed(best) + 0.5
			r.toughness = returners.toughness(best)
			r.power_points = returners.points(best, "strength")
			r.quick_points = returners.points(best, "speed")
	ball = by_id.C.pos if by_id.has("C") else kick_spot
	state = SET
	cam = _cam_goal()
	cam_speed = 0
	for h in humans():
		h.guy = null
		var kicks: bool = yours == (h == me)
		if auto:
			continue
		if what != "goal":
			h.guy = by_id.X6 if kicks else by_id.R
		elif not kicks:
			h.guy = by_id.E9
			h.guy.speed = 8.2   # your man off the edge has a small chance to get there

func _special(id: String, kind: String, off: bool, p: Vector2, speed: float) -> Guy:
	var g := _make(id, kind, off, p.clamp(Vector2(1, -9), Vector2(WIDTH - 1, 109)), speed)
	g.hold = (1.9 if kick == "kickoff" else 2.6) * SPECIAL_HOLD
	g.power = 1.05
	return g

func _line_up_goal(line: float) -> void:
	los = line
	kick_spot = Vector2(MID, line - 7)
	kick_time = 1.25 if user_kicks or them else randf_range(1.12, 1.36)
	for i in 9:
		var x := MID + (i - 4) * 1.6
		var o := _special("C" if i == 4 else "G%d" % (i + 1), "OL", true, Vector2(x, line - 1.0), 5.0)
		o.hold = 0.9
		_special("E%d" % (i + 1), "DL", false, Vector2(x + (i - 4) * 0.28, line + 1.0), 6.6 if i in [0, 8] else 5.5)
	_special("H", "QB", true, kick_spot + Vector2(0.7, 0.3), 5)
	_special("K", "WR", true, kick_spot + Vector2(-2.4, -3.2), 6)
	_special("E10", "SF", false, Vector2(MID - 5, minf(line + 8, 106)), 7)
	_special("E11", "SF", false, Vector2(MID + 5, minf(line + 8, 106)), 7)

func _line_up_punt(line: float) -> void:
	los = line
	kick_spot = Vector2(MID, minf(line + 13, 108))
	kick_time = 1.7
	var deep := clampf(kick_spot.y - 44, 6, 99)
	for i in 7:
		var x := MID + (i - 3) * 1.9
		_special("C" if i == 3 else "X%d" % (i + 2), "LB", false, Vector2(x, line + 1.0), randf_range(6.9, 7.6))
		_special("B%d" % (i + 1), "TE", true, Vector2(x, line - 1.0), 6.9)
	_special("X1", "CB", false, Vector2(6, line + 1), 8.0)
	_special("X9", "CB", false, Vector2(WIDTH - 6, line + 1), 8.0)
	_special("X10", "LB", false, Vector2(MID + 2.4, line + 6), 7.0)
	_special("K", "SF", false, Vector2(MID, kick_spot.y + 1), 6.0)
	_special("B8", "WR", true, Vector2(6, line - 1.6), 7.6)
	_special("B9", "WR", true, Vector2(WIDTH - 6, line - 1.6), 7.6)
	_special("B10", "RB", true, Vector2(MID - 3, deep + 12), 7.2)
	_special("R", "WR", true, Vector2(MID, deep), 7.8)
	by_id.X6 = by_id.X10   # the man you start with after a punt

func _line_up_kickoff(line: float) -> void:
	los = line
	kick_spot = Vector2(MID, line)
	kick_time = 1.0
	for i in 10:
		var x := 4.0 + (i + (1 if i > 4 else 0)) * 4.53
		_special("X%d" % (i + 1), "SF", false, Vector2(x, line + 1.2), randf_range(7.1, 7.9))
	_special("K", "SF", false, kick_spot + Vector2(-1.5, 6), 6.8)
	for i in 5:
		_special("B%d" % (i + 1), "TE", true, Vector2(9 + i * 8.8, line - 13), 7.0)
	for i in 3:
		_special("B%d" % (i + 6), "TE", true, Vector2(15 + i * 11.6, line - 27), 7.2)
	for i in 2:
		_special("B%d" % (i + 9), "RB", true, Vector2(20 + i * 13.3, line - 42), 7.4)
	_special("R", "WR", true, Vector2(MID, maxf(3, line - 63)), 7.8)

## Space or a click: lock the aim and start the power, then stop the power to kick.
func press_meter() -> void:
	match meter:
		1:
			meter = 2
			meter_time = 0
		2:
			_swing()

func _start_float() -> void:
	float_at = Vector2(randf_range(-0.9, 0.9), randf_range(-0.9, 0.9))
	float_vel = Vector2.ZERO
	float_lead = float_at
	float_wait = 0

## The target wanders by itself until you press. It keeps picking a new random place to go at random
## moments and bends toward it, so it never repeats and never jerks.
func _float_target(dt: float) -> void:
	float_wait -= dt
	if float_wait <= 0:
		float_wait = randf_range(0.3, 0.85)
		float_pull = randf_range(FLOAT.pull[0], FLOAT.pull[1]) * lerpf(FLOAT.speed[0], FLOAT.speed[1], kick_skill)
		for again in 8:
			float_goal = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 1.3   # often out near an edge
			if float_goal.distance_to(float_lead) > 0.8:
				break
		float_goal = float_goal.clampf(-1, 1)
	var pull := float_pull * (GOAL_DRIFT if kick == "goal" else 1.0)
	float_lead = float_lead.lerp(float_goal, 1 - exp(-pull * 0.8 * dt))
	float_vel += ((float_lead - float_at) * pull * pull - float_vel * 1.8 * pull) * dt
	float_at = (float_at + float_vel * dt).clampf(-1, 1)
	var side := float_at.x
	var rise := float_at.y
	if kick == "goal":
		aim = lerpf(FLOAT.wide[0], FLOAT.wide[1], kick_skill) * side / AIM.goal
		var top := KickView.highest(110 - kick_spot.y)
		loft = (top + 0.6) / 2 + (top - 0.6) / 2 * lerpf(FLOAT.tall[0], FLOAT.tall[1], kick_skill) * rise
		return
	# Somewhere on the field he can reach.
	var near := (36.0 if kick == "punt" else 52.0) * kick_leg
	var deep := minf(kick_yards(0.95), kick_spot.y + (3.0 if kick == "punt" else 6.0))
	var ahead := lerpf(minf(near, deep - 8), deep, rise * 0.5 + 0.5)
	var across := side * SPREAD
	aim = rad_to_deg(atan2(across, ahead)) / AIM[kick]
	mark_far = Vector2(across, ahead).length()

## The power that sends a punt or kickoff exactly as far as the target.
func power_for(far: float) -> float:
	var full := far / kick_leg / (1 + wind.y * WIND_CARRY)
	return clampf((full - 26) / 34 if kick == "punt" else (full - 13.5) / 63.5, 0, 1)

## Power is set, so away it goes. Too hard and it hooks one way or the other.
func _swing() -> void:
	meter = 0
	strike_time = 1.0
	clean = kick != "goal" and absf(power - power_for(mark_far)) <= CLEAN
	if power > TOO_HARD:
		var side := 1.0 if randf() < 0.5 else -1.0
		aim += side * randf_range(0.4, 1.0) * (power - TOO_HARD) / (1 - TOO_HARD) * kick_miss * 0.08 / AIM[kick]
	kicked.emit()

func _run_meter(dt: float) -> void:
	meter_time += dt
	match meter:
		1:
			_float_target(dt)
		2:
			power = minf(1, meter_time / POWER_TIME)
			if power >= 1:
				_swing()

## Share of full power a field goal needs from here to clear the crossbar.
func power_needed() -> float:
	return (110 - kick_spot.y + CROSSBAR / DROP) / kick_yards(1.0)

## How a computer kick goes. good only matters for field goals.
static func computer_plan(what: String, good := true, distance := 40.0, short := false) -> Dictionary:
	match what:
		"goal":
			var edge := rad_to_deg(atan(POST / distance)) / AIM.goal   # aim that just hits a post
			var side := 1.0 if randf() < 0.5 else -1.0
			return {"aim": side * edge * (randf_range(0, 0.75) if good else randf_range(1.25, 1.9)), "power": 1.0, "loft": randf_range(4.5, 7.5), "good": good}
		"punt":
			# distance is from the punter to the goal line. It tries to drop short ones near the 10.
			return {"aim": randfn(0, 0.28), "power": clampf(minf(randf_range(0.5, 0.95), (distance - 9 + randfn(0, 4) - 26) / 34.0), 0, 1)}
	return {"aim": randf_range(-0.6, 0.6), "power": 0.0 if short else randf_range(0.64, 0.92)}

## The angle of the kick, as the kicker sees it on his screen.
func kick_bend() -> float:
	return aim * deg_to_rad(AIM[kick])

func kick_yards(p: float) -> float:
	var help := 1 + wind.y * WIND_CARRY   # a wind behind you carries it
	match kick:
		"goal":
			return kick_reach * p * help
		"punt":
			return (26 + 34 * p) * kick_leg * help
	return (13.5 + 63.5 * p) * kick_leg * help

## Where a kick is after going this many yards. The wind pushes it more and more.
func _flown(yards: float) -> Vector2:
	var push := wind.x * WIND_PUSH * pow(maxf(yards, 0) / 45.0, 1.6)
	return _down_at(yards, kick_dir) + Vector2(push if kick == "goal" else -push, 0)

func _flight(t: float) -> Vector2:
	return _flown(kick_far * clampf(t, 0, 1))

func _down_at(far: float, bend: float) -> Vector2:
	return kick_spot + (Vector2(0, 1 if kick == "goal" else -1) * far).rotated(-bend)

## Where a kick with this much power comes down.
func landing(p: float) -> Vector2:
	return _down_at(kick_yards(p), kick_bend())

## The power at which a punt or kickoff reaches the end zone.
func power_to_end_zone() -> float:
	return power_for(kick_spot.y / cos(kick_bend()))

func _launch() -> void:
	stage = FLIGHT
	var bend := kick_bend()
	var far := kick_yards(power)
	if kick == "goal":
		for d in guys:
			if not d.off and d.stun <= 0 and d.pos.distance_to(kick_spot + Vector2(0, 0.8)) < (1.9 if d.burst > 0 else 1.25):
				hitter = d
				hop = 1
				ball_vel = Vector2(randf_range(-4, 4), -6)
				_say("Blocked", d.pos, Color("#ff6b5e"))
				_end("miss", los, "Blocked")
				return
		var posts := 110 - kick_spot.y
		if sure:
			far = maxf(far, posts + 9)
		# As high as you aimed, unless it is already dropping by the time it gets there.
		cross = minf(loft, (far * cos(bend) - posts) * DROP)
		hang = maxf(0.6, far / 24.0)
	elif kick == "punt":
		hang = 2.3 + far / 34.0 + (kick_leg - 1) * 1.5 + (0.5 if clean else 0.0)
	else:
		hang = 1.0 + far / 24.0 + (kick_leg - 1) * 1.5 + (0.3 if clean else 0.0)
	kick_dir = bend
	kick_far = far
	land = _flight(1)
	leave_it = kick == "punt" and land.y < 8
	if kick == "kickoff" and far < 30:
		_give_receiver(_nearest(guys.filter(func(g): return g.off), land))

func _think_kick(g: Guy) -> Vector2:
	if kick == "goal":
		if g.id == "K":
			return kick_spot + Vector2(-0.6, -0.5) if clock > 0.45 else g.start
		if g.off:
			if g.id == "H":
				return g.start
			var man := _nearest(guys.filter(func(d): return not d.off and d.stun <= 0), g.pos)
			return g.start + (man.pos + Vector2(0, -0.7) - g.start).limit_length(1.1)
		if g.id in ["E10", "E11"]:
			return g.start
		return kick_spot + Vector2(0, 0.8) if stage == WAIT else g.pos
	if stage == RETURN:
		return _cut_off(g)
	if not g.off:
		if g.id == "K":
			return kick_spot + Vector2(0, 0.4) if stage == WAIT and (kick == "punt" or clock > 0.1) else Vector2(MID, kick_spot.y - 14)
		if stage == LOOSE:
			return ball
		if stage == WAIT:
			if kick == "kickoff":
				return Vector2(g.start.x, minf(g.start.y, g.start.y - (clock - 0.75) * 9)) if clock > 0.75 else g.start
			return Vector2(g.start.x, 0) if g.id in ["X1", "X9"] and clock > 0.35 else g.start
		# Down the field in lanes, closing on the ball.
		var near := clampf(1 - (g.pos.y - land.y) / 35.0, 0, 1)
		var spot := Vector2(lerpf(g.start.x, land.x, 0.35 + 0.5 * near), maxf(land.y, 1) + 2.0)
		return spot
	if stage == LOOSE:
		var closest := _nearest(guys.filter(func(o): return o.off), ball)
		if g == closest and (kick == "kickoff" and not leave_it):
			return ball
	if g.id == "R":
		if stage == WAIT:
			return g.start
		if leave_it:
			return land + Vector2(5 if land.x < MID else -5, 4)
		return land
	var short := kick == "kickoff" and stage != WAIT and land.y > 25
	if short and g.pos.distance_to(land) < 16:
		return land
	if stage == WAIT:
		if kick == "punt" and clock > 0.35 and g.id in ["B8", "B9"]:
			return by_id["X1" if g.id == "B8" else "X9"].pos + Vector2(0, -0.8)
		return g.start
	# Get back in front of the returner and pick someone up.
	var foe: Guy = null
	var low := 5.0
	for d in guys:
		if d.off or d.blocked or d.stun > 0:
			continue
		var gap := d.pos.distance_to(g.pos)
		if gap < low and d.pos.y > g.pos.y - 2:
			low = gap
			foe = d
	if foe:
		return foe.pos + Vector2(0, -0.6)
	var n := int(g.id.substr(1))
	return Vector2(lerpf(g.start.x, land.x, 0.55), maxf(land.y, 2) + 9 + (n % 4) * 4)

func _kick_ball(dt: float) -> void:
	var r: Guy = by_id.get("R")
	if stage == WAIT:
		if kick != "kickoff":
			var from: Vector2 = by_id.C.start
			ball = from.lerp(kick_spot, clampf(clock / (0.35 if kick == "goal" else 0.7), 0, 1))
		if clock >= kick_time:
			_launch()
		return
	if stage == FLIGHT:
		var t := (clock - kick_time) / hang
		ball = _flight(t)
		if kick == "goal":
			_judge_goal(t)
			return
		if ball.x < 0 or ball.x > WIDTH:
			ball_vel = (land - kick_spot).normalized() * 6
			hop = 0.6
			_end("out", ball.y, "Out of bounds")
			return
		if kick == "punt" and human(r) == null and not fair and hang * (1 - t) < 0.9 and not leave_it:
			fair = guys.any(func(d): return not d.off and not d.blocked and d.pos.distance_to(land) < 10)
		if t < 1:
			return
		if land.y <= 0:
			ball_vel = (land - kick_spot).normalized() * 7
			hop = 0.8
			_end("touchback", 0, "Touchback")
			return
		var catcher := _nearest(guys.filter(func(o): return o.off), land)
		var steering := steered(catcher)
		var squib := kick == "kickoff" and kick_spot.distance_to(land) < 17   # an onside kick has to bounce
		if catcher.pos.distance_to(land) < 2.2 and not squib and (not leave_it or steering):
			_field_it(catcher)
			return
		stage = LOOSE
		roll = (land - kick_spot).normalized().rotated(randf_range(-0.5, 0.5)) * randf_range(5, 11)
		if kick == "kickoff" and land.y > 40:
			roll *= 0.4
		return
	# Bouncing along the ground.
	ball += roll * dt
	roll = roll.move_toward(Vector2.ZERO, 5 * dt)
	if ball.y <= 0:
		_end("touchback", 0, "Touchback")
	elif ball.x < 0 or ball.x > WIDTH:
		_end("out", ball.y, "Out of bounds")
	else:
		var first := _nearest(guys.filter(func(g): return g.stun <= 0), ball)
		if first.pos.distance_to(ball) < 1.1:
			if not first.off:
				if kick == "punt":   # it stops at his feet
					ball_vel = Vector2.ZERO
					hop = 0
					_end("downed", ball.y, "Downed")
				elif kick_spot.y - ball.y >= 9:
					taker = null
					_end("recovered", ball.y, "Kicking team recovers")
				return
			if kick == "kickoff" and kick_spot.y - ball.y < 17 and randf() < 0.3:
				roll = Vector2(randf_range(-5, 5), randf_range(-3, 5))   # off his hands
				ball += roll * 0.25
				first.stun = 0.5
				return
			if kick == "kickoff" or steered(first):
				_field_it(first)
				return
		still = still + dt if roll == Vector2.ZERO else 0.0
		if still > 4 and kick == "punt":   # nobody came for it
			ball_vel = Vector2.ZERO
			_end("downed", ball.y, "Downed")

## Whoever is receiving the kick now controls g.
func _give_receiver(g: Guy) -> void:
	for h in humans():
		if h.offense and h.guy and h.guy != g:
			hand = h
			_give_control(g)
	hand = me

func _field_it(g: Guy) -> void:
	carrier = g
	ball = g.pos
	if fair and g.id == "R":
		_end("fair", g.pos.y, "Fair catch")
		return
	stage = RETURN
	handed_off = true
	carry_clock = 0
	los = -50
	_give_receiver(g)

## Good means between the posts and over the crossbar, just as it looks in the window.
func _judge_goal(t: float) -> void:
	if ball.y < 110 and t < 1:
		return
	var there := ball.y >= 110
	var off_line := ball.x - MID
	var inside := absf(off_line) < POST
	var over := cross > CROSSBAR
	var good := there and inside and over
	var call := "Good"
	if not there or cross <= 0:
		call = "Short"
	elif not inside:
		call = "Wide left" if off_line < 0 else "Wide right"
	elif not over:
		call = "Too low"
	# Off an upright or the crossbar, it can bounce either way.
	doink = there and cross > 0 and ((over and absf(absf(off_line) - POST) < 0.2) or (absf(off_line) < POST and absf(cross - CROSSBAR) < 0.15))
	if doink:
		good = randf() < 0.5
		call = "In off the post" if good else "Off the post"
	ball_vel = (land - kick_spot).normalized() * (12 if good or over else 6)
	if not over:
		hop = 0.6
	post_glow = 1.0 if there else 0.0
	_say(call, Vector2(MID, 103), Color("#7be07b" if good else "#ff6b5e"))
	slow = 0
	_end("good" if good else "miss", los, call)

# ------------------------------------------------------------------ online
# The host runs every play. It describes the lineup once, then sends a picture of the field
# many times a second. The guest moves everyone smoothly between pictures.

const STATE := ["state", "kick", "stage", "los", "first_down", "clock", "ball", "in_air", "air_time", "air_total",
	"throw_from", "land", "handed_off", "rpo", "motion", "returning", "jet", "scheme", "word", "word_at", "word_time", "word_color",
	"hop", "post_glow", "kick_spot", "kick_time", "hang", "fair", "pitching", "show_move", "choosing", "kick_reach", "kick_leg", "kick_miss", "wind", "kick_dir", "kick_far", "cross", "kick_skill", "doink", "after"]

var now_time := 0.0         ## this computer's own running clock
var ball_seen := Vector2.ZERO
var picture_time := 0.0     ## the host's clock when the last picture was taken
var ahead_by := INF         ## the host's clock minus ours, going by the fastest pictures
var clock_seen := 0.0
var air_seen := 0.0
var echo := -1.0            ## host: the guest's clock when he sent his last key press, and when it got here
var echo_at := 0.0
var steer_ok := false       ## guest: whether his player goes where he steers right now
var steer_moved := false
var guessing := false       ## guest: his player moves right away, without waiting to hear from the host
var guess_vel := Vector2.ZERO
var guess_idle := 0.0
var guess_off := Vector2.ZERO    ## how far off we were
var guess_path := []        ## where we had him, and when, to check against the host

func _id_of(g: Guy) -> String:
	return g.id if g else ""

## Everything the guest needs to draw the lineup. Routes go only to the offense, and jobs only to the defense.
func describe() -> Dictionary:
	var list := []
	for g in guys:
		var plan = g.route if them.offense else g.job
		list.append([g.id, g.kind, g.off, g.pos, g.speed, g.toughness, plan if g.off == them.offense else null])
	return {"guys": list, "offense": them.offense, "swapped": swapped, "kicks": kick != "" and not user_kicks, "runner": _id_of(runner), "now": picture()}

func show_lineup(d: Dictionary) -> void:
	_reset()
	guessing = false
	picture_time = 0
	mirror = true
	kick = d.now.s[1]
	user_offense = d.offense
	swapped = d.swapped
	user_kicks = d.kicks
	flip = d.kicks and kick != "goal"
	for a in d.guys:
		var g := _make(a[0], a[1], a[2], a[3], a[4])
		g.seen = g.pos
		g.toughness = a[5]
		if a[6] is Array:
			g.route = a[6]
		elif a[6] is String:
			g.job = a[6]
	runner = by_id.get(d.runner)
	meter = 1 if d.kicks else 0
	meter_time = 0
	_start_float()
	aim = 0
	power = 0
	strike_time = 0
	show_picture(d.now)
	for g in guys:
		g.pos = g.seen
	if kick != "":
		cam = _cam_goal()
		cam_speed = 0

func picture() -> Dictionary:
	var spots := PackedFloat32Array()
	for g in guys:
		spots.append_array([g.pos.x, g.pos.y, g.stun])
	var list := []
	for name in STATE:
		list.append(get(name))
	return {"s": list, "p": spots, "who": [_id_of(carrier), _id_of(target), _id_of(taker), _id_of(hitter), _id_of(them.guy if them else null)],
		"run": [carrier.contact, carrier.toughness, carrier.move, carrier.move_dir] if carrier else [],
		"t": now_time, "e": echo + now_time - echo_at if echo >= 0 else -1.0, "you": _steering()}

## Host: what the guest needs to move his own player without waiting.
func _steering() -> Array:
	var g: Guy = them.guy if them else null
	if g == null or state != LIVE or motion or g.stun > 0 or g.move != "" or them.stale != Vector2.ZERO:
		return [false, false, 0.0, 0.0]
	if (in_air and g == target and them.follow) or (runner and not handed_off and not rpo):
		return [false, false, 0.0, 0.0]
	return [true, them.moved, g.top, g.grip]

func show_picture(d: Dictionary) -> void:
	if not mirror or d.p.size() != guys.size() * 3:
		return   # from before the lineup changed
	var old_word := word
	for i in STATE.size():
		set(STATE[i], d.s[i])
	if word != old_word and word != "":
		slow = 0.0
	var gap := clampf(d.t - picture_time, 0.015, 0.25) if picture_time > 0 else 0.2
	var first := picture_time == 0
	for i in guys.size():
		var g := guys[i]
		var spot := Vector2(d.p[i * 3], d.p[i * 3 + 1])
		g.seen_vel = (spot - g.seen) / gap if spot.distance_to(g.seen) < 3 and not first else Vector2.ZERO
		g.seen = spot
		g.stun = d.p[i * 3 + 2]
	picture_time = d.t
	# Pictures that got held up on the way don't count: we go by the ones that came straight through.
	var gone: float = d.t - now_time
	if ahead_by == INF or gone > ahead_by or absf(gone - ahead_by) > 0.6:
		ahead_by = gone
	else:
		ahead_by += (gone - ahead_by) * 0.01
	clock_seen = clock
	air_seen = air_time
	ball_seen = ball
	carrier = by_id.get(d.who[0])
	target = by_id.get(d.who[1])
	taker = by_id.get(d.who[2])
	hitter = by_id.get(d.who[3])
	var mine: Guy = by_id.get(d.who[4])
	if mine != me.guy:
		if mine and me.guy and guys.has(me.guy):
			me.ring += me.guy.pos - mine.pos
		me.guy = mine
		me.stale = me.raw   # keys still held from the last player don't count
		guessing = false
	steer_ok = d.you[0]
	steer_moved = d.you[1]
	if mine and steer_ok:
		mine.top = d.you[2]
		mine.grip = d.you[3]
	if guessing:
		_check_guess(mine.seen, d.e)
	if carrier and d.run:
		carrier.contact = d.run[0]
		carrier.toughness = d.run[1]
		if carrier.move == "" and d.run[2] != "":
			carrier.trail.clear()
		carrier.move = d.run[2]
		carrier.move_dir = d.run[3]

## The host has our player here, going by what we had pressed at the time. We slide over by the difference, a little at a time.
func _check_guess(real: Vector2, when: float) -> void:
	if guess_path.is_empty() or when < guess_path[0][0]:
		return
	var had: Vector2 = guess_path[-1][1]
	for i in range(1, guess_path.size()):
		if guess_path[i][0] >= when:
			var a: Array = guess_path[i - 1]
			var b: Array = guess_path[i]
			had = a[1].lerp(b[1], clampf((when - a[0]) / maxf(b[0] - a[0], 0.001), 0, 1))
			break
	var off := real - had
	guess_off = off
	if off.length() > 2.5:
		_nudge(off)

func _nudge(by: Vector2) -> void:
	guess_off -= by
	me.guy.pos += by
	for p in guess_path:
		p[1] += by

## Guest: his own player goes the moment he presses a key.
func _guess(dt: float) -> void:
	var g := me.guy
	if me.stale != Vector2.ZERO and me.raw.distance_to(me.stale) >= 0.1:
		me.stale = Vector2.ZERO
	var dir := me.raw if me.stale == Vector2.ZERO else Vector2.ZERO
	guess_idle = 0.0 if dir != Vector2.ZERO else guess_idle + dt
	if g == null or state != LIVE or not steer_ok or (guess_idle > 0.4 and not steer_moved):
		guessing = false
		return
	if not guessing:
		if dir == Vector2.ZERO:
			return
		guessing = true
		guess_vel = g.seen_vel
		guess_path = []
		guess_off = Vector2.ZERO
	guess_vel = guess_vel.move_toward(dir.limit_length(1.0) * g.top, g.grip * dt)
	g.pos += guess_vel * dt
	_nudge(guess_off * (1 - exp(-7 * dt)))
	guess_path.append([now_time, g.pos])
	while guess_path.size() > 90:
		guess_path.pop_front()

## Between pictures: keep everyone going the way he was going.
func _follow_host(dt: float) -> void:
	var ahead := clampf(now_time + ahead_by - picture_time, 0, 0.2)
	_guess(dt)
	for g in guys:
		if guessing and g == me.guy:
			continue
		var goal := g.seen + g.seen_vel * ahead
		g.pos = goal if g.pos.distance_to(goal) > 5 else g.pos.lerp(goal, 1 - exp(-(22.0 if g != me.guy else 12.0) * dt))
	word_time = maxf(0, word_time - dt)
	if state != LIVE:
		if state == DEAD and carrier == null and taker == null:
			ball = ball_seen
		elif carrier:
			ball = carrier.pos + Vector2(0.35, 0)
		return
	if carrier and carrier.move != "":
		if carrier.trail.is_empty() or carrier.trail[-1].distance_to(carrier.pos) > 0.35:
			carrier.trail.append(carrier.pos)
			if carrier.trail.size() > 6:
				carrier.trail.pop_front()
	clock = clock_seen + ahead
	if in_air:
		air_time = air_seen + ahead
		ball = throw_from.lerp(land, minf(1, air_time / air_total))
	elif kick != "" and stage == FLIGHT:
		ball = _flight((clock - kick_time) / hang)
	elif carrier and pitching <= 0:
		ball = carrier.pos + Vector2(0.35, 0)
	else:
		ball = ball_seen
