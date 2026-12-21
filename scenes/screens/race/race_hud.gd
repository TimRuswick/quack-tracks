class_name RaceHud
extends CanvasLayer
## Everything drawn over the race. Shows what it's told, decides nothing.

signal night_pressed
signal retry_pressed
signal garage_pressed
signal resume_pressed
## The pause key or button. The HUD listens for it because it keeps running while paused.
signal pause_pressed

const PLACE_KEYS: Array[String] = ["UI_PLACE_1", "UI_PLACE_2", "UI_PLACE_3"]
const JOKE_KEYS: Array[String] = ["UI_JOKE_1", "UI_JOKE_2", "UI_JOKE_3"]
const COUNT_WORDS: Array[String] = ["3", "2", "1"]

## Position colors, first place first.
@export var place_colors: Array[Color] = [Color(1.0, 0.79, 0.16), Color(0.86, 0.9, 0.96), Color(0.93, 0.6, 0.34)]
@export var count_color: Color = Color(1.0, 1.0, 1.0)
@export var go_color: Color = Color(1.0, 0.79, 0.16)

var _controls_known: bool = false
var _shown_place: int = 0

@onready var _place: Label = %Place
@onready var _boost: BoostMeter = %BoostMeter
@onready var _results: Control = %Results
@onready var _pause: Control = %Pause
@onready var _controls: Control = %Controls


func _ready() -> void:
	(%NightButton as Button).pressed.connect(func() -> void: night_pressed.emit())
	(%RetryButton as Button).pressed.connect(func() -> void: retry_pressed.emit())
	(%ResultGarageButton as Button).pressed.connect(func() -> void: garage_pressed.emit())
	(%ResumeButton as Button).pressed.connect(func() -> void: resume_pressed.emit())
	(%PauseRetryButton as Button).pressed.connect(func() -> void: retry_pressed.emit())
	(%GarageButton as Button).pressed.connect(func() -> void: garage_pressed.emit())
	(%QuitButton as Button).pressed.connect(func() -> void: get_tree().quit())
	for prompt: Node in %Controls/Row.get_children():
		(prompt as ButtonPrompt).learned.connect(_on_learned)


func reset(place: int, laps: int, has_hook: bool) -> void:
	_boost.visible = has_hook
	_controls.visible = not _controls_known
	_results.hide()
	(%Drive as Control).show()
	(%Feathers as CPUParticles2D).emitting = false
	(%Lap as Control).visible = laps > 1
	_shown_place = 0
	set_place(place)
	set_lap(1, laps)
	set_run(0.0, 0.0, 0.0)
	say("")


## The controls leave for good once each has been used, or after a lap.
func _on_learned() -> void:
	for prompt: Node in %Controls/Row.get_children():
		if not (prompt as ButtonPrompt).used:
			return
	hide_controls()


func hide_controls() -> void:
	_controls_known = true
	_controls.hide()


func countdown(lit: int, go: bool) -> void:
	var count: Label = %Count
	count.text = "UI_GO" if go else COUNT_WORDS[lit - 1]
	count.self_modulate = go_color if go else count_color
	count.show()
	(%CountPunch as Punch).play(1.6 if go else 1.0)


func hide_countdown() -> void:
	(%Count as Control).hide()


func set_place(place: int) -> void:
	if place == _shown_place:
		return
	_shown_place = place
	_place.text = PLACE_KEYS[place - 1]
	_place.self_modulate = place_colors[place - 1]
	(%PlacePunch as Punch).play()


func set_lap(lap: int, laps: int) -> void:
	(%Lap as Label).text = tr("UI_LAP").format({"lap": lap, "laps": laps})


## Speed in km/h, race time in seconds, and how much of the race is done, 0 to 1.
func set_run(speed: float, time: float, done: float) -> void:
	(%Speed as Label).text = str(int(speed))
	(%Time as Label).text = clock(time)
	(%Progress as ProgressBar).value = done


static func clock(time: float) -> String:
	return "%d:%05.2f" % [int(time / 60.0), fmod(time, 60.0)]


## The line being rapped right now, or nothing.
func say(text_key: String, is_hook: bool = false) -> void:
	var caption: Label = %Caption
	caption.text = text_key
	caption.self_modulate = go_color if is_hook else count_color
	if text_key != "":
		(%CaptionPunch as Punch).play()


## charge is how full the meter is, 0 to 1. hot is on while the boost lasts.
func set_hook(charge: float, hot: bool) -> void:
	_boost.charge = charge
	if _boost.hot != hot:
		_boost.hot = hot


func bounce() -> void:
	_boost.bounce()


func show_results(place: int, time: float) -> void:
	(%Drive as Control).hide()
	(%ResultPlace as Label).text = PLACE_KEYS[place - 1]
	(%ResultPlace as Label).self_modulate = place_colors[place - 1]
	(%ResultJoke as Label).text = JOKE_KEYS[place - 1]
	(%ResultTime as Label).text = clock(time)
	(%Feathers as CPUParticles2D).emitting = place == 1
	_results.show()
	(%NightButton as Button).grab_focus()


func show_pause(on: bool) -> void:
	_pause.visible = on
	(%Drive as Control).visible = not on and not _results.visible
	if on:
		(%ResumeButton as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		pause_pressed.emit()
