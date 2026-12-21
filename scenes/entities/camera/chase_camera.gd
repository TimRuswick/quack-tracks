class_name ChaseCamera
extends Camera3D
## Follows a car from behind. Steady side to side so corners are easy to judge.

## The car to follow.
@export var car: Car

@export_group("Framing")
## Distance behind the car.
@export_range(2.0, 20.0, 0.1, "suffix:m") var distance: float = 6.4
## Height above the car.
@export_range(0.5, 12.0, 0.1, "suffix:m") var height: float = 2.9
## How far ahead of the car it looks.
@export_range(0.0, 20.0, 0.1, "suffix:m") var look_ahead: float = 5.0
## Height of the point it looks at.
@export_range(0.0, 5.0, 0.1, "suffix:m") var look_height: float = 1.0

@export_group("Motion")
## How quickly it swings around behind the car, per second.
@export_range(0.5, 30.0, 0.5) var turn_follow: float = 7.0
## Extra distance at top speed.
@export_range(0.0, 5.0, 0.1, "suffix:m") var speed_pullback: float = 0.9
## View angle at a standstill and at top speed.
@export_range(30.0, 120.0, 1.0, "suffix:°") var slow_fov: float = 62.0
@export_range(30.0, 120.0, 1.0, "suffix:°") var fast_fov: float = 78.0
## Extra view angle while boosting.
@export_range(0.0, 40.0, 1.0, "suffix:°") var boost_fov: float = 12.0
## How quickly the view angle and pullback change, per second.
@export_range(0.5, 30.0, 0.5) var speed_follow: float = 5.0

var _yaw: float = 0.0
var _pull: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if car != null:
		snap()


## Jumps straight behind the car. Call after placing the car.
func snap() -> void:
	_yaw = car.global_rotation.y
	_pull = 0.0
	fov = slow_fov
	_aim(car.global_transform)


func _process(delta: float) -> void:
	if car == null:
		return
	var at: Transform3D = car.get_global_transform_interpolated()
	_yaw = lerp_angle(_yaw, at.basis.get_euler().y, 1.0 - exp(-turn_follow * delta))
	var ratio: float = clampf(car.speed_ratio(), 0.0, 1.0)
	var blend: float = 1.0 - exp(-speed_follow * delta)
	_pull = lerpf(_pull, ratio * speed_pullback, blend)
	fov = lerpf(fov, lerpf(slow_fov, fast_fov, ratio) + (boost_fov if car.boosting else 0.0), blend)
	_aim(at)


func _aim(at: Transform3D) -> void:
	var back: Vector3 = Basis(Vector3.UP, _yaw).z
	global_position = at.origin + back * (distance + _pull) + Vector3.UP * height
	look_at(at.origin - back * look_ahead + Vector3.UP * look_height)
