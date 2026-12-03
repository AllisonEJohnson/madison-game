class_name JungleLand
extends Node3D
## Canopy Cove, the jungle land that opens at level 8 (see Levels.AREAS),
## reached through a portal east of the town plaza.
##
## Like Starfall Glade it sits in the world scene far off to the side (see
## World), so players here are synced like everywhere else. A path leads
## north from the arrival portal into Treetop Village: three giant trees with
## tree houses on decks around their trunks, joined by rope bridges. Roots
## wind up the first tree like stairs with gaps to jump; the third has more
## roots up to a lookout near the leaves. East lies a lagoon under a
## waterfall, west the ruins of an old stone gate with a line of pillars to
## hop along, and jungle all around.
##
## Models come from the licensed Animals and Fantasy packs. Without them the
## land keeps its ground, paths, lagoon, giant trees (with shape crowns and
## huts) and pillars, with forest trees standing in for the jungle.

## Half the width of the walkable square; invisible walls stop you there.
const HALF := 58.0
const PORTAL_SPOT := Vector3(0, 0, 46)
## The middle of Treetop Village, between the giant trees.
const VILLAGE := Vector3(0, 0, 0)
const LAGOON := Vector3(34, 0, 24)
const LAGOON_RADIUS := 10.0
## The cliff the waterfall comes down, east of the lagoon.
const FALLS := Vector3(47, 0, 25)
const FALLS_HEIGHT := 8.0
const RUINS := Vector3(-34, 0, -18)
## Pillars to hop along, low to high: [spot, height of the top].
const PILLARS := [
	[Vector3(-22, 0, -4), 0.7], [Vector3(-24.3, 0, -5.6), 1.45], [Vector3(-26.4, 0, -7.4), 2.2],
	[Vector3(-28.0, 0, -9.7), 2.95], [Vector3(-29.0, 0, -12.3), 3.7], [Vector3(-29.4, 0, -15.0), 4.45],
]
## The big flat stone the pillars lead up to, and its top.
const PILLAR_TOP := Vector3(-29.2, 0, -18.3)
const PILLAR_TOP_HEIGHT := 5.0

const GRASS := Color("3f9a48")

## The giant trees (see GiantTree): where each stands and how it's built.
## The first is climbed from the ground; the third has the lookout.
const TREES := [
	{"name": "EntryTree", "at": Vector3(-12, 0, 13), "height": 17.0, "deck": 7.2, "climb": [1.5, 70.0],
		"hut": ["building/house_016", 105.0, 3.4], "hut_turn": PI, "jump": 255.0, "seed": 31,
		"crowns": [["vegetation/fabulous_tree_034", 22.0], ["vegetation/fabulous_tree_045", 17.0],
			["vegetation/fabulous_tree_034", 17.0], ["vegetation/fabulous_tree_045", 16.0]]},
	{"name": "MiddleTree", "at": Vector3(13, 0, 6), "height": 17.0, "deck": 7.2, "roots": 6,
		"hut": ["building/hut_001", 45.0, 3.0], "hut_turn": PI * 0.5, "jump": 320.0, "seed": 32,
		"crowns": [["vegetation/big_fabulous_tree_009", 21.0], ["vegetation/fabulous_tree_034", 17.0],
			["vegetation/fabulous_tree_034", 16.0]]},
	{"name": "LookoutTree", "at": Vector3(0, 0, -17), "height": 25.0, "base": 2.3, "deck": 9.0,
		"lookout": [15.0, 150.0], "hut": ["building/house_015", 290.0, 3.2], "hut_turn": PI, "seed": 33,
		"crowns": [["vegetation/fabulous_tree_034", 24.0], ["vegetation/fabulous_tree_045", 19.0],
			["vegetation/fabulous_tree_034", 18.0], ["vegetation/big_fabulous_tree_009", 18.0]]},
]
## Rope bridges between decks: [tree, tree].
const BRIDGES := [[0, 1], [1, 2]]

