class_name CarVisual
extends Node3D
## One car's looks. Leans the body, turns and spins the wheels, and bobs the duck's head.
## Never affects driving.

@export_group("Parts")
## The body. The duck is part of it, so it leans too.
@export var body: Node3D
@export var duck_head: Node3D
@export var front_wheels: Array[Node3D] = []
@export var rear_wheels: Array[Node3D] = []

@export_group("Motion")
## Lean at full steering and top speed.
@export_range(0.0, 20.0, 0.5, "suffix:°") var lean: float = 5.0
## Nose dive under braking and lift under gas.
@export_range(0.0, 10.0, 0.5, "suffix:°") var pitch: float = 2.0
## How far the front wheels turn.
@export_range(0.0, 45.0, 1.0, "suffix:°") var wheel_angle: float = 24.0
## Extra body angle while sliding, so a slide reads clearly from behind.
@export_range(0.0, 30.0, 1.0, "suffix:°") var slide_angle: float = 9.0
## How quickly the body reacts, per second.
@export_range(1.0, 40.0, 0.5) var follow: float = 12.0
@export_range(0.1, 1.0, 0.01, "suffix:m") var wheel_radius: float = 0.38

@export_group("Duck")
## How far the head turns into a corner.
@export_range(0.0, 60.0, 1.0, "suffix:°") var look_angle: float = 28.0
## How deep a full-strength nod goes.
@export_range(0.0, 60.0, 1.0, "suffix:°") var nod_angle: float = 20.0
## How quickly a nod springs back, per second.
@export_range(1.0, 40.0, 0.5) var nod_return: float = 9.0

## The car to show. Empty in the garage, where the car stands still.
var car: Car

var _spin: float = 0.0
var _wheel: float = 0.0
var _nod: float = 0.0


## Nods the duck's head. strength 1 is a full headbang.
func nod(strength: float) -> void:
	_nod = maxf(_nod, strength * JuiceSettings.current().intensity)


func _process(delta: float) -> void:
	var blend: float = 1.0 - exp(-follow * delta)
	_nod *= exp(-nod_return * delta)
	if car != null:
		var turn: float = car.wheel()
		var ratio: float = clampf(car.speed_ratio(), 0.0, 1.0)
		_wheel = lerpf(_wheel, turn, blend)
		body.rotation.z = lerpf(body.rotation.z, deg_to_rad(lean) * turn * ratio, blend)
		body.rotation.x = lerpf(body.rotation.x, deg_to_rad(pitch) * (car.throttle - car.brake * 1.6), blend)
		rotation.y = lerpf(rotation.y, -deg_to_rad(slide_angle) * turn if car.sliding else 0.0, blend)
		_spin = wrapf(_spin - car.forward_speed / wheel_radius * delta, -PI, PI)
		var spun: Basis = Basis(Vector3.RIGHT, _spin)
		for wheel: Node3D in rear_wheels:
			wheel.basis = spun
		for wheel: Node3D in front_wheels:
			wheel.basis = Basis(Vector3.UP, -deg_to_rad(wheel_angle) * _wheel) * spun
	duck_head.rotation = Vector3(-deg_to_rad(nod_angle) * _nod, -deg_to_rad(look_angle) * _wheel, 0.0)
