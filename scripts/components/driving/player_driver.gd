class_name PlayerDriver
extends Node
## Feeds the player's stick, triggers or keys into the car above it.

## Shapes the stick: above 1 gives finer control near the center.
@export_range(1.0, 3.0, 0.05) var stick_curve: float = 1.6

## Off during the countdown and after the finish.
var enabled: bool = true

@onready var _car: Car = get_parent() as Car


func _physics_process(_delta: float) -> void:
	if not enabled:
		_car.throttle = 0.0
		_car.steer = 0.0
		_car.brake = 0.0
		return
	var raw: float = Input.get_axis(&"steer_left", &"steer_right")
	_car.steer = signf(raw) * pow(absf(raw), stick_curve)
	_car.throttle = Input.get_action_strength(&"accelerate")
	_car.brake = Input.get_action_strength(&"brake")