const F := "Fantasy/prefabs/assets/"
const X := "Animals/prefabs/assets/assets/exotic_assets/"
const ANIMAL_DIR := "Animals/prefabs/assets/animals/"
const JUNGLE_TREES := [F + "vegetation/fabulous_tree_034", F + "vegetation/fabulous_tree_035",
	F + "vegetation/fabulous_tree_036", F + "vegetation/fabulous_tree_037", F + "vegetation/fabulous_tree_038",
	F + "vegetation/fabulous_tree_044", F + "vegetation/fabulous_tree_045", F + "vegetation/fabulous_tree_046",
	F + "vegetation/fabulous_tree_047", F + "vegetation/fabulous_tree_048", F + "vegetation/fabulous_tree_016",
	F + "vegetation/fabulous_tree_018"]
const PALMS := [X + "palm_01", X + "palm_02", X + "palm_03", X + "palm_04"]
const BAMBOO := [X + "bamboo_01", X + "bamboo_02", X + "bamboo_03"]
const BUSHES := [X + "exotic_bush_05", X + "exotic_bush_06", X + "exotic_bush_07", X + "exotic_bush_03",
	F + "vegetation/bush_015", F + "vegetation/bush_016"]
const FERNS := [X + "exotic_grass_03", X + "exotic_grass_01", F + "vegetation/fabulous_plant_024",
	F + "vegetation/fabulous_plant_007"]
const FLOWERS := [F + "vegetation/fabulous_plant_006", F + "vegetation/fabulous_plant_022",
	F + "vegetation/fabulous_plant_001", F + "vegetation/fabulous_plant_023"]
const STONES := [X + "exotic_stone_01", X + "exotic_stone_02", X + "exotic_stone_04", X + "exotic_stone_05"]
const BIG_ROCKS := [X + "exotic_rock_03", X + "exotic_rock_05"]
const MOSS := [F + "ground/ground_014", F + "ground/ground_015", F + "ground/ground_016"]
const LILY := X + "water_lilly_01"
const LOTUS := F + "vegetation/fabulous_plant_002"
const REEDS := [X + "reed_01", X + "reed_02"]
## Cliffs for the waterfall and around the edge: [rock, its grass].
const CLIFFS := [[X + "exotic_rock_01", X + "exotic_rock_01_grass"], [X + "exotic_rock_02", X + "exotic_rock_02_grass"]]
const PROPS := {
	"arch": F + "ruins/ruins_008", "column": F + "ruins/ruins_003", "tall_block": F + "ruins/ruins_009",
	"block": F + "ruins/ruins_002", "pillar": F + "ruins/ruins_005", "wall": F + "ruins/ruins_006",
	"sign": F + "prop/pointer_002", "fire": F + "prop/bonfire_002", "log": F + "prop/log_001",
	"lamp": F + "prop/lamp_magic_001",
}
## Animals that stay put: model, spot, facing (degrees), height, clip.
const ANIMALS := [
	[ANIMAL_DIR + "savanna_animals/hippopotamus/hippopotamus_01", LAGOON + Vector3(3, -0.9, -3), 200.0, 2.2, "Idle"],
	[ANIMAL_DIR + "savanna_animals/flamingo/flamingo_01", LAGOON + Vector3(-6.5, 0, 5.5), 40.0, 1.6, "Idle"],
	[ANIMAL_DIR + "savanna_animals/flamingo/flamingo_01", LAGOON + Vector3(-8, 0, 3.2), 70.0, 1.5, "Gesture"],
	[ANIMAL_DIR + "savanna_animals/flamingo/flamingo_01", LAGOON + Vector3(-4.6, 0, 7.6), 10.0, 1.55, "Idle"],
	[ANIMAL_DIR + "exotic_animals/сrocodile/crocodile_01", LAGOON + Vector3(-2, 0, -11.8), 100.0, 0.75, "Idle"],
	[ANIMAL_DIR + "exotic_animals/gorilla/gorilla_01", RUINS + Vector3(5, 0, 6), 150.0, 1.9, "Idle"],
	[ANIMAL_DIR + "exotic_animals/tiger/tiger_01", Vector3(40, 0, -18), 220.0, 1.2, "Idle"],
]
## Animals that stroll in circles: model, center, radius, height, laps per
## minute (negative goes the other way), starting angle (degrees).
const WALKERS := [
	[ANIMAL_DIR + "savanna_animals/elephant/elephant_01", LAGOON, LAGOON_RADIUS + 4.5, 3.2, 0.6, 30.0],
]

