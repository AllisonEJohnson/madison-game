class_name GiantTree
extends Node3D
## A giant jungle tree with a tree house, for Canopy Cove (see JungleLand).
##
## Thick roots wind up around the trunk like a spiral staircase with gaps:
## walk along one, jump up onto the next. They lead from a big buttress root
## on the ground (or from the deck, for a lookout higher up) to a ring-shaped
## wooden deck around the trunk, with railings, a hut and lianas, and a leafy
## crown high above. The deck leaves a gap around the trunk (the "well") so
## the climb never passes under it.
##
## The trunk, roots and wood are built here as meshes with vertex colors (no
## textures), because nothing in the art packs is this big and what you stand
## on needs a collider of exactly its shape. The hut, the crown and the
## lianas are models from the licensed packs; without them the tree still
## works, with shape stand-ins.
##
## Angles go around the trunk in the XZ plane: a point at angle a and
## distance r is (cos a, 0, sin a) * r. Climbing goes toward bigger angles.

const BARK := Color("7d5a4c")
const BARK_LIGHT := Color("a57b69")
const BARK_DARK := Color("553b33")
const PLANK := Color("a8705c")
const PLANK_LIGHT := Color("c08a70")
const PLANK_DARK := Color("7d5044")
const ROPE := Color("dcc39a")

## The climbing roots: each one is ROOT_ARC degrees long and rises ROOT_RISE
## from end to end, with a GAP_ARC gap and a step up to the next one. The
## step up plus the rise is at most MAX_STEP, well under the jump height
## (about 1.18 m), and the gap is about a meter, so it's an easy hop
## (`--jungle-test` plays every one).
const ROOT_ARC := 55.0
const GAP_ARC := 12.0
const ROOT_RISE := 0.35
const MAX_STEP := 0.95
## A climbing root's center sits ROOT_OUT out from the trunk's surface; it is
## ROOT_SIDE wide (half, sideways from the trunk) and ROOT_UP tall (half),
## with a broad, nearly flat top you can walk on.
const ROOT_OUT := 0.55
const ROOT_SIDE := 0.95
const ROOT_UP := 0.4
## Where on a root you walk, measured out from the trunk's surface.
const WALK_OUT := 0.85
## The deck's inner edge is this far out from the trunk, so the roots fit
## inside the ring with headroom to spare.
const WELL := 2.6
const RAIL_HEIGHT := 1.0
## The walls you can't see on the railings are taller than a jump, so nobody
## tumbles off by accident; gaps in the railing are where you can jump down.
const WALL_HEIGHT := 1.7

const LIANAS := ["vegetation/liana_002", "vegetation/liana_006"]

## How it's built (see JungleLand.TREES): height, base/top trunk radius,
## deck (height of its floor), width (of the deck ring), climb ([top height
## of the first root, angle]), lookout ([floor height, angle the roots start
## at], a smaller ring higher up, reached from the deck), hut ([model, angle,
## size]), exits (angles of rope bridges), jump (angle of the gap to jump
## down from), roots (buttress roots on the ground), crowns ([[model,
## height], ...]) and seed.
var config := {}
var height := 24.0
var deck_y := 7.2
## Each climbing root, for tests and acorns: {"from", "to"} points on its top
## where you walk, in this node's space.
var steps: Array[Dictionary] = []
## The spot on the deck where the climb arrives.
var landing := Vector3.ZERO

var _base := 2.8
var _top := 1.8
var _rng := RandomNumberGenerator.new()
var _bark := SurfaceTool.new()
var _wood := SurfaceTool.new()
var _body: StaticBody3D


func setup(cfg: Dictionary) -> GiantTree:
	config = cfg
	height = cfg.get("height", 24.0)
	_base = cfg.get("base", 2.8)
	_top = cfg.get("top", 1.8)
	deck_y = cfg.get("deck", 7.2)
	_rng.seed = cfg.get("seed", 1)
	name = cfg.get("name", "GiantTree")
	return self


static func art_paths() -> Array:
	var out := []
	for model in LIANAS:
		out.append(FantasyLand.DIR + model)
	return out


