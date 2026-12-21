class_name Garage
extends Node3D
## The garage. With the lights on it's where you pick a car, with them off it's the studio.

## A car was picked.
signal car_picked(def: CarDef)
## The track is finished and the player wants to race with it.
signal track_ready(track: RapTrack)
## The player left the studio to pick another car.
signal back_chosen

const VERSE_LINES: int = 4

## The cars on show, left to right.
@export var cars: Array[CarDef] = []
## The beats to choose from.
@export var beats: Array[BeatDef] = []
@export var rap: RapPlayer

@export_group("Day")
## Where each car stands.
@export var stands: Array[Node3D] = []
## Turning speed of the car being looked at.
@export_range(0.0, 180.0, 1.0, "suffix:°/s") var show_speed: float = 38.0
## How far the car being looked at rolls forward.
@export_range(0.0, 3.0, 0.1, "suffix:m") var show_step: float = 1.3
## How quickly cars move to their place, per second.
@export_range(1.0, 30.0, 0.5) var show_follow: float = 10.0

var _visuals: Array[CarVisual] = []
var _looking_at: int = 0
var _night: bool = false
var _track: RapTrack = RapTrack.new()
var _singer: CarVisual

@onready var _day_ui: Control = %DayUi
@onready var _night_ui: StudioPanel = %Studio


func _ready() -> void:
	for i: int in cars.size():
		var visual: CarVisual = cars[i].model.instantiate() as CarVisual
		stands[i].add_child(visual)
		_visuals.append(visual)
		var card: CarCard = %CarCards.get_child(i) as CarCard
		card.def = cars[i]
		card.focus_entered.connect(_look_at.bind(i))
		card.pressed.connect(func() -> void: car_picked.emit(cars[i]))
	_night_ui.setup(beats, rap)
	_night_ui.done.connect(func(track: RapTrack) -> void: track_ready.emit(track))
	_night_ui.back_chosen.connect(func() -> void: back_chosen.emit())
	(%QuitButton as Button).pressed.connect(func() -> void: get_tree().quit())
	_night_ui.reacted.connect(func(power: float) -> void: _singer.nod(power))
	rap.beat_hit.connect(func(index: int) -> void:
		if _singer != null:
			_singer.nod(0.7 if index % 2 == 1 else 0.4))


## Three cars to choose from.
func show_day() -> void:
	_set_night(false)
	rap.stop()
	_singer = null
	for visual: CarVisual in _visuals:
		visual.show()
	(%CarCards.get_child(_looking_at) as Control).grab_focus()


## The night: the chosen car's duck at the microphone.
func show_night(def: CarDef) -> void:
	_set_night(true)
	var index: int = cars.find(def)
	for i: int in _visuals.size():
		_visuals[i].visible = i == index
	_singer = _visuals[index]
	var parent: Node3D = stands[index]
	parent.position = (%NightStand as Node3D).position
	parent.rotation = (%NightStand as Node3D).rotation
	_night_ui.open()


func stop() -> void:
	rap.stop()


func _set_night(night: bool) -> void:
	_night = night
	_day_ui.visible = not night
	_night_ui.visible = night
	(%DayLight as Node3D).visible = not night
	(%NightLight as Node3D).visible = night
	(%Microphone as Node3D).visible = night
	((%NightCamera if night else %DayCamera) as Camera3D).make_current()


func _look_at(index: int) -> void:
	_looking_at = index
	_visuals[index].nod(1.0)


func _process(delta: float) -> void:
	if _night:
		return
	var blend: float = 1.0 - exp(-show_follow * delta)
	for i: int in stands.size():
		var spot: Node3D = %Stands.get_child(i) as Node3D
		var ahead: float = show_step if i == _looking_at else 0.0
		stands[i].position = stands[i].position.lerp(spot.position + Vector3(0.0, 0.0, ahead), blend)
		if i == _looking_at:
			stands[i].rotation.y = wrapf(stands[i].rotation.y + deg_to_rad(show_speed) * delta, -PI, PI)
		else:
			stands[i].rotation.y = lerp_angle(stands[i].rotation.y, spot.rotation.y, blend)