var portal: Portal
var trees: Array[GiantTree] = []
var bridges: Array[RopeBridge] = []
var _walkers: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
static var _sizes := {}


static func art_paths() -> Array:
	var paths := JUNGLE_TREES + PALMS + BAMBOO + BUSHES + FERNS + FLOWERS + STONES + BIG_ROCKS + MOSS \
			+ [LILY, LOTUS] + REEDS + PROPS.values()
	for pair in CLIFFS:
		paths += pair
	for list in [ANIMALS, WALKERS]:
		for entry in list:
			paths.append(entry[0])
	for tree in TREES:
		paths.append(F + tree["hut"][0])
		for crown in tree["crowns"]:
			paths.append(F + crown[0])
	paths += GiantTree.art_paths()
	var out := []
	for p in paths:
		if not p in out:
			out.append(p)
	return out


func _init() -> void:
	name = "CanopyCove"


func _ready() -> void:
	_rng.seed = 8088 # Same land for everyone.
	_ground()
	portal = Portal.new().setup("Back to Town", Color("7fd8ff"))
	portal.position = PORTAL_SPOT
	portal.rotation.y = PI
	add_child(portal)
	_village()
	_lagoon()
	_pillars()
	var fancy := Art.has(JUNGLE_TREES[0])
	if fancy:
		_ruins()
		_falls_cliff()
		_animals()
		_signs()
	_plants(fancy)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for w in _walkers:
		w["angle"] += delta * w["speed"]
		var node: Node3D = w["node"]
		var a: float = w["angle"]
		node.position = w["center"] + Vector3(cos(a), 0, sin(a)) * w["radius"]
		var forward := Vector3(-sin(a), 0, cos(a)) * signf(w["speed"])
		node.rotation.y = atan2(forward.x, forward.z)


## Open spots on the ground for acorns and wild pets, the same for everyone.
func acorn_spots(count: int) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	var out: Array[Vector3] = []
	for i in count:
		out.append(_open_spot(rng, 1.0, 3.0))
	return out


## Spots up in the trees: on the decks, some roots, the lookout and the
## middle of each bridge. Golden acorns grow up here more often.
func treetop_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for tree in trees:
		for spot in tree.acorn_spots():
			out.append(tree.position + spot)
	for bridge in bridges:
		out.append(bridge.point(0.5))
	out.append(PILLAR_TOP + Vector3(0, PILLAR_TOP_HEIGHT, 0))
	return out


# --- Ground, paths and edges ------------------------------------------------------

func _ground() -> void:
	var grass := MeshUtil.box(self, Vector3(260, 1, 260), GRASS, Vector3(0, -0.5, 0))
	MeshUtil.collider(self, Vector3(260, 1, 260), Vector3(0, -0.5, 0))
	Surfaces.ground(grass, Surfaces.JUNGLE_GROUND, [
		# From the portal up into the village, and on to the lookout tree.
		Surfaces.strip(Vector3(4, 0, PORTAL_SPOT.z - 6), Vector3(0, 0, PORTAL_SPOT.z / 2.0 + 3)),
		# East to the lagoon, west to the ruins.
		Surfaces.strip(Vector3(20, 0, 3.5), Vector3(14, 0, 19)),
		Surfaces.strip(Vector3(3.5, 0, 12), Vector3(-17, 0, -2)),
		Surfaces.strip(Vector3(14, 0, 3.5), Vector3(-24, 0, -10)),
		Vector3(VILLAGE.x, VILLAGE.z, 8),
		# A sandy shore all around the lagoon.
		Vector3(LAGOON.x, LAGOON.z, LAGOON_RADIUS + 3.0),
		Vector3(RUINS.x, RUINS.z, 9),
	])
	# Invisible walls at the edge; the jungle and cliffs hide them.
	for side in [-1.0, 1.0]:
		MeshUtil.collider(self, Vector3(HALF * 2, 12, 1), Vector3(0, 6, side * HALF))
		MeshUtil.collider(self, Vector3(1, 12, HALF * 2), Vector3(side * HALF, 6, 0))


# --- Treetop Village ------------------------------------------------------------------