func _ready() -> void:
	_body = StaticBody3D.new()
	_body.name = "Body"
	add_child(_body)
	_bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_trunk()
	_buttress_roots()
	var deck_outer := radius_at(deck_y) + WELL + float(config.get("width", 3.6))
	var exits: Array = config.get("exits", [])
	var outer_gaps := exits.map(func(a): return [deg_to_rad(a), 1.0])
	if config.has("jump"):
		outer_gaps.append([deg_to_rad(config["jump"]), 0.9])
	var inner_gaps := []
	if config.has("climb"):
		var c: Array = config["climb"]
		var end := _spiral(c[0], deck_y, deg_to_rad(c[1]))
		_landing(deck_y, end, radius_at(deck_y) + WELL)
		inner_gaps.append([end, 0.85])
		landing = _at(end, radius_at(deck_y) + WELL + 0.8, deck_y)
	if config.has("lookout"):
		# A plank from the deck's inner edge in to the trunk, then roots up.
		var start := deg_to_rad(config["lookout"][1])
		_landing(deck_y, start - deg_to_rad(8.0), radius_at(deck_y) + WELL)
		inner_gaps.append([start - deg_to_rad(8.0), 0.85])
	_deck(deck_y, deck_outer, inner_gaps, outer_gaps)
	if config.has("lookout"):
		var l: Array = config["lookout"]
		var end := _spiral(deck_y + 0.45, l[0], deg_to_rad(l[1]))
		var inner: float = radius_at(l[0]) + WELL
		_landing(l[0], end, inner)
		_deck(l[0], inner + 2.4, [[end, 0.85]], [])
		_flag(Vector3(0, l[0], 0), end + PI)
	_braces(deck_y, deck_outer)
	_branches()
	_finish_meshes()
	_hut(deck_outer)
	_crown()
	_lianas(deck_outer)


## The trunk's radius at a height: tapering up, and flaring out at the foot.
func radius_at(y: float) -> float:
	var t := clampf(y / height, 0.0, 1.0)
	return lerpf(_base, _top, t) + 1.1 * exp(-maxf(y, 0.0) / 1.2)


## A point on the deck's outer edge at `angle` (degrees), on its floor. Rope
## bridges start here.
func deck_edge(angle: float) -> Vector3:
	var outer := radius_at(deck_y) + WELL + float(config.get("width", 3.6))
	return _at(deg_to_rad(angle), outer, deck_y)


## Spots for acorns up in the tree: around the deck (not in the hut), on
## some of the roots on the way up, and on the lookout.
func acorn_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var inner := radius_at(deck_y) + WELL
	var mid := inner + float(config.get("width", 3.6)) * 0.45
	var hut: float = deg_to_rad(config["hut"][1]) if config.has("hut") else 999.0
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		if absf(angle_difference(a, hut)) > 0.6:
			out.append(_at(a, mid, deck_y))
	for i in range(1, steps.size(), 2):
		out.append(steps[i]["from"].lerp(steps[i]["to"], 0.5))
	if config.has("lookout"):
		var y: float = config["lookout"][0]
		for i in 4:
			out.append(_at(TAU * i / 4.0 + 0.5, radius_at(y) + WELL + 1.2, y))
	return out


func _at(angle: float, r: float, y: float) -> Vector3:
	return Vector3(cos(angle) * r, y, sin(angle) * r)


# --- Trunk and roots ----------------------------------------------------------------

func _trunk() -> void:
	var sides := 22
	var rings := int(height / 0.6) + 2
	var start: int = _bark.get_meta("count", 0)
	for i in rings:
		var y := lerpf(-0.6, height, float(i) / (rings - 1))
		var r := radius_at(y)
		for k in sides:
			var a := TAU * k / sides
			# Ridges of bark that wander a little as they go up.
			var ridge := sin(a * 9.0 + y * 0.22 + sin(y * 0.4) * 0.8)
			var rr := r * (1.0 + 0.045 * ridge)
			var shade := clampf(0.5 + 0.5 * ridge, 0.0, 1.0)
			var c := BARK_DARK.lerp(BARK, 0.55 + 0.45 * shade).lerp(BARK_LIGHT, 0.25 * shade)
			_bark.set_color(c)
			_bark.add_vertex(Vector3(cos(a) * rr, y, sin(a) * rr))
	for i in rings - 1:
		for k in sides:
			var a := start + i * sides + k
			var b := start + i * sides + (k + 1) % sides
			_quad(_bark, a, b, a + sides, b + sides)
	# Close the top (it's hidden in the crown).
	_bark.set_color(BARK)
	_bark.add_vertex(Vector3(0, height + 0.3, 0))
	var center := start + rings * sides
	_bark.set_meta("count", center + 1)
	var top := start + (rings - 1) * sides
	for k in sides:
		_bark.add_index(top + k)
		_bark.add_index(center)
		_bark.add_index(top + (k + 1) % sides)


