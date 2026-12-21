class_name RaceHud
extends CanvasLayer
## Everything drawn over the race. Shows what it's told, decides nothing.

signal night_pressed
signal retry_pressed
signal garage_pressed
signal resume_pressed
## The pause key or button. The HUD listens for it because it keeps running while paused.
signal pause_pressed

var _controls_known: bool = false
var _has_hook: bool = false

@onready var _place: PositionBadge = %Place
@onready var _laps: LapPips = %Laps
@onready var _lights: CountdownLights = %Lights
@onready var _ring: HookRing = %HookRing
@onready var _results: Control = %Results
@onready var _pause: Control = %Pause
@onready var _controls: Control = %Controls


func _ready() -> void:
	(%NightButton as Button).pressed.connect(func() -> void: night_pressed.emit())
	(%RetryButton as Button).pressed.connect(func() -> void: retry_pressed.emit())
	(%ResumeButton as Button).pressed.connect(func() -> void: resume_pressed.emit())
	(%PauseRetryButton as Button).pressed.connect(func() -> void: retry_pressed.emit())
	(%GarageButton as Button).pressed.connect(func() -> void: garage_pressed.emit())
	for prompt: Node in %Controls/Row.get_children():
		(prompt as ButtonPrompt).learned.connect(_on_learned)


func reset(place: int, laps: int, has_hook: bool) -> void:
	_ring.visible = has_hook and _controls_known
	_has_hook = has_hook
	_controls.visible = not _controls_known
	_results.hide()
	(%Feathers as CPUParticles2D).emitting = false
	_place.place = place
	_laps.laps = laps
	_laps.done = 0


## The controls leave for good once each has been used, or after a lap.
func _on_learned() -> void:
	for prompt: Node in %Controls/Row.get_children():
		if not (prompt as ButtonPrompt).used:
			return
	_hide_controls()


func _hide_controls() -> void:
	_controls_known = true
	_controls.hide()
	_ring.visible = _has_hook


func countdown(lit: int, go: bool) -> void:
	_lights.show()
	_lights.show_state(lit, go)


func hide_countdown() -> void:
	_lights.hide()


func set_place(place: int) -> void:
	_place.place = place


func set_laps_done(done: int) -> void:
	_laps.done = done
	if not _controls_known:
		_hide_controls()


## charge is how full the ring is, 0 to 1. hot is on while the boost lasts.
func set_hook(charge: float, hot: bool) -> void:
	_ring.charge = charge
	if _ring.hot != hot:
		_ring.hot = hot


func bounce() -> void:
	_ring.bounce()


func show_results(place: int) -> void:
	(%ResultPlace as PositionBadge).place = place
	(%Feathers as CPUParticles2D).emitting = place == 1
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
