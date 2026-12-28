class_name Game
## Score, clock and rules for a full game. Side 0 is you, side 1 is the computer.
## The team with the ball always goes up the field, so los counts from its own goal line.

const PLAY_CLOCK := 40.0   ## seconds to snap the ball, counted from the end of the last play
const SHORT_CLOCK := 25.0  ## the same after a timeout, a score, a change of possession, a penalty or a new quarter
const READY := 6.0         ## seconds to bring the ball back after a runner goes out of bounds
const KNEEL_TIME := 32.0   ## clock used by a kneel when nobody stops it. The rest of the 40 runs as usual
const LATE := 300.0        ## in the last five minutes, out of bounds stops the clock until the snap
const WARNING := 120.0     ## the clock stops once with this much left in each half

const START := 25.0        ## where a drive starts after a score

enum { PLAY, HALFTIME, OVER }

var names := ["You", "Computer"]
var phase := PLAY
var score := [0, 0]
var quarter := 1
var length := 180.0        ## seconds in a quarter
var clock := 180.0
var ticking := false       ## the clock is running
var play_clock := SHORT_CLOCK
var timeouts := [3, 3]
var warned := false
var notice := ""           ## something to announce before the next play
var live := false
var opener := 0            ## who had the ball first
var side := 0              ## who has it now
var down := 1
var los := START
var sticks := START + 10
var converting := false    ## a touchdown was just scored
var overtime := false
var kickoff := false       ## the next thing to happen is a kickoff to the team in side
var kick_line := 35.0      ## the kicking team's own yard line for it
var had := [false, false]  ## overtime: who has had a chance with the ball
var first_in_ot := 0       ## overtime: who received the first kickoff
var restart := 0.0         ## the clock starts again after this many seconds, after out of bounds
var called := [false, false]   ## a team gets only one timeout between plays

func _init(quarter_length := 180.0) -> void:
	length = quarter_length
	clock = length
	opener = randi() % 2
	side = opener
	_start(START)
	kickoff = true

func _start(y: float) -> void:
	down = 1
	los = clampf(y, 1, 99)
	sticks = minf(los + 10, 100)
	play_clock = SHORT_CLOCK

## 1 to 4. Overtime periods are timed like the quarters of a new game.
func part() -> int:
	return (quarter - 1) % 4 + 1

## When a runner going out of bounds stops the clock until the next snap.
func late() -> bool:
	return (part() == 2 and clock <= WARNING) or (part() == 4 and clock <= LATE)

func behind() -> int:
	return score[1 - side] - score[side]

func snap() -> void:
	live = true
	restart = 0
	called = [false, false]
	ticking = not converting

## Runs the game clock.
func tick(dt: float) -> void:
	if converting:
		return
	if restart > 0:
		restart -= dt
		if restart <= 0:
			ticking = true
	if ticking:
		_burn(dt)

## Takes time off, but never past the two-minute warning unless a play is on.
func _burn(seconds: float) -> void:
	var before := clock
	clock = maxf(0, clock - seconds)
	if part() in [2, 4] and before > WARNING and clock <= WARNING and not warned:
		warned = true
		notice = "Two-minute warning"
		if not live:
			clock = WARNING
			ticking = false
			restart = 0
			play_clock = SHORT_CLOCK

func expired() -> bool:
	return clock <= 0 and phase == PLAY and not converting

func timeout(who: int) -> void:
	timeouts[who] -= 1
	called[who] = true
	ticking = false
	restart = 0
	play_clock = SHORT_CLOCK

func delay_of_game() -> String:
	los = maxf(los - 5, los / 2)
	play_clock = SHORT_CLOCK
	if late():   # otherwise the clock carries on as if nothing happened
		ticking = false
	return "Delay of game, -5"

## Throws the ball down to stop the clock. Costs a down.
func spike() -> String:
	# With under three seconds left there is no time to spike it.
	clock = 0.0 if clock < 3 else clock - 1
	ticking = false
	down += 1
	play_clock = PLAY_CLOCK
	return _check_clock("Spike")

## Takes a knee. The clock keeps running unless the other team has a timeout to use.
func kneel() -> String:
	var words := "Kneel"
	los = maxf(1, los - 1)
	down += 1
	play_clock = PLAY_CLOCK
	if timeouts[1 - side] > 0:
		_burn(2)
		timeouts[1 - side] -= 1
		ticking = false
		play_clock = SHORT_CLOCK
		words += "\nTimeout, %s" % names[1 - side]
	else:
		_burn(2 + KNEEL_TIME)
		if notice == "":
			ticking = true
			play_clock = PLAY_CLOCK - KNEEL_TIME
	if down > 4:
		return _next_team(100 - los, words)
	return _check_clock(words)