## Big roots that spread from the foot of the trunk into the ground. With a
## climb, the first one is the way up: it leads to the first climbing root.
func _buttress_roots() -> void:
	var count: int = config.get("roots", 5)
	var entry := deg_to_rad(config["climb"][1]) - deg_to_rad(6.0) if config.has("climb") else -1.0
	var top_y: float = config["climb"][0] if config.has("climb") else 1.6
	for i in count:
		var a := entry + TAU * i / count if entry >= 0.0 else TAU * i / count + _rng.randf() * 0.4
		var is_entry := entry >= 0.0 and i == 0
		var reach := 6.8 if is_entry else _rng.randf_range(4.0, 6.0)
		var y0 := top_y if is_entry else _rng.randf_range(1.0, 2.2)
		var side := 0.95 if is_entry else _rng.randf_range(0.55, 0.75)
		var up := 0.5 if is_entry else 0.45
		var r0 := radius_at(y0) - 0.35
		var pts := PackedVector3Array()
		var sides := PackedFloat32Array()
		var ups := PackedFloat32Array()
		var n := 14
		for j in n:
			var t := float(j) / (n - 1)
			# An arch from the trunk down into the ground (a cubic curve in r, y).
			var r := _bezier(r0, r0 + reach * 0.3, r0 + reach * 0.65, r0 + reach, t)
			var y := _bezier(y0 - up, y0 - up, (y0 - up) * 0.35, -up * 0.9, t)
			var wobble := sin(t * 5.0 + i) * 0.08 if not is_entry else 0.0
			pts.append(_at(a + wobble, r, y))
			sides.append(lerpf(side, side * 0.45, t * t))
			ups.append(lerpf(up, up * 0.5, t))
		_tube(pts, sides, ups)


## Climbing roots from `from_top` (the top of the first one) up to `to_top`
## (the end of the last), starting at `angle` (radians). Returns the angle
## where the last one ends.
func _spiral(from_top: float, to_top: float, angle: float) -> float:
	var climb := to_top - from_top - ROOT_RISE
	var n := maxi(int(ceil(climb / MAX_STEP)) + 1, 1)
	var step := climb / maxf(n - 1, 1)
	var arc := deg_to_rad(ROOT_ARC)
	var per := deg_to_rad(ROOT_ARC + GAP_ARC)
	var end := angle
	for i in n:
		var a0 := angle + i * per
		var top0 := from_top + i * step
		_climb_root(a0, a0 + arc, top0, top0 + ROOT_RISE)
		var walk0 := _at(a0 + 0.06, radius_at(top0) + WALK_OUT, top0)
		var walk1 := _at(a0 + arc - 0.06, radius_at(top0 + ROOT_RISE) + WALK_OUT, top0 + ROOT_RISE)
		steps.append({"from": walk0, "to": walk1})
		end = a0 + arc
	return end


