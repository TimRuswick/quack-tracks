class_name RaceHud
extends CanvasLayer
## Everything drawn over the race. Shows what it's told, decides nothing.

signal night_pressed
signal retry_pressed
signal garage_pressed
signal resume_pressed
## The pause key or button. The HUD listens for it because it keeps running while paused.
signal pause_pressed

@onready var _place: PositionBadge = %Place
@onready var _laps: LapPips = %Laps
@onready var _lights: CountdownLights = %Lights
@onready var _ring: HookRing = %HookRing
@onready var _results: Control = %Results
@onready var _pause: Control = %Pause


func _ready() -> void:
	(%NightButton as Button).pressed.connect(func() -> void: night_pressed.emit())
	(%RetryButton as Button).pressed.connect(func() -> void: retry_pressed.emit())
	(%ResumeButton as Button).pressed.connect(func() -> void: resume_pressed.emit())
	(%PauseRetryButton as Button).pressed.connect(func() -> void: retry_pressed.emit())
	(%GarageButton as Button).pressed.connect(func() -> void: garage_pressed.emit())


func reset(place: int, laps: int, has_hook: bool) -> void:
	_ring.visible = has_hook
	_results.hide()
	_place.place = place
	_laps.laps = laps
	_laps.done = 0


func countdown(lit: int, go: bool) -> void:
	_lights.show()
	_lights.show_state(lit, go)


func hide_countdown() -> void:
	_lights.hide()


func set_place(place: int) -> void:
	_place.place = place


func set_laps_done(done: int) -> void:
	_laps.done = done


## charge is how full the ring is, 0 to 1. hot is on while the boost lasts.
func set_hook(charge: float, hot: bool) -> void:
	_ring.charge = charge
	if _ring.hot != hot:
		_ring.hot = hot


func bounce() -> void:
	_ring.bounce()


func show_results(place: int) -> void:
	(%ResultPlace as PositionBadge).place = place
	_results.show()
	(%NightButton as Button).grab_focus()


func show_pause(on: bool) -> void:
	_pause.visible = on
	if on:
		(%ResumeButton as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		pause_pressed.emit()