## Takes in how a play ended and returns what to show.
func play(kind: String, spot: float, text: String) -> String:
	if converting:
		converting = false
		live = false
		var good := kind == "td"
		if good:
			score[side] += 2
		if kind == "int_td":   # the defense can run it back for two
			score[1 - side] += 2
			return _kick_to("Returned for two")
		return _kick_to("Two points!" if good else "No good")
	live = false
	play_clock = PLAY_CLOCK
	var outside := text.contains("out of bounds")
	ticking = not (kind in ["td", "int", "int_td", "incomplete"] or outside)
	if outside and not late():
		restart = READY   # it starts again once the ball is brought back
	if notice != "":
		text += "\n" + notice   # the two-minute warning waits for the play to end
		notice = ""
		ticking = false
		restart = 0
		play_clock = SHORT_CLOCK
	match kind:
		"td":
			return _touchdown()
		"int":
			var y := 20.0 if spot >= 100 else 100 - spot
			return _next_team(y, "Intercepted\n" + ("Touchback" if spot >= 100 else "Ball on the " + _yard(y)))
		"int_td":
			had[side] = true
			side = 1 - side
			_start(99)
			return _touchdown()
	var words := text
	if kind != "incomplete":
		if spot <= 0:
			score[1 - side] += 2
			had = [true, true]   # in overtime, a safety wins it
			return _kick_to("Safety", 20)
		var gain := roundi(spot - los)
		words = ("Sacked, " if text.contains("sacked") else "") + ("No gain" if gain == 0 else "%+d" % gain) + ("\nTwo-minute warning" if text.contains("Two-minute") else "")
		los = minf(spot, 99.5)
	if los >= sticks:
		down = 1
		sticks = minf(los + 10, 100)
		return _check_clock(words + "\nFirst down")
	down += 1
	if down > 4:
		return _next_team(100 - los, "Turnover on downs")
	return _check_clock(words)

func extra_point(good: bool) -> String:
	converting = false
	if good:
		score[side] += 1
	return _kick_to("Extra point good" if good else "Extra point missed")

## A kick on any down, when there is no time for anything else.
func last_second() -> bool:
	return part() in [2, 4] and clock <= 12

func can_spike() -> bool:
	return ticking and part() in [2, 4] and clock <= WARNING and down < 4

func can_kneel() -> bool:
	return not overtime and not converting and ((quarter == 4 and behind() < 0 and clock <= 150) or (quarter == 2 and clock <= 40))

func kick_length() -> int:
	return roundi(100 - los) + 17

func field_goal(good: bool) -> String:
	if good:
		score[side] += 3
		return _kick_to("Field goal good")
	return _next_team(maxf(20, 107 - los), "Field goal missed")

## The same for a particular kicker: too far for his leg is out, and accuracy helps.
static func odds_for(yards: int, team: Team) -> float:
	if yards > team.kick_reach() - 4:
		return 0.04
	return clampf(kick_odds(yards) + (team.points("K", "aim") - 2) * 0.05, 0.1, 0.99)

static func kick_odds(yards: int) -> float:
	return clampf(1.05 - (yards - 20) * 0.015, 0.3, 0.98)

## How a kickoff ended. what: tackle, td, touchback, out or recovered. spot is from the returners' side.
func kicked_off(what: String, spot: float) -> String:
	kickoff = false
	kick_line = 35
	live = false
	ticking = false
	match what:
		"td":
			_start(99)
			return _touchdown()
		"recovered":
			had[side] = true
			side = 1 - side
			_start(100 - spot)
			return _check_clock("Kicking team recovers!")
		"touchback":
			_start(START)
			return _check_clock("Touchback")
		"out":
			_start(maxf(40, spot))
			return _check_clock("Kick out of bounds")
	_start(spot)
	return _check_clock("Return to the " + _yard(los))

## Same for a punt.
func punted(what: String, spot: float) -> String:
	live = false
	match what:
		"td":
			had[side] = true
			side = 1 - side
			_start(99)
			return _touchdown()
		"touchback":
			return _next_team(20, "Touchback")
		"fair":
			return _next_team(spot, "Fair catch at the " + _yard(spot))
		"out":
			return _next_team(spot, "Out of bounds at the " + _yard(spot))
		"downed":
			return _next_team(spot, "Downed at the " + _yard(spot))
	return _next_team(spot, "Return to the " + _yard(spot))

func _yard(y: float) -> String:
	var n := clampi(roundi(y), 1, 99)
	return str(mini(n, 100 - n))

## Six points. The extra point is skipped when it cannot change who wins.
func _touchdown() -> String:
	score[side] += 6
	ticking = false
	restart = 0
	had[side] = true
	if _decided() or (quarter == 4 and clock <= 0 and (behind() < 0 or behind() > 2)):
		phase = OVER
		return "Touchdown!"
	converting = true
	return "Touchdown!"

## The other team gets the ball by kickoff.
func _kick_to(words: String, from := 35.0) -> String:
	kickoff = true
	kick_line = from
	return _next_team(START, words)

