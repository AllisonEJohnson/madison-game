class_name RopeBridge
extends Node3D
## A rope bridge between two tree house decks in Canopy Cove: planks hanging
## in a gentle dip between rope handrails, with posts at each end. Walls you
## can't see along the sides keep anyone from falling off.
##
## `from` and `to` are the bridge's ends on the decks' floors, in the parent's
## space; the bridge reaches a little past each so it overlaps the deck.

const WIDTH := 1.6
## How far the middle hangs below a straight line.
const SAG := 0.45
const RAIL := 1.0
const OVERLAP := 0.5

var from := Vector3.ZERO
var to := Vector3.ZERO
## Where you walk across, for tests: points on the planks' tops, end to end.
var path: Array[Vector3] = []

var _wood := SurfaceTool.new()
var _rope := SurfaceTool.new()
var _body: StaticBody3D


func setup(start: Vector3, end: Vector3) -> RopeBridge:
	var dir := (end - start).normalized()
	from = start - dir * OVERLAP
	to = end + dir * OVERLAP
	name = "RopeBridge"
	return self


## The plank top at `t` (0 at `from`, 1 at `to`).
func point(t: float) -> Vector3:
	return from.lerp(to, t) - Vector3(0, SAG * 4.0 * t * (1.0 - t), 0)


func _ready() -> void:
	_body = StaticBody3D.new()
	add_child(_body)
	_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rope.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := from.distance_to(to)
	var flat := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	var side := flat.cross(Vector3.UP).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(length * 1000.0)
	# Planks across, with small gaps.
	var count := int(length / 0.46)
	for i in count:
		var t := (i + 0.5) / count
		var a := point(maxf(t - 0.01, 0.0))
		var b := point(minf(t + 0.01, 1.0))
		var xform := GiantTree._beam_transform(a, b)
		xform.origin = point(t) - xform.basis.y * 0.07
		var c := GiantTree.PLANK.lerp(GiantTree.PLANK_LIGHT if i % 2 == 0 else GiantTree.PLANK_DARK,
				rng.randf_range(0.1, 0.45))
		GiantTree._box(_wood, xform, Vector3(WIDTH + rng.randf_range(-0.08, 0.08), 0.14, 0.4), c)
	# Two long boards under the planks' ends, and the floor you walk on.
	var pieces := maxi(int(length / 1.5), 2)
	for i in pieces:
		var a := point(float(i) / pieces)
		var b := point(float(i + 1) / pieces)
		for s: float in [-1.0, 1.0]:
			GiantTree._box(_wood, _along(a, b, side * s * (WIDTH / 2.0 - 0.12) + Vector3(0, -0.2, 0)),
					Vector3(0.14, 0.14, a.distance_to(b) + 0.05), GiantTree.PLANK_DARK)
		_collide(_along(a, b, Vector3(0, -0.15, 0)), Vector3(WIDTH, 0.3, a.distance_to(b) + 0.08))
		# Side walls, taller than a jump.
		for s: float in [-1.0, 1.0]:
			_collide(_along(a, b, side * s * (WIDTH / 2.0 + 0.1) + Vector3(0, 0.85, 0)),
					Vector3(0.2, 1.7, a.distance_to(b) + 0.08))
	for i in pieces + 1:
		path.append(point(float(i) / pieces))
	# Posts at both ends, and ropes: a handrail and a lower rope on each side,
	# tied down to the planks now and then.
	for end in [from + flat * 0.35, to - flat * 0.35]:
		for s: float in [-1.0, 1.0]:
			var foot: Vector3 = end + side * s * (WIDTH / 2.0 + 0.05)
			GiantTree._box(_wood, Transform3D(Basis.IDENTITY, foot + Vector3(0, (RAIL + 0.35) / 2.0 - 0.2, 0)),
					Vector3(0.2, RAIL + 0.55, 0.2), GiantTree.PLANK_DARK)
	var samples := maxi(int(length / 0.6), 6)
	for s: float in [-1.0, 1.0]:
		for height: float in [RAIL, RAIL * 0.5]:
			var pts := PackedVector3Array()
			for i in samples + 1:
				var t := float(i) / samples
				# Ropes dip a little more than the planks.
				pts.append(point(t) + side * s * (WIDTH / 2.0 + 0.05) + Vector3(0, height - 0.15 * 4.0 * t * (1.0 - t), 0))
			_rope_line(pts, 0.045)
		for i in range(1, samples):
			if i % 2 == 0:
				var t := float(i) / samples
				var foot := point(t) + side * s * (WIDTH / 2.0 + 0.05)
				_rope_line(PackedVector3Array([foot, foot + Vector3(0, RAIL - 0.15 * 4.0 * t * (1.0 - t), 0)]), 0.03)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	var wood := MeshInstance3D.new()
	wood.mesh = _wood.commit()
	wood.material_override = mat
	add_child(wood)
	_rope.generate_normals()
	var rope := MeshInstance3D.new()
	rope.mesh = _rope.commit()
	rope.material_override = mat
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rope)


## A transform halfway along a-b (moved by `offset`), facing from a to b.
static func _along(a: Vector3, b: Vector3, offset: Vector3) -> Transform3D:
	var xform := GiantTree._beam_transform(a, b)
	xform.origin += offset
	return xform


func _rope_line(pts: PackedVector3Array, radius: float) -> void:
	var r := PackedFloat32Array()
	r.resize(pts.size())
	r.fill(radius)
	GiantTree._tube_into(_rope, pts, r, r, 6, GiantTree.ROPE)


func _collide(xform: Transform3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = xform
	_body.add_child(shape)
