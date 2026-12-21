class_name CarVisual
extends Node3D
## Leans the body, turns the front wheels and spins all four. Looks only, never affects driving.

@export_group("Parts")
## The part that leans and pitches.
@export var body: Node3D
## Front wheel mounts, turned by steering.
@export var front_mounts: Array[Node3D] = []
## Wheel meshes, spun by speed.
@export var wheels: Array[Node3D] = []

@export_group("Motion")
## Lean at full sideways load.
@export_range(0.0, 20.0, 0.5, "suffix:°") var lean: float = 6.0
## Nose dive under braking and lift under gas.
@export_range(0.0, 10.0, 0.5, "suffix:°") var pitch: float = 2.5
## How far the front wheels turn.
@export_range(0.0, 45.0, 1.0, "suffix:°") var wheel_angle: float = 24.0
## Extra body angle while sliding, so a slide reads clearly from behind.
@export_range(0.0, 30.0, 1.0, "suffix:°") var slide_angle: float = 8.0
## How quickly the body reacts, per second.
@export_range(1.0, 40.0, 0.5) var follow: float = 12.0
## Wheel radius, used for the spin speed.
@export_range(0.1, 1.0, 0.01, "suffix:m") var wheel_radius: float = 0.38

@onready var _car: Car = owner as Car


func _process(delta: float) -> void:
	var blend: float = 1.0 - exp(-follow * delta)
	var ratio: float = clampf(_car.speed_ratio(), 0.0, 1.0)
	var turn: float = _car.wheel()
	body.rotation.z = lerpf(body.rotation.z, deg_to_rad(lean) * turn * ratio, blend)
	body.rotation.x = lerpf(body.rotation.x, deg_to_rad(pitch) * (_car.throttle - _car.brake * 1.6), blend)
	body.rotation.y = lerpf(body.rotation.y, -deg_to_rad(slide_angle) * turn if _car.sliding else 0.0, blend)
	for mount: Node3D in front_mounts:
		mount.rotation.y = lerpf(mount.rotation.y, -deg_to_rad(wheel_angle) * turn, blend)
	for wheel: Node3D in wheels:
		wheel.rotate_object_local(Vector3.RIGHT, -_car.forward_speed / wheel_radius * delta)