func _village() -> void:
	for cfg in TREES:
		var c: Dictionary = cfg.duplicate()
		# Bridges leave each deck facing the tree they lead to.
		var exits := []
		for pair in BRIDGES:
			var i := TREES.find(cfg)
			if i in pair:
				var other: Vector3 = TREES[pair[1] if pair[0] == i else pair[0]]["at"]
				var d: Vector3 = other - cfg["at"]
				exits.append(rad_to_deg(atan2(d.z, d.x)))
		c["exits"] = exits
		var tree := GiantTree.new().setup(c)
		tree.position = cfg["at"]
		add_child(tree)
		trees.append(tree)
	for pair in BRIDGES:
		var a: GiantTree = trees[pair[0]]
		var b: GiantTree = trees[pair[1]]
		var d := b.position - a.position
		var from := a.position + a.deck_edge(rad_to_deg(atan2(d.z, d.x)))
		var to := b.position + b.deck_edge(rad_to_deg(atan2(-d.z, -d.x)))
		var bridge := RopeBridge.new().setup(from, to)
		add_child(bridge)
		bridges.append(bridge)


# --- The lagoon and the waterfall --------------------------------------------------------

func _lagoon() -> void:
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = LAGOON_RADIUS
	disc.bottom_radius = LAGOON_RADIUS
	disc.height = 0.1
	disc.radial_segments = 48
	disc.rings = 1
	water.mesh = disc
	Surfaces.water(water, LAGOON_RADIUS)
	var mat := water.material_override as ShaderMaterial
	mat.set_shader_parameter("deep", Color("1f8f96"))
	mat.set_shader_parameter("shallow", Color("8fe8cf"))
	water.position = LAGOON + Vector3(0, 0.05, 0)
	add_child(water)
	# You walk around the lagoon, not across it.
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = LAGOON_RADIUS - 0.3
	cyl.height = 4.0
	shape.shape = cyl
	body.add_child(shape)
	body.position = LAGOON + Vector3(0, 2, 0)
	add_child(body)
	# The waterfall pours off the cliff into the lagoon's far side.
	var fall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(4.5, FALLS_HEIGHT)
	fall.mesh = quad
	var fall_mat := ShaderMaterial.new()
	fall_mat.shader = preload("res://scripts/world/waterfall.gdshader")
	fall.material_override = fall_mat
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var toward := (LAGOON - FALLS).normalized()
	var foot := LAGOON - toward * (LAGOON_RADIUS - 1.5)
	fall.position = foot + Vector3(0, FALLS_HEIGHT / 2.0 - 0.1, 0) - toward * 0.6
	fall.rotation.y = atan2(toward.x, toward.z)
	fall.rotation.x = deg_to_rad(-8.0)
	add_child(fall)
	# Foam where it lands.
	var foam := MeshUtil.cylinder(self, 2.6, 2.6, 0.12, Color(1, 1, 1, 0.75), foot + Vector3(0, 0.12, 0))
	foam.scale = Vector3(1.0, 1.0, 0.6)
	foam.rotation.y = fall.rotation.y
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not Art.has(LILY):
		MeshUtil.torus(self, LAGOON_RADIUS - 0.2, LAGOON_RADIUS + 0.6, Color("c9b28a"), LAGOON + Vector3(0, 0.05, 0), Vector3.ZERO, 48)
		var rock := MeshUtil.box(self, Vector3(10, FALLS_HEIGHT + 1, 12), Color("8f7d70"), FALLS + Vector3(2, FALLS_HEIGHT / 2.0, 0))
		MeshUtil.collider(self, Vector3(10, FALLS_HEIGHT + 1, 12), rock.position)
		return
	for i in 12:
		var a := TAU * i / 12.0 + _rng.randf() * 0.3
		var r := LAGOON_RADIUS * _rng.randf_range(0.35, 0.85)
		var lily := _put(LILY if i % 4 != 0 else LOTUS, LAGOON + Vector3(cos(a) * r, 0.11, sin(a) * r), a, 0.0)
		lily.scale = Vector3.ONE * (2.0 if i % 4 != 0 else 0.6)
	for i in 16:
		var a := TAU * i / 16.0 + _rng.randf() * 0.2
		# Reeds on the near side; the falls fill the far side.
		if absf(angle_difference(a, atan2(-toward.z, -toward.x))) < 0.8:
			continue
		var spot := LAGOON + Vector3(cos(a), 0, sin(a)) * (LAGOON_RADIUS + _rng.randf_range(-0.3, 0.6))
		_no_shadow(_put(REEDS[i % REEDS.size()], spot, _rng.randf() * TAU, _rng.randf_range(1.6, 2.4)))
	for i in 18:
		var a := TAU * i / 18.0
		var stone := _put(STONES[i % STONES.size()], LAGOON + Vector3(cos(a), 0, sin(a)) * (LAGOON_RADIUS + 0.5),
				a * 3.0, _rng.randf_range(0.5, 0.9))
		_no_shadow(stone)


