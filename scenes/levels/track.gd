class_name Track
extends Node3D
## A circuit. The center line is a closed Path3D that starts and ends at the finish line.

## The center line.
@export var path: Path3D
## Laps in a race.
@export_range(1, 20) var laps: int = 3
## Grid places, first to last. Cars start on these markers.
@export var grid: Array[Marker3D] = []


## Position and heading on a curve: -Z points along it, X to the right.
static func frame_at(curve: Curve3D, at: float) -> Transform3D:
	var length: float = curve.get_baked_length()
	var here: Vector3 = curve.sample_baked(clampf(at, 0.0, length))
	var before: Vector3 = curve.sample_baked(clampf(at - 0.5, 0.0, length))
	var after: Vector3 = curve.sample_baked(clampf(at + 0.5, 0.0, length))
	var ahead: Vector3 = (after - before).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP).normalized()
	return Transform3D(Basis(side, side.cross(ahead), -ahead), here)


func length() -> float:
	return path.curve.get_baked_length()


## Global frame on the center line. Distances past the finish wrap around.
func frame(at: float) -> Transform3D:
	return path.global_transform * frame_at(path.curve, fposmod(at, length()))


## Distance along the lap of the center line point nearest to a global position.
func offset_of(point: Vector3) -> float:
	return path.curve.get_closest_offset(path.to_local(point))


## Radius of the corner at a distance along the lap.
func radius_at(at: float) -> float:
	var a: Vector3 = -frame(at - 4.0).basis.z
	var b: Vector3 = -frame(at + 4.0).basis.z
	return 8.0 / maxf(a.angle_to(b), 0.0001)
