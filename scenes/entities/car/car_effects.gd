class_name CarEffects
extends Node3D
## Smoke, spray, flames and engine sound for the car above it. Looks and sound only.

@export_group("Engine")
## Engine pitch at a standstill and at top speed.
@export_range(0.1, 4.0, 0.05) var idle_pitch: float = 0.7
@export_range(0.1, 4.0, 0.05) var top_pitch: float = 2.1
## Extra pitch while boosting.
@export_range(0.0, 2.0, 0.05) var boost_pitch: float = 0.35
## How quickly the pitch follows the speed, per second.
@export_range(1.0, 40.0, 0.5) var pitch_follow: float = 9.0
## Engine volume with the gas held and let go.
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var gas_volume: float = -15.0
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var coast_volume: float = -21.0

@export_group("Spray")
## Speed, as a share of top speed, below which the ground throws nothing up.
@export_range(0.0, 1.0, 0.05) var spray_from: float = 0.15
## Size of the biggest bits on ground with the least and the most spray.
@export_range(0.05, 2.0, 0.01, "suffix:m") var spray_small: float = 0.16
@export_range(0.05, 2.0, 0.01, "suffix:m") var spray_big: float = 0.5

var _spray_now: bool = false

@onready var _car: Car = get_parent() as Car
@onready var _smoke: CPUParticles3D = %Smoke
@onready var _spray: CPUParticles3D = %Spray
@onready var _flames: Array[CPUParticles3D] = [%FlameL, %FlameR]
@onready var _feathers: CPUParticles3D = %Feathers
@onready var _skids: SkidMarks = %Skids
@onready var _engine: AudioStreamPlayer3D = %Engine


func _ready() -> void:
	_car.slide_changed.connect(func(on: bool) -> void: _smoke.emitting = on)
	_car.boost_changed.connect(func(on: bool) -> void:
		for flame: CPUParticles3D in _flames:
			flame.emitting = on
		if on:
			_feathers.restart())
	_car.surface_changed.connect(_on_surface_changed)


func start_engine() -> void:
	_engine.play()


## Turns everything off, for restarts and hidden screens.
func stop() -> void:
	_engine.stop()
	_smoke.emitting = false
	_spray.emitting = false
	_spray_now = false
	_skids.clear()


func _on_surface_changed(surface: SurfaceDef) -> void:
	_spray.color = surface.color
	_spray.scale_amount_max = lerpf(spray_small, spray_big, surface.spray)


func _process(delta: float) -> void:
	var ratio: float = _car.speed_ratio()
	var spray: bool = _car.surface.spray > 0.0 and ratio > spray_from
	if spray != _spray_now:
		_spray_now = spray
		_spray.emitting = spray
	if _engine.playing:
		var pitch: float = lerpf(idle_pitch, top_pitch, ratio) + (boost_pitch if _car.boosting else 0.0)
		var blend: float = 1.0 - exp(-pitch_follow * delta)
		_engine.pitch_scale = lerpf(_engine.pitch_scale, pitch, blend)
		_engine.volume_db = lerpf(_engine.volume_db, gas_volume if _car.throttle > 0.1 else coast_volume, blend)
