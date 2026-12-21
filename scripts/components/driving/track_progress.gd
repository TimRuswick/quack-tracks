class_name TrackProgress
extends Node
## Measures how far the car above it has driven. Driving backwards over the line takes the lap
## away again, so laps can't be farmed.

## A lap was finished. lap is the number of laps done.
signal lap_done(lap: int)

@export var track: Track

## Distance driven since the start line, in meters. Below 0 on the grid.
var distance: float = 0.0
## Laps finished.
var laps_done: int = 0

var _last: float = 0.0

@onready var _car: Car = get_parent() as Car


## Call after placing the car on the grid.
func restart() -> void:
	_last = track.offset_of(_car.global_position)
	distance = _last if _last < track.length() * 0.5 else _last - track.length()
	laps_done = 0


func _physics_process(_delta: float) -> void:
	var length: float = track.length()
	var now: float = track.offset_of(_car.global_position)
	distance += wrapf(now - _last, -length * 0.5, length * 0.5)
	_last = now
	var done: int = int(floorf(distance / length))
	if done > laps_done:
		laps_done = done
		lap_done.emit(done)


## Puts the car back on the center line, facing the right way, at a standstill.
func back_on_track() -> void:
	var at: Transform3D = track.frame(_last)
	at.origin += Vector3.UP * 0.1
	_car.place(at)
