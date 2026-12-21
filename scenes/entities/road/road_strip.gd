@tool
class_name RoadStrip
extends SurfaceBody
## A strip of ground or wall that follows a path: road, kerb, mud, water, barrier.
## Move the path's points in the editor and every strip on it rebuilds.

## The path to follow.
@export var path: Path3D:
	set(value):
		path = value
		_queue()

@export_group("Shape")
## Where along the path it starts.
@export_range(0.0, 5000.0, 0.5, "or_greater", "suffix:m") var from_m: float = 0.0:
	set(value):
		from_m = value
		_queue()
## Where along the path it ends. 0 means the end of the path.
@export_range(0.0, 5000.0, 0.5, "or_greater", "suffix:m") var to_m: float = 0.0:
	set(value):
		to_m = value
		_queue()
## Left edge, measured from the path. Negative is left.
@export_range(-60.0, 60.0, 0.1, "suffix:m") var left: float = -7.0:
	set(value):
		left = value
		_queue()
## Right edge, measured from the path. Ignored by walls, which stand on the left edge.
@export_range(-60.0, 60.0, 0.1, "suffix:m") var right: float = 7.0:
	set(value):
		right = value
		_queue()
## Height above the path. Small steps stop overlapping strips from flickering.
@export_range(-5.0, 5.0, 0.01, "suffix:m") var lift: float = 0.04:
	set(value):
		lift = value
		_queue()
## Above 0 makes an upright wall this tall instead of flat ground.
@export_range(0.0, 10.0, 0.1, "suffix:m") var wall_height: float = 0.0:
	set(value):
		wall_height = value
		_queue()
## Length of each piece. Shorter follows tight corners more closely.
@export_range(0.5, 20.0, 0.5, "suffix:m") var step: float = 2.0:
	set(value):
		step = value
		_queue()

@export_group("Look")
## Off for thin walls, which would otherwise draw stripes of shadow on themselves.
@export var casts_shadow: bool = true:
	set(value):
		casts_shadow = value
		_queue()
@export var material: Material:
	set(value):
		material = value
		_queue()

var _queued: bool = false


func _ready() -> void:
	if Engine.is_editor_hint() and path != null and not path.curve_changed.is_connected(_queue):
		path.curve_changed.connect(_queue)
	rebuild()


func _queue() -> void:
	if not _queued and is_node_ready():
		_queued = true
		rebuild.call_deferred()


func rebuild() -> void:
	_queued = false
	var mesh_node: MeshInstance3D = %Mesh
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shape_node: CollisionShape3D = %Shape
	if path == null or path.curve == null or path.curve.point_count < 2:
		mesh_node.mesh = null
		shape_node.shape = null
		return
	var curve: Curve3D = path.curve
	var end: float = curve.get_baked_length() if to_m <= 0.0 else minf(to_m, curve.get_baked_length())
	var pieces: int = maxi(int(ceilf((end - from_m) / step)), 1)
	var points: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for i: int in pieces + 1:
		var at: float = lerpf(from_m, end, float(i) / pieces)
		var frame: Transform3D = Track.frame_at(curve, at)
		var base: Vector3 = frame.origin + Vector3.UP * lift
		if wall_height > 0.0:
			points.append(base + frame.basis.x * left)
			points.append(points[-1] + Vector3.UP * wall_height)
			var facing: Vector3 = -frame.basis.x * signf(left)
			normals.append(facing)
			normals.append(facing)
		else:
			points.append(base + frame.basis.x * left)
			points.append(base + frame.basis.x * right)
			normals.append(Vector3.UP)
			normals.append(Vector3.UP)
		# UVs are in meters: x across, y along.
		uvs.append(Vector2(0.0, at))
		uvs.append(Vector2(wall_height if wall_height > 0.0 else right - left, at))
		if i < pieces:
			var a: int = i * 2
			indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	mesh_node.mesh = mesh
	var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	shape.backface_collision = true
	shape_node.shape = shape