func _falls_cliff() -> void:
	var toward := (LAGOON - FALLS).normalized()
	var yaw := atan2(toward.x, toward.z)
	for i in 3:
		var pair: Array = CLIFFS[i % CLIFFS.size()]
		var side := Vector3(-toward.z, 0, toward.x) * (i - 1) * 11.0
		var spot := FALLS + side - toward * (2.0 if i == 1 else 0.0)
		var h := FALLS_HEIGHT + 1.5 if i == 1 else FALLS_HEIGHT - 1.0
		var rock := _put(pair[0], spot, yaw + PI * 0.5 * (i - 1), h)
		_solid(rock, 0.85)
		var grass := Art.instance(pair[1])
		if grass:
			grass.transform = rock.transform
			add_child(grass)
	# Big rocks around the edge of the jungle, like the cliffs of a valley.
	for i in 14:
		var a := TAU * i / 14.0 + _rng.randf_range(-0.1, 0.1)
		var dist := _rng.randf_range(80.0, 96.0)
		var pair: Array = CLIFFS[i % CLIFFS.size()]
		var spot := Vector3(cos(a), 0, sin(a)) * dist
		var rock := _put(pair[0], spot, _rng.randf() * TAU, _rng.randf_range(14.0, 22.0))
		var grass := Art.instance(pair[1])
		if grass:
			grass.transform = rock.transform
			add_child(grass)
		_no_shadow(rock)


# --- The ruins and the pillars ---------------------------------------------------------

func _ruins() -> void:
	var arch := _put(PROPS["arch"], RUINS + Vector3(0, 0, -3), 0.4, 9.0)
	var box := Art.bounds(arch)
	for side in [-1.0, 1.0]:
		MeshUtil.collider(arch, Vector3(box.size.x * 0.16, box.size.y, box.size.z * 0.7),
				Vector3(side * box.size.x * 0.4, box.size.y / 2, box.get_center().z))
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var spot := RUINS + Vector3(cos(a), 0, sin(a)) * 8.0
		var model: String = [PROPS["column"], PROPS["tall_block"], PROPS["block"]][i % 3]
		var stone := _put(model, spot, _rng.randf() * TAU, [6.0, 4.5, 1.2][i % 3] * _rng.randf_range(0.8, 1.1))
		# Some have tumbled over.
		if i == 2:
			stone.rotation.z = PI / 2
			stone.position.y = 0.8
		_solid(stone, 0.8)
	_solid(_put(PROPS["wall"], RUINS + Vector3(-7, 0, 4), 1.2, 5.0), 0.8)
	# Vines and ferns growing over the stones.
	for i in 10:
		var a := _rng.randf() * TAU
		var spot := RUINS + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(4.0, 11.0)
		_no_shadow(_put(FERNS[i % FERNS.size()], spot, _rng.randf() * TAU, _rng.randf_range(1.0, 2.0)))