## One climbing root: it comes out of the trunk, runs around it rising
## gently, and goes back in. Its top is at `top0` at a0 and `top1` at a1.
func _climb_root(a0: float, a1: float, top0: float, top1: float) -> void:
	var tuck := deg_to_rad(9.0) # The part going into the trunk at each end.
	var pts := PackedVector3Array()
	var sides := PackedFloat32Array()
	var ups := PackedFloat32Array()
	var n := 16
	for j in n:
		var t := float(j) / (n - 1)
		var a := lerpf(a0 - tuck, a1 + tuck, t)
		# 0 at the ends (inside the trunk), 1 along the part you walk on.
		var k := clampf((a - (a0 - tuck)) / tuck, 0.0, 1.0) * clampf(((a1 + tuck) - a) / tuck, 0.0, 1.0)
		k = smoothstep(0.0, 1.0, k)
		var top := lerpf(top0, top1, clampf((a - a0) / (a1 - a0), 0.0, 1.0))
		var y := top - ROOT_UP
		var out := lerpf(-0.5, ROOT_OUT, k)
		pts.append(_at(a, radius_at(y) + out, y - (1.0 - k) * 0.25))
		sides.append(lerpf(0.55, ROOT_SIDE, k))
		ups.append(lerpf(0.3, ROOT_UP, k))
	_tube(pts, sides, ups)


## A few big branches near the top, holding up the crown.
func _branches() -> void:
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf_range(-0.3, 0.3)
		var y0 := height - _rng.randf_range(2.5, 6.0)
		var reach := _rng.randf_range(4.5, 7.0)
		var pts := PackedVector3Array()
		var sides := PackedFloat32Array()
		var ups := PackedFloat32Array()
		for j in 8:
			var t := j / 7.0
			var r := lerpf(radius_at(y0) - 0.4, radius_at(y0) + reach, t)
			pts.append(_at(a + sin(t * 3.0) * 0.15, r, y0 + sin(t * PI * 0.5) * 3.0))
			sides.append(lerpf(0.75, 0.25, t))
			ups.append(lerpf(0.75, 0.25, t))
		_tube(pts, sides, ups)


# --- The deck -----------------------------------------------------------------------

## A ring of planks around the trunk with its floor at `y`, from the well's
## edge out to `outer`, with railings on both edges. Gaps are [angle,
## half width in meters]: where the climb comes in, bridges and jump spots.
func _deck(y: float, outer: float, inner_gaps: Array, outer_gaps: Array) -> void:
	var inner := radius_at(y) + WELL
	var width := 0.46
	var rows := int(outer * 2.0 / width)
	for row in rows:
		var z := -outer + (row + 0.5) * width
		var hx := sqrt(maxf(outer * outer - z * z, 0.0))
		var c := PLANK.lerp(PLANK_LIGHT if row % 2 == 0 else PLANK_DARK, _rng.randf_range(0.15, 0.5))
		if absf(z) < inner:
			var hi := sqrt(inner * inner - z * z)
			_plank(Vector3(-hx, y, z), Vector3(-hi, y, z), width - 0.05, c)
			_plank(Vector3(hi, y, z), Vector3(hx, y, z), width - 0.05, c)
		else:
			_plank(Vector3(-hx, y, z), Vector3(hx, y, z), width - 0.05, c)
	# A beam around each edge.
	_ring(y - 0.18, outer, 0.22, 0.2, PLANK_DARK)
	_ring(y - 0.18, inner, 0.22, 0.2, PLANK_DARK)
	_railing(y, outer - 0.12, outer_gaps)
	_railing(y, inner + 0.12, inner_gaps)


