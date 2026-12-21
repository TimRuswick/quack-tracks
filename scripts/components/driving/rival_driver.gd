class_name RivalDriver
extends Node
## Drives the car above it around the track, with the same controls the player has.

@export var progress: TrackProgress

@export_group("Skill")
## Corner speed as a share of the fastest the car could manage. Lower is easier to beat.
@export_range(0.5, 1.0, 0.01) var skill: float = 0.9
## Place on the road, measured from the center. Keeps rivals out of each other's way.
@export_range(-5.0, 5.0, 0.1, "suffix:m") var lane: float = 0.0

@export_group("Looking ahead")
## Steering looks this far ahead at a standstill.
@export_range(1.0, 30.0, 0.5, "suffix:m") var look_base: float = 6.0
## And this much further for every m/s of speed.
@export_range(0.0, 1.0, 0.01, "suffix:s") var look_time: float = 0.3
## Share of the brakes it plans with. Lower brakes earlier.
@export_range(0.1, 1.0, 0.05) var brake_plan: float = 0.7

## Off hands the car to another driver. Turning it off lets go of the controls once.
var enabled: bool = true:
	set(value):
		enabled = value
		if not value and is_node_ready():
			_let_go()

var _plan: PackedFloat32Array = PackedFloat32Array()
var _step: float = 1.0

@onready var _car: Car = get_parent() as Car


## Works out the best speed for every part of the lap. Call once the car and track are set.
func plan() -> void:
	var length: float = progress.track.length()
	var count: int = int(length / 4.0)
	_step = length / count
	_plan.resize(count)
	for i: int in count:
		_plan[i] = _corner_speed(progress.track.radius_at(i * _step)) * skill
	# Slow down early enough for the next corner. Two rounds, so the lap's end sees its start.
	for i: int in range(count * 2 - 1, -1, -1):
		var next: float = _plan[(i + 1) % count]
		_plan[i % count] = minf(_plan[i % count], sqrt(next * next + 2.0 * _car.def.braking * brake_plan * _step))


## Fastest speed at which the car can still turn on this radius.
func _corner_speed(radius: float) -> float:
	var best: float = 8.0
	while best < _car.def.top_speed * 1.3 and best / _car.def.turn_limit(best) < radius:
		best += 0.5
	return best


func _physics_process(_delta: float) -> void:
	if not enabled or _plan.is_empty():
		return
	var here: float = progress.distance
	var speed: float = maxf(_car.forward_speed, 1.0)
	var look: float = look_base + speed * look_time
	var goal_frame: Transform3D = progress.track.frame(here + look)
	var goal: Vector3 = _car.to_local(goal_frame.origin + goal_frame.basis.x * lane)
	var angle: float = atan2(goal.x, -goal.z)
	var turn: float = 2.0 * speed * sin(angle) / maxf(Vector2(goal.x, goal.z).length(), 1.0)
	_car.steer = clampf(turn / maxf(_car.def.turn_limit(speed), 0.01), -1.0, 1.0)

	var want: float = _plan[int(fposmod(here + speed * 0.05, progress.track.length()) / _step) % _plan.size()]
	_car.throttle = 1.0 if speed < want else 0.0
	_car.brake = clampf((speed - want) / 4.0, 0.0, 1.0) if speed > want + 0.5 else 0.0


func _let_go() -> void:
	_car.throttle = 0.0
	_car.brake = 0.0
	_car.steer = 0.0
