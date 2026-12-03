extends Node
## Headless check of Canopy Cove: that the roots, bridges and pillars really
## can be climbed by a player. Run it as the host:
##   godot --headless --path . -- --host --jungle-test
## First it checks the numbers (every step up is lower than a jump, every gap
## shorter than one), then it plays: it stands the player on the ground by
## the first tree and walks, hops root to root up to the deck, crosses both
## rope bridges, climbs to the lookout and hops along the pillars, the way a
## player would (holding forward, pressing jump, letting go on landing).
## Prints one line per check and quits with the number of failures as its
## exit code.

## How long a hop or walk may take before it counts as failed.
const TIMEOUT := 6.0

var _t := 0.0
var _started := false
var _fails := 0
var _checks := 0
var _world: Node
var _player: Player
var _jungle: JungleLand
## What's left to play: [{what, start, aim, jump, ok (Callable)}].
var _runs: Array[Dictionary] = []
var _run: Dictionary = {}
var _phase := ""
var _phase_time := 0.0
var _left_floor := false
var _still := 0.0 # How long the player has stood on something since letting go.


func _process(delta: float) -> void:
	_t += delta
	_world = get_tree().current_scene
	if _started or _world == null or _world.name != "World" or _world.local_player == null or _t < 2.0:
		return
	_started = true
	_player = _world.local_player
	_jungle = _world._jungle
	_numbers()
	_plan()


func _physics_process(delta: float) -> void:
	if not _started:
		return
	_phase_time += delta
	match _phase:
		"":
			if _runs.is_empty():
				_finish()
				return
			_run = _runs.pop_front()
			_player.teleport(_run["start"] + Vector3(0, 0.05, 0))
			_aim()
			_phase = "settle"
			_phase_time = 0.0
		"settle":
			if _phase_time > 0.4:
				_check("%s: starts on solid ground" % _run["what"], _player.is_on_floor())
				_aim()
				Input.action_press("move_forward")
				if _run["jump"]:
					Input.action_press("jump")
				_left_floor = false
				_phase = "go"
				_phase_time = 0.0
		"go":
			if _phase_time > 0.1:
				Input.action_release("jump")
			_aim()
			if not _player.is_on_floor():
				_left_floor = true
			var flat := Vector2(_player.global_position.x - _run["aim"].x, _player.global_position.z - _run["aim"].z)
			# Let go when there (or, after a hop, on landing), like a player would.
			if flat.length() < 0.4 or (_run["jump"] and _left_floor and _player.is_on_floor()) \
					or _phase_time > TIMEOUT:
				Input.action_release("move_forward")
				_phase = "land"
				_phase_time = 0.0
				_still = 0.0
		"land":
			# Letting go over the aim can be mid-hop: wait to come down, then a moment more.
			if _player.is_on_floor():
				_still += delta
			else:
				_still = 0.0
			if _still > 0.4 or _phase_time > 3.0:
				var ok: bool = _player.is_on_floor() and _run["ok"].call(_player.global_position)
				_check("%s (ended at %s%s)" % [_run["what"], _player.global_position.snapped(Vector3.ONE * 0.01),
						"" if _player.is_on_floor() else ", in the air"], ok)
				_phase = ""


## Turns the camera (and so "forward") toward the run's aim.
func _aim() -> void:
	var d: Vector3 = _run["aim"] - _player.global_position
	_player.set_camera_yaw(atan2(-d.x, -d.z))


# --- The numbers -------------------------------------------------------------------

func _numbers() -> void:
	_check("Canopy Cove opens at level 8", Levels.area_level("jungle") == 8)
	_check("it's the jungle land", _world.land_at(_world.JUNGLE_ORIGIN) == "jungle"
			and _world.land_at(_world.GLADE_ORIGIN) == "glade" and _world.land_at(Vector3.ZERO) == "town")
	_check("three giant trees and two bridges", _jungle.trees.size() == 3 and _jungle.bridges.size() == 2)
	# A jump goes up about 1.18 m: v² / 2g.
	var jump := pow(Player.JUMP_VELOCITY, 2) / (2.0 * float(ProjectSettings.get_setting("physics/3d/default_gravity")))
	for tree in _jungle.trees:
		var steps := tree.steps
		if steps.is_empty():
			continue
		var highest := 0.0
		var widest := 0.0
		for i in steps.size() - 1:
			var a: Vector3 = steps[i]["to"]
			var b: Vector3 = steps[i + 1]["from"]
			highest = maxf(highest, b.y - a.y)
			widest = maxf(widest, Vector2(b.x - a.x, b.z - a.z).length())
		_check("%s: %d roots, each step up %.2f m at most (a jump is %.2f m)" % [tree.name, steps.size(), highest, jump],
				highest < jump - 0.15 and highest > 0.0)
		_check("%s: gaps between roots are %.2f m at most" % [tree.name, widest], widest < 1.6)
	var spots := _jungle.treetop_spots()
	_check("%d acorn spots up in the trees" % spots.size(), spots.size() >= 20
			and spots.all(func(s): return s.y > 1.0))
	var ground := _jungle.acorn_spots(48)
	_check("ground acorns stay in the land", ground.all(func(s): return absf(s.x) < JungleLand.HALF and absf(s.z) < JungleLand.HALF))