## A plank (top at y) between two points on a row, `width` across.
func _plank(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var length := a.distance_to(b)
	if length < 0.2:
		return
	var jitter := _rng.randf_range(-0.06, 0.06)
	var center := (a + b) / 2.0 + Vector3(jitter, -0.08, 0)
	_box(_wood, Transform3D(Basis.IDENTITY, center), Vector3(length + 0.1, 0.16, width), color)
	_collide_box(Transform3D(Basis.IDENTITY, center), Vector3(length + 0.1, 0.16, width + 0.05))


## A beam bent around a circle, built from short straight pieces.
func _ring(y: float, r: float, w: float, h: float, color: Color) -> void:
	var count := int(TAU * r / 1.2) + 6
	for i in count:
		var a0 := TAU * i / count
		var a1 := TAU * (i + 1) / count
		_beam(_at(a0, r, y), _at(a1, r, y), Vector2(w, h), color)


## Posts and two rails around a circle of radius `r`, except at the gaps.
func _railing(y: float, r: float, gaps: Array) -> void:
	var count := int(TAU * r / 1.4) + 4
	for i in count:
		var a0 := TAU * i / count
		var a1 := TAU * (i + 1) / count
		var mid := (a0 + a1) / 2.0
		var open := false
		for gap in gaps:
			if absf(angle_difference(mid, gap[0])) * r < gap[1] + 0.7:
				open = true
		if open:
			continue
		var p0 := _at(a0, r, y)
		var p1 := _at(a1, r, y)
		for p in [p0, p1]:
			_box(_wood, Transform3D(Basis.IDENTITY, p + Vector3(0, RAIL_HEIGHT / 2.0, 0)),
					Vector3(0.14, RAIL_HEIGHT + 0.1, 0.14), PLANK_DARK)
		_beam(p0 + Vector3(0, RAIL_HEIGHT, 0), p1 + Vector3(0, RAIL_HEIGHT, 0), Vector2(0.12, 0.12), PLANK)
		_beam(p0 + Vector3(0, RAIL_HEIGHT * 0.5, 0), p1 + Vector3(0, RAIL_HEIGHT * 0.5, 0), Vector2(0.08, 0.08), PLANK)
		# The wall nobody sees: taller than a jump.
		var xform := _beam_transform(p0 + Vector3(0, WALL_HEIGHT / 2.0, 0), p1 + Vector3(0, WALL_HEIGHT / 2.0, 0))
		_collide_box(xform, Vector3(0.25, WALL_HEIGHT, p0.distance_to(p1) + 0.1))


## Planks from the climb's last root out to the deck's inner edge at `angle`.
func _landing(y: float, angle: float, inner: float) -> void:
	var from := radius_at(y) - 0.2
	var dir := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-dir.z, 0, dir.x)
	var rows := 4
	for i in rows:
		var offset := (i - (rows - 1) / 2.0) * 0.42
		var a := dir * from + side * offset + Vector3(0, y, 0)
		var b := dir * (inner + 0.3) + side * offset + Vector3(0, y, 0)
		var basis := Basis(side, Vector3.UP, -dir).orthonormalized()
		var center := (a + b) / 2.0 + Vector3(0, -0.08, 0)
		var c := PLANK.lerp(PLANK_LIGHT, _rng.randf_range(0.1, 0.5))
		_box(_wood, Transform3D(basis, center), Vector3(0.38, 0.16, a.distance_to(b)), c)
		_collide_box(Transform3D(basis, center), Vector3(0.43, 0.16, a.distance_to(b)))


## Diagonal beams from the trunk up to the underside of the deck.
func _braces(y: float, outer: float) -> void:
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var low := y - 3.2
		_beam(_at(a, radius_at(low) - 0.1, low), _at(a, outer * 0.85, y - 0.3), Vector2(0.28, 0.28), PLANK_DARK)


## A flag on a pole on the lookout.
func _flag(at: Vector3, angle: float) -> void:
	var r := radius_at(at.y) + WELL + 1.9
	var foot := _at(angle, r, at.y)
	_box(_wood, Transform3D(Basis.IDENTITY, foot + Vector3(0, 1.8, 0)), Vector3(0.14, 3.6, 0.14), PLANK_DARK)
	var flag := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.4, 1.0, 0.04)
	flag.mesh = prism
	flag.rotation_degrees.z = -90.0
	flag.position = foot + Vector3(0.7, 3.05, 0)
	flag.material_override = MeshUtil.material(Color("ff7a45"))
	add_child(flag)


# --- Models: hut, crown, lianas ----------------------------------------------------------

