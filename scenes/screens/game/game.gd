class_name Game
extends Node
## The whole loop: morning garage, race, night studio, race again. Both screens stay loaded and
## swap with a straight cut.

## The beat for the first race, before the player has made a track. It has no hook, so no boost.
@export var first_beat: BeatDef

var _car: CarDef
var _track: RapTrack

@onready var _garage: Garage = %Garage
@onready var _race: Race = %Race


func _ready() -> void:
	_track = RapTrack.new()
	_track.beat = first_beat
	_garage.car_picked.connect(_on_car_picked)
	_garage.track_ready.connect(_on_track_ready)
	_race.night_chosen.connect(_to_night)
	_race.garage_chosen.connect(_to_day)
	_to_day()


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
	_start_race()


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