## The computer tries to keep the ball when it is behind with little time left.
func computer_onside() -> bool:
	return quarter == 4 and side == 0 and score[0] > score[1] and clock < 90 and timeouts[1] < 3

## What the computer does on 4th down: "go", "kick" or "punt".
func computer_fourth() -> String:
	var need := sticks - los
	var close := kick_length() <= 52
	if overtime and behind() == 0:
		return "kick" if close else ("go" if need <= 1.5 and los >= 50 else "punt")
	if overtime or (quarter == 4 and clock < 150 and behind() > 0):
		return "kick" if close and behind() <= 3 else "go"
	if need <= 1.5 and los >= 50:
		return "go"
	if close:
		return "kick"
	return "go" if need <= 3 and los >= 55 else "punt"

## The computer goes for two only when the score calls for it, late in the game.
func computer_goes_for_two() -> bool:
	return quarter == 4 and behind() in [2, 5, 10]

## Behind and short on time, or trying to score before the half.
func computer_hurries() -> bool:
	return side == 1 and ((quarter == 4 and behind() > 0 and clock < minf(170, length * 0.8)) or (quarter == 2 and clock < 50))

## Ahead, and happy to let the clock run.
func computer_milks() -> bool:
	return side == 1 and quarter == 4 and behind() < 0 and clock < length * 0.8 and not converting

func computer_timeout() -> bool:
	if not ticking or timeouts[1] <= 0 or called[1]:
		return false
	if quarter == 4 and clock <= 110:
		return score[1] < score[0] or (side == 1 and score[1] == score[0] and clock < 60)
	return quarter == 2 and side == 1 and clock <= 45

func computer_spike() -> bool:
	return side == 1 and can_spike() and timeouts[1] == 0 and down < 3 and clock <= 35 and (quarter == 2 or behind() >= 0)

func computer_kneel() -> bool:
	return side == 1 and quarter == 4 and behind() < 0 and not converting and clock <= (4 - down - timeouts[0]) * (PLAY_CLOCK - 3)

func computer_last_kick() -> bool:
	return side == 1 and last_second() and clock <= 9 and not converting and kick_length() <= 58 and (quarter == 2 or behind() in [0, 1, 2, 3])

# ------------------------------------------------------------------ clock and possessions

## Overtime ends once both teams have had a chance and somebody leads.
func _decided() -> bool:
	return overtime and had[0] and had[1] and score[0] != score[1]

func _next_team(y: float, words: String) -> String:
	had[side] = true
	side = 1 - side
	ticking = false
	restart = 0
	_start(y)
	if _decided():
		phase = OVER
		return words
	return _check_clock(words)

## Ends the quarter once the clock is out. A play already going always finishes first.
func _check_clock(words: String) -> String:
	if clock > 0 or converting:
		return words
	ticking = false
	restart = 0
	notice = ""
	play_clock = SHORT_CLOCK
	if quarter == 4 and score[0] != score[1]:
		phase = OVER
		return words
	if quarter == 2:
		phase = HALFTIME
	else:
		words += ("\n" if words else "") + ("End of " + ("the %s quarter" % ["1st", "2nd", "3rd", "4th"][quarter - 1] if quarter < 5 else _ot_name()))
	if quarter == 4:
		overtime = true
		had = [false, false]
		first_in_ot = randi() % 2
		words += "\nOvertime"
	quarter += 1
	clock = length
	if part() in [1, 3]:
		# A new half: three timeouts each, and a kickoff.
		timeouts = [3, 3]
		warned = false
		if quarter == 3:
			side = 1 - opener
		else:
			side = first_in_ot if part() == 1 else 1 - first_in_ot
		_start(START)
		kickoff = true
		kick_line = 35
	return words

func _ot_name() -> String:
	return "overtime" if quarter == 5 else "overtime %d" % (quarter - 4)

func end_quarter() -> String:
	return _check_clock("")

func clock_text() -> String:
	var name: String = ["1st", "2nd", "3rd", "4th"][quarter - 1] if quarter < 5 else ("OT" if quarter == 5 else "%dOT" % (quarter - 4))
	return "%s  %d:%02d" % [name, ceili(clock) / 60, ceili(clock) % 60]

# ------------------------------------------------------------------ online

const SHARED := ["phase", "quarter", "length", "clock", "ticking", "play_clock", "warned", "live", "down", "los", "sticks", "converting", "overtime", "kickoff", "kick_line"]

func dump() -> Dictionary:
	var d := {"side": side, "score": score.duplicate(), "timeouts": timeouts.duplicate(), "called": called.duplicate()}
	for name in SHARED:
		d[name] = get(name)
	return d

## Loads the host's game with the two teams swapped, so side 0 is always you.
func load_other_side(d: Dictionary) -> void:
	for name in SHARED:
		set(name, d[name])
	side = 1 - d.side
	score = [d.score[1], d.score[0]]
	timeouts = [d.timeouts[1], d.timeouts[0]]
	called = [d.called[1], d.called[0]]
