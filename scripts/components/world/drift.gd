class_name Drift
extends Node3D
## Slowly flies a prop in a circle around where it was placed, or lets it bob in place.

## Size of the circle. 0 stays in place.
@export_range(0.0, 600.0, 1.0, "suffix:m") var radius: float = 0.0
## Seconds for one lap of the circle. Negative goes the other way.
@export_range(-600.0, 600.0, 1.0, "suffix:s") var lap_time: float = 90.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var bob: float = 0.6
@export_range(0.5, 60.0, 0.5, "suffix:s") var bob_time: float = 5.0
## Where on the circle it starts, 0 to 1.
@export_range(0.0, 1.0, 0.01) var start: float = 0.0

var _home: Transform3D
var _time: float = 0.0


func _ready() -> void:
	_home = transform
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	_time += delta
	var at: Vector3 = _home.origin + Vector3.UP * sin(_time * TAU / bob_time) * bob
	if radius <= 0.0:
		position = at
		return
	var angle: float = (_time / lap_time + start) * TAU
	var spin: Basis = Basis(Vector3.UP, -angle + (PI if lap_time > 0.0 else 0.0))
	transform = Transform3D(spin * _home.basis, at + Vector3(cos(angle), 0.0, sin(angle)) * radius)