# --- The climbs ------------------------------------------------------------------------

func _plan() -> void:
	var base := _jungle.global_position
	var entry: GiantTree = _jungle.trees[0]
	var at := entry.global_position
	var a := deg_to_rad(entry.config["climb"][1]) - deg_to_rad(6.0)
	var out := Vector3(cos(a), 0, sin(a))
	var foot := at + out * (entry.radius_at(1.5) + 7.2)
	var crest := at + out * (entry.radius_at(1.5) + 1.2) + Vector3(0, 1.6, 0)
	var first: Dictionary = entry.steps[0]
	_add("walk up the big root", foot, crest, false, func(p): return p.y > 1.2)
	_add("step onto the first climbing root", crest, at + first["from"].lerp(first["to"], 0.3), false,
			func(p): return p.y > first["from"].y - 0.3)
	_hops(entry, "climb")
	var last: Dictionary = entry.steps[-1]
	_add("step onto the deck", at + last["to"], at + entry.landing, false,
			func(p): return absf(p.y - entry.deck_y) < 0.2)
	# Across the bridges, tree to tree.
	for i in _jungle.bridges.size():
		var bridge: RopeBridge = _jungle.bridges[i]
		var pair: Array = JungleLand.BRIDGES[i]
		var to: GiantTree = _jungle.trees[pair[1]]
		var start := base + bridge.from
		var end := base + bridge.to
		var flat := Vector3(end.x - start.x, 0, end.z - start.z).normalized()
		var target := to.global_position
		_add("cross bridge %d" % (i + 1), start - flat * 0.6, end + flat * 1.2, false,
				func(p): return absf(p.y - to.deck_y) < 0.2 and Vector2(p.x - target.x, p.z - target.z).length() < 12.0)
	# Up to the lookout from the third tree's deck.
	var tall: GiantTree = _jungle.trees[2]
	var look: Array = tall.config["lookout"]
	var s0: Dictionary = tall.steps[0]
	var off := deg_to_rad(look[1]) - deg_to_rad(8.0)
	var plank := tall.global_position + Vector3(cos(off), 0, sin(off)) * (tall.radius_at(tall.deck_y) + GiantTree.WELL - 0.3) \
			+ Vector3(0, tall.deck_y, 0)
	_add("hop from the deck onto the lookout roots", plank, tall.global_position + s0["from"].lerp(s0["to"], 0.3), true,
			func(p): return p.y > s0["from"].y - 0.3)
	_hops(tall, "lookout")
	var top: Dictionary = tall.steps[-1]
	var end_angle := atan2(top["to"].z, top["to"].x) + 0.25
	var ring := tall.global_position + Vector3(cos(end_angle), 0, sin(end_angle)) * (tall.radius_at(look[0]) + GiantTree.WELL + 1.2) \
			+ Vector3(0, look[0], 0)
	_add("step onto the lookout", tall.global_position + top["to"], ring, false, func(p): return absf(p.y - look[0]) < 0.2)
	# Along the pillars, low to high.
	var pillars: Array = JungleLand.PILLARS + [[JungleLand.PILLAR_TOP, JungleLand.PILLAR_TOP_HEIGHT]]
	for i in pillars.size() - 1:
		var from: Vector3 = base + pillars[i][0] + Vector3(0, pillars[i][1], 0)
		var next: Vector3 = base + pillars[i + 1][0] + Vector3(0, pillars[i + 1][1], 0)
		_add("hop to pillar %d" % (i + 2), from, next, true, func(p): return absf(p.y - next.y) < 0.2)


## A hop from the end of each root onto the next.
func _hops(tree: GiantTree, what: String) -> void:
	var at := tree.global_position
	for i in tree.steps.size() - 1:
		var a: Dictionary = tree.steps[i]
		var b: Dictionary = tree.steps[i + 1]
		_add("%s %s: hop to root %d" % [tree.name, what, i + 2], at + a["to"], at + b["from"].lerp(b["to"], 0.3), true,
				func(p): return p.y > b["from"].y - 0.3)


func _add(what: String, start: Vector3, aim: Vector3, jump: bool, ok: Callable) -> void:
	_runs.append({"what": what, "start": start, "aim": aim, "jump": jump, "ok": ok})


func _check(what: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("[jungle] %s %s" % ["ok  " if ok else "FAIL", what])


func _finish() -> void:
	set_physics_process(false)
	print("[jungle] %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(_fails)