## A row of old stone pillars, each a little taller, to hop along up to a
## big flat stone (with golden acorns more often than not).
func _pillars() -> void:
	var fancy := Art.has(PROPS["pillar"])
	for p in PILLARS + [[PILLAR_TOP, PILLAR_TOP_HEIGHT]]:
		var spot: Vector3 = p[0]
		var top: float = p[1]
		var big: bool = spot == PILLAR_TOP
		var width := 3.4 if big else 1.6
		if fancy:
			var stone := Art.instance(PROPS["block" if big else "pillar"])
			var box := Art.bounds(stone)
			stone.scale = Vector3(width / box.size.x, top / box.size.y, width / box.size.z)
			stone.position = spot
			add_child(stone)
		else:
			MeshUtil.box(self, Vector3(width, top, width), Color("cfc6bd"), spot + Vector3(0, top / 2.0, 0))
		MeshUtil.collider(self, Vector3(width, top, width), spot + Vector3(0, top / 2.0, 0))


## A sign at the foot of the first tree, so it's clear where to climb.
func _signs() -> void:
	var entry: GiantTree = trees[0]
	var a := deg_to_rad(TREES[0]["climb"][1]) - 0.1
	var spot := entry.position + Vector3(cos(a), 0, sin(a)) * 9.5 + Vector3(2.2, 0, 0)
	var sign := _put(PROPS["sign"], spot, a + PI, 2.6)
	_solid(sign, 0.6)
	var label := Label3D.new()
	label.text = "Treetop Village\nClimb the roots!"
	label.font = UiTheme.font(700, true)
	label.font_size = 64
	label.pixel_size = 0.008
	label.outline_size = 16
	label.outline_modulate = Color(0.1, 0.22, 0.12)
	label.modulate = Color("fff3b0")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = spot + Vector3(0, 3.6, 0)
	add_child(label)


func _animals() -> void:
	for entry in ANIMALS:
		var animal := _put(entry[0], entry[1], deg_to_rad(entry[2]), entry[3])
		PetBuilder.play_clip(animal, entry[4])
		if entry[1].y >= 0.0:
			_solid(animal, 0.6)
	for entry in WALKERS:
		var animal := _put(entry[0], entry[1], 0.0, entry[3])
		PetBuilder.play_clip(animal, "Walk")
		_walkers.append({"node": animal, "center": entry[1], "radius": entry[2],
			"speed": TAU * entry[4] / 60.0, "angle": deg_to_rad(entry[5])})


# --- Plants ------------------------------------------------------------------------------

func _plants(fancy: bool) -> void:
	var rng := _rng
	if not fancy:
		for i in 110:
			Scenery.tree(self, _open_spot(rng, 3.0, 11.0) if i < 60 else _edge_spot(rng), rng)
		return
	for i in 55:
		_tree(JUNGLE_TREES[rng.randi() % JUNGLE_TREES.size()], _open_spot(rng, 3.0, 11.0), rng.randf_range(8.0, 12.0))
	for i in 24:
		_tree(PALMS[rng.randi() % PALMS.size()], _open_spot(rng, 2.5, 10.0), rng.randf_range(7.0, 10.0))
	# A thick ring of jungle hides the walls at the edge.
	for i in 100:
		var list: Array = PALMS if i % 4 == 0 else JUNGLE_TREES
		_tree(list[rng.randi() % list.size()], _edge_spot(rng), rng.randf_range(9.0, 14.0))
	# A bamboo grove in the north-east.
	for i in 40:
		var spot := Vector3(30, 0, -32) + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-7, 7))
		_no_shadow(_put(BAMBOO[i % BAMBOO.size()], spot, rng.randf() * TAU, rng.randf_range(5.0, 9.0)))
	for i in 60:
		var bush := _put(BUSHES[i % BUSHES.size()], _open_spot(rng, 1.5, 4.0), rng.randf() * TAU, rng.randf_range(1.0, 2.0))
		_no_shadow(bush)
	for i in 70:
		var fern := _put(FERNS[i % FERNS.size()], _open_spot(rng, 1.0, 3.0), rng.randf() * TAU, rng.randf_range(1.0, 2.4))
		_no_shadow(fern)
	for i in 26:
		var patch := _open_spot(rng, 1.5, 3.0)
		for j in 4:
			var spot := patch + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
			_no_shadow(_put(FLOWERS[(i + j) % FLOWERS.size()], spot, rng.randf() * TAU, rng.randf_range(0.6, 1.2)))
	for i in 10:
		var rock := _put(BIG_ROCKS[i % BIG_ROCKS.size()], _open_spot(rng, 4.0, 6.0), rng.randf() * TAU, rng.randf_range(2.0, 3.5))
		_solid(rock, 0.8)
	for i in 24:
		_no_shadow(_put(STONES[i % STONES.size()], _open_spot(rng, 1.0, 3.0), rng.randf() * TAU, rng.randf_range(0.4, 0.9)))
	# Mossy patches in the grass.
	for i in 24:
		var patch := _put(MOSS[i % MOSS.size()], _open_spot(rng, 3.0, 4.0) + Vector3(0, -0.3, 0), rng.randf() * TAU, 0.0)
		patch.scale = Vector3(rng.randf_range(0.8, 1.4), 0.5, rng.randf_range(0.8, 1.4))
		_no_shadow(patch)