func _hut(outer: float) -> void:
	if not config.has("hut"):
		return
	var h: Array = config["hut"]
	var a := deg_to_rad(h[1])
	var inner := radius_at(deck_y) + WELL
	var spot := _at(a, (inner + outer) / 2.0 + 0.2, deck_y)
	var hut := Art.instance(FantasyLand.DIR + h[0])
	var box: AABB
	if hut:
		box = Art.bounds(hut)
		hut.scale = Vector3.ONE * float(h[2]) / maxf(box.size.x, box.size.z)
		hut.position = spot - Vector3(box.get_center().x, 0, box.get_center().z) * hut.scale.x
	else:
		# A little cabin of shapes.
		hut = Node3D.new()
		var s: float = h[2]
		MeshUtil.box(hut, Vector3(s * 0.8, s * 0.6, s * 0.7), Color("e8c99a"), Vector3(0, s * 0.3, 0))
		MeshUtil.cylinder(hut, 0.0, s * 0.62, s * 0.45, Color("d8553f"), Vector3(0, s * 0.82, 0))
		hut.position = spot
		box = AABB(Vector3(-s * 0.4, 0, -s * 0.35), Vector3(s * 0.8, s * 0.6, s * 0.7))
	# Its door faces along the deck, toward the way the climb goes around.
	hut.rotation.y = -a + float(config.get("hut_turn", 0.0))
	add_child(hut)
	var size := box.size * hut.scale.x * Vector3(0.8, 1.0, 0.8)
	var xform := Transform3D(Basis(Vector3.UP, hut.rotation.y), spot + Vector3(0, size.y / 2.0, 0))
	_collide_box(xform, size)


## The leafy crown: big trees from the Fantasy pack planted into the top of
## the trunk, so their branches and leaves look like the giant's own. The
## first stands in the middle; the rest lean out around it. Without the art,
## green balls.
func _crown() -> void:
	var crowns: Array = config.get("crowns", [])
	if crowns.is_empty() or not Art.has(FantasyLand.DIR + crowns[0][0]):
		for i in 6:
			var a := TAU * i / 6.0
			var r := 4.5 if i > 0 else 0.0
			MeshUtil.sphere(self, 4.0, Color("2f8f4a"), _at(a, r, height + 1.5 + (i % 2) * 1.5), Vector3(1.2, 0.8, 1.2))
		return
	for i in crowns.size():
		var c: Array = crowns[i]
		var crown := Art.instance(FantasyLand.DIR + c[0])
		var box := Art.bounds(crown)
		var size := float(c[1])
		crown.scale = Vector3.ONE * size / maxf(box.size.y, 0.01)
		var a := TAU * (i - 1) / maxf(crowns.size() - 1, 1) + _rng.randf() * 0.4
		# Planted so the leaves start around the top of the trunk; the ones
		# around the middle grow out of the trunk's side.
		var y := height - size * 0.5
		var r := 0.0 if i == 0 else radius_at(y) * 0.55
		crown.position = _at(a, r, y)
		crown.rotation.y = _rng.randf() * TAU
		add_child(crown)


## Leafy vines hanging from the deck's edge.
func _lianas(outer: float) -> void:
	if not Art.has(FantasyLand.DIR + LIANAS[0]):
		return
	for i in 9:
		var a := TAU * i / 9.0 + _rng.randf_range(-0.2, 0.2)
		var vine := Art.instance(FantasyLand.DIR + LIANAS[i % LIANAS.size()])
		var box := Art.bounds(vine)
		var length := _rng.randf_range(1.2, 2.8)
		vine.scale = Vector3(0.9, length / box.size.y, 0.9)
		# The model hangs down from its origin.
		vine.position = _at(a, outer - 0.1, deck_y - 0.25)
		vine.rotation.y = -a
		add_child(vine)
		FantasyLand._no_shadow(vine)


# --- Building meshes ----------------------------------------------------------------------

func _finish_meshes() -> void:
	var bark_mat := StandardMaterial3D.new()
	bark_mat.vertex_color_use_as_albedo = true
	bark_mat.vertex_color_is_srgb = true
	bark_mat.roughness = 0.9
	_bark.generate_normals()
	var bark := MeshInstance3D.new()
	bark.name = "Bark"
	bark.mesh = _bark.commit()
	bark.material_override = bark_mat
	add_child(bark)
	var shape := CollisionShape3D.new()
	shape.shape = bark.mesh.create_trimesh_shape()
	_body.add_child(shape)
	var wood_mat := bark_mat.duplicate() as StandardMaterial3D
	wood_mat.roughness = 0.8
	var wood := MeshInstance3D.new()
	wood.name = "Wood"
	wood.mesh = _wood.commit()
	wood.material_override = wood_mat
	add_child(wood)


