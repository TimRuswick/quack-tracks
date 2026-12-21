class_name BeatPulse
extends Node3D
## Makes a prop bounce to the player's track. The race calls beat() on everything in the "beat"
## group. For looks only.

## Growth at a full beat, as a share of the size.
@export_range(0.0, 0.5, 0.01) var grow: float = 0.06
## Jump at a full beat.
@export_range(0.0, 5.0, 0.05, "suffix:m") var hop: float = 0.0
## How quickly it settles, per second.
@export_range(1.0, 30.0, 0.5) var settle: float = 7.0
## Skips every other beat, so a crowd doesn't move as one.
@export var offbeat: bool = false

var _home: Transform3D
var _power: float = 0.0


func _ready() -> void:
	_home = transform
	add_to_group(&"beat")
	set_process(false)


func beat(index: int, power: float) -> void:
	if offbeat and index % 2 == 0:
		return
	_power = power
	set_process(true)


func _process(delta: float) -> void:
	_power *= exp(-settle * delta)
	if _power < 0.01:
		_power = 0.0
		set_process(false)
	var size: float = 1.0 + _power * grow
	transform = Transform3D(_home.basis.scaled_local(Vector3(1.0 + _power * grow * 0.4, size, 1.0 + _power * grow * 0.4)), _home.origin + Vector3.UP * _power * hop)
