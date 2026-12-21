class_name Game
extends Node
## The whole loop: pick a car, write its track, race to it, then race again or write a new one.
## Both screens stay loaded and swap with a straight cut.

## Frames each screen is drawn behind the cover at startup, so the first race and the first visit
## to the studio don't stutter while the graphics card prepares them.
@export_range(1, 30) var warm_up_frames: int = 4

## On once the garage can be used.
var is_warm: bool = false

var _car: CarDef
var _track: RapTrack

@onready var _garage: Garage = %Garage
@onready var _race: Race = %Race


func _ready() -> void:
	_garage.car_picked.connect(_on_car_picked)
	_garage.track_ready.connect(_on_track_ready)
	_garage.back_chosen.connect(_to_day)
	_race.night_chosen.connect(_to_night)
	_race.garage_chosen.connect(_to_day)
	_warm_up()


## Draws a real race and the studio once, unseen and unheard.
func _warm_up() -> void:
	AudioServer.set_bus_mute(0, true)
	_car = _garage.cars[0]
	_track = RapTrack.new()
	_track.beat = _garage.beats[0]
	_start_race()
	var particles: Array[Node] = _race.find_children("*", "CPUParticles3D", true, false)
	for each: CPUParticles3D in particles:
		each.emitting = true
	await _frames(warm_up_frames)
	for each: CPUParticles3D in particles:
		each.restart()
		each.emitting = false
	_to_night()
	await _frames(warm_up_frames)
	_to_day()
	AudioServer.set_bus_mute(0, false)
	(%Cover as CanvasLayer).hide()
	is_warm = true


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _input(event: InputEvent) -> void:
	ButtonPrompt.note(event)


func _to_day() -> void:
	_show_garage(true)
	_garage.show_day()


func _to_night() -> void:
	_race.stop()
	_show_garage(true)
	_garage.show_night(_car)


func _on_car_picked(def: CarDef) -> void:
	_car = def
	_to_night()


func _on_track_ready(track: RapTrack) -> void:
	_track = track
	_start_race()


func _start_race() -> void:
	_garage.stop()
	_show_garage(false)
	var rivals: Array[CarDef] = _garage.cars.filter(func(def: CarDef) -> bool: return def != _car)
	_race.camera.make_current()
	_race.begin(_car, rivals, _track)


func _show_garage(on: bool) -> void:
	_garage.visible = on
	(_garage.get_node(^"%Ui") as CanvasLayer).visible = on
	_garage.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	_race.visible = not on
	(_race.get_node(^"%Hud") as CanvasLayer).visible = not on
	_race.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_PAUSABLE