## A random spot on open ground, `room` meters clear of paths and places,
## and `tree_room` clear of the giant trees' trunks.
func _open_spot(rng: RandomNumberGenerator, room: float, tree_room: float) -> Vector3:
	for attempt in 300:
		var p := Vector3(rng.randf_range(-HALF + 4, HALF - 4), 0, rng.randf_range(-HALF + 4, HALF - 4))
		var on_path := (absf(p.x) < 2.5 + room and p.z > -8.0 and p.z < PORTAL_SPOT.z + 6) \
				or (absf(p.z - 19) < 2.0 + room and p.x > 3.0 and p.x < 25.0) \
				or (absf(p.x + 17) < 2.0 + room and p.z > -9.0 and p.z < 5.0) \
				or (absf(p.z + 10) < 2.0 + room and p.x > -32.0 and p.x < -16.0)
		var busy := p.distance_to(VILLAGE) < 8 + room or p.distance_to(PORTAL_SPOT) < 8 + room \
				or p.distance_to(LAGOON) < LAGOON_RADIUS + 3 + room or p.distance_to(RUINS) < 11 + room \
				or p.distance_to(FALLS) < 12 + room or (p.x > -32 - room and p.x < -20 + room and p.z > -21 - room and p.z < -2 + room)
		for cfg in TREES:
			var at: Vector3 = cfg["at"]
			if p.distance_to(at) < tree_room:
				busy = true
		# The way up the first tree: its big root and the sign.
		var entry: Vector3 = TREES[0]["at"]
		var a := deg_to_rad(TREES[0]["climb"][1])
		if p.distance_to(entry + Vector3(cos(a), 0, sin(a)) * 7.0) < 4.0 + room:
			busy = true
		if not (on_path or busy):
			return p
	return Vector3(-HALF + 6, 0, -HALF + 6)


func _edge_spot(rng: RandomNumberGenerator) -> Vector3:
	var along := rng.randf_range(-HALF - 8, HALF + 8)
	var depth := rng.randf_range(HALF - 3, HALF + 10) * (1.0 if rng.randf() < 0.5 else -1.0)
	return Vector3(along, 0, depth) if rng.randf() < 0.5 else Vector3(depth, 0, along)


# --- Helpers ---------------------------------------------------------------------------

## Places a model (a path from the art root), scaled to stand `height`
## meters tall (0 keeps its own size).
func _put(model: String, pos: Vector3, yaw: float, height: float) -> Node3D:
	var node := Art.instance(model)
	if node == null:
		node = Node3D.new()
	if height > 0.0:
		node.scale = Vector3.ONE * height / maxf(_size(model, node).y, 0.01)
	node.position = pos
	node.rotation.y = yaw
	add_child(node)
	return node


func _tree(model: String, pos: Vector3, height: float) -> void:
	var tree := _put(model, pos, _rng.randf() * TAU, height)
	var s := tree.scale.x
	MeshUtil.collider(tree, Vector3(0.7, 3.0, 0.7) / s, Vector3(0, 1.5, 0) / s)


func _solid(node: Node3D, shrink: float) -> void:
	var box := Art.bounds(node)
	MeshUtil.collider(node, box.size * Vector3(shrink, 1, shrink), box.get_center())


static func _size(model: String, node: Node3D) -> Vector3:
	if not _sizes.has(model):
		_sizes[model] = Art.bounds(node).size
	return _sizes[model]


static func _no_shadow(node: Node3D) -> void:
	FantasyLand._no_shadow(node)