## Adds a tube through `points` to the bark: an oval cross-section `sides`
## across the path and `ups` tall (half sizes, one per point), with closed
## ends. Tops come out a little lighter, as if worn by climbing.
func _tube(points: PackedVector3Array, sides: PackedFloat32Array, ups: PackedFloat32Array, ring := 12) -> void:
	_tube_into(_bark, points, sides, ups, ring, BARK)


static func _tube_into(st: SurfaceTool, points: PackedVector3Array, sides: PackedFloat32Array,
		ups: PackedFloat32Array, ring: int, color: Color) -> void:
	# SurfaceTool doesn't say how many vertices it has, so it's kept as a meta.
	var base: int = st.get_meta("count", 0)
	var n := points.size()
	for i in n:
		var t := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		var s := t.cross(Vector3.UP)
		if s.length() < 0.01:
			s = t.cross(Vector3.RIGHT)
		s = s.normalized()
		var u := s.cross(t).normalized()
		if u.y < 0.0:
			u = -u
			s = -s
		for k in ring:
			var a := TAU * k / ring
			var lift := maxf(sin(a), 0.0)
			st.set_color(color.lerp(BARK_LIGHT if color == BARK else color.lightened(0.2), lift * 0.45)
					.lerp(BARK_DARK if color == BARK else color.darkened(0.2), maxf(-sin(a), 0.0) * 0.4))
			st.add_vertex(points[i] + s * cos(a) * sides[i] + u * sin(a) * ups[i])
	for i in n - 1:
		for k in ring:
			var a := base + i * ring + k
			var b := base + i * ring + (k + 1) % ring
			_quad(st, a, b, a + ring, b + ring)
	# Rounded-off ends.
	var first := (points[0] - points[1]).normalized()
	var last := (points[n - 1] - points[n - 2]).normalized()
	st.set_color(color)
	st.add_vertex(points[0] + first * minf(sides[0], ups[0]) * 0.6)
	st.add_vertex(points[n - 1] + last * minf(sides[n - 1], ups[n - 1]) * 0.6)
	var cap0 := base + n * ring
	var cap1 := cap0 + 1
	var end := base + (n - 1) * ring
	for k in ring:
		st.add_index(base + (k + 1) % ring)
		st.add_index(cap0)
		st.add_index(base + k)
		st.add_index(end + k)
		st.add_index(cap1)
		st.add_index(end + (k + 1) % ring)
	st.set_meta("count", base + n * ring + 2)


## Two triangles between rings: a-b on one ring, c-d (above) on the next.
static func _quad(st: SurfaceTool, a: int, b: int, c: int, d: int) -> void:
	st.add_index(a)
	st.add_index(b)
	st.add_index(c)
	st.add_index(b)
	st.add_index(d)
	st.add_index(c)


## A straight beam from a to b, `size` (x: width, y: height) across.
func _beam(a: Vector3, b: Vector3, size: Vector2, color: Color) -> void:
	_box(_wood, _beam_transform(a, b), Vector3(size.x, size.y, a.distance_to(b) + size.x * 0.5), color)


## A transform at the middle of a-b whose -Z points from a to b.
static func _beam_transform(a: Vector3, b: Vector3) -> Transform3D:
	var dir := (b - a).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var x := up.cross(dir).normalized()
	var y := dir.cross(x).normalized()
	return Transform3D(Basis(x, y, -dir), (a + b) / 2.0)


## A flat-shaded box with one color (wood is drawn without indices, so each
## face keeps its own normal).
static func _box(st: SurfaceTool, xform: Transform3D, size: Vector3, color: Color) -> void:
	var h := size / 2.0
	var faces := [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var center := n * h
		var du := u * h
		var dv := v * h
		var corners := [center - du - dv, center - du + dv, center + du + dv, center + du - dv]
		var normal := (xform.basis * n).normalized()
		# Tops a touch lighter, undersides darker, so boxes read as solid.
		var c := color.lightened(0.08) if n == Vector3.UP else color.darkened(0.25) if n == Vector3.DOWN else color
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(normal)
			st.set_color(c)
			st.add_vertex(xform * corners[idx])


func _collide_box(xform: Transform3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = xform
	_body.add_child(shape)


static func _bezier(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
	var u := 1.0 - t
	return u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3
