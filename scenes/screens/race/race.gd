class_name Race
extends Node3D
## The race screen: countdown, laps, positions, finish and pause.
## The player starts at the back of the grid and has to pass both rivals.

## The player chose to go on to the night after finishing.
signal night_chosen
## The player chose to leave for the garage from the pause menu.
signal garage_chosen
## The race started or restarted. Fires when the lights turn green.
signal started
## The player crossed the line after the last lap.
signal finished(place: int)

enum State { IDLE, COUNTDOWN, RACING, FINISHED }

@export var track: Track
## Car for each racer. The player's is first.
@export var cars: Array[Car] = []
@export var camera: ChaseCamera
## Plays the player's track and says when the hook lands.
@export var rap: RapPlayer

@export_group("Impact")
## Camera shake for a full-speed wall hit, and when the boost lands.
@export_range(0.0, 1.0, 0.05) var wall_shake: float = 0.75
@export_range(0.0, 1.0, 0.05) var boost_shake: float = 0.45
## Wall hits softer than this are only a scrape: no sound, no shake.
@export_range(0.0, 1.0, 0.01) var wall_minimum: float = 0.1
## Wall hits harder than this also stop the world for a moment.
@export_range(0.0, 1.0, 0.05) var pause_from: float = 0.55
## Shortest time between two wall sounds.
@export_range(0.0, 1.0, 0.05, "suffix:s") var wall_gap: float = 0.2

@export_group("Countdown")
## Time between lamps. Gameplay reason: the player needs a rhythm to time the start.
@export_range(0.1, 1.5, 0.05, "suffix:s") var lamp_time: float = 0.55
## How long the green lamps stay up. The race is already running by then.
@export_range(0.0, 2.0, 0.05, "suffix:s") var green_time: float = 0.6

var state: State = State.IDLE
## The player's current position, 1 is first.
var place: int = 3
## The track playing in the player's car. With no hook there is no boost.
var rap_track: RapTrack

var _finish_order: Array[Car] = []
var _run_id: int = 0
var _time: float = 0.0
var _last_wall: float = -1.0

@onready var _player_driver: PlayerDriver = %PlayerDriver
@onready var _hud: RaceHud = %Hud
@onready var _shake: ScreenShake = %Shake
@onready var _hit_pause: HitPause = %HitPause


func _ready() -> void:
	for car: Car in cars:
		_progress(car).lap_done.connect(_on_lap_done.bind(car))
	_hud.night_pressed.connect(func() -> void: night_chosen.emit())
	_hud.retry_pressed.connect(restart)
	_hud.garage_pressed.connect(_on_garage_pressed)
	_hud.resume_pressed.connect(func() -> void: _set_paused(false))
	_hud.pause_pressed.connect(_on_pause_pressed)
	rap.hook_started.connect(_set_boost.bind(true))
	rap.hook_ended.connect(_set_boost.bind(false))
	rap.beat_hit.connect(_on_beat_hit)
	rap.line_started.connect(func(slot: int) -> void:
		var is_hook: bool = slot == RapPlayer.HOOK_SLOT
		_hud.say((rap_track.hook if is_hook else rap_track.verse[slot]).text_key, is_hook))
	rap.hook_ended.connect(func() -> void: _hud.say(""))
	cars[0].hit_wall.connect(_on_wall)
	cars[0].hit_car.connect(_on_bump)
	cars[0].surface_changed.connect(func(surface: SurfaceDef) -> void:
		if surface.enter_sound != &"" and state == State.RACING:
			Sfx.play(surface.enter_sound))
	cars[0].slide_changed.connect(func(on: bool) -> void:
		if on and state == State.RACING:
			Sfx.play(&"car_skid"))


## Puts a car def on each car, the player's first, loads the track and starts the countdown.
func begin(player_def: CarDef, rival_defs: Array[CarDef], new_track: RapTrack) -> void:
	rap_track = new_track
	cars[0].def = player_def
	for i: int in rival_defs.size():
		cars[i + 1].def = rival_defs[i]
	restart()


func restart() -> void:
	_set_paused(false)
	_finish_order.clear()
	rap.stop()
	_run_id += 1
	for i: int in cars.size():
		var car: Car = cars[i]
		car.boosting = false
		_effects(car).stop()
		_effects(car).start_engine()
		car.place(track.grid[wrapi(i - 1, 0, track.grid.size())].global_transform)
		_progress(car).restart()
		_autopilot(car).plan()
		_autopilot(car).enabled = false
	_player_driver.enabled = false
	place = cars.size()
	_time = 0.0
	camera.snap()
	_hud.reset(place, track.laps, rap_track.hook != null)
	state = State.COUNTDOWN
	_count_down(_run_id)


func _count_down(run: int) -> void:
	for lit: int in range(1, 4):
		_hud.countdown(lit, false)
		Sfx.play(&"race_count")
		await get_tree().create_timer(lamp_time, false).timeout
		if run != _run_id:
			return
	_hud.countdown(3, true)
	Sfx.play(&"race_go")
	state = State.RACING
	_player_driver.enabled = true
	for i: int in range(1, cars.size()):
		_autopilot(cars[i]).enabled = true
	rap.play(rap_track)
	started.emit()
	await get_tree().create_timer(green_time, false).timeout
	if run == _run_id:
		_hud.hide_countdown()


func _process(_delta: float) -> void:
	_hud.set_hook(rap.hook_charge(), rap.in_hook)
	if state == State.RACING:
		var whole: float = track.length() * track.laps
		_hud.set_run(absf(cars[0].forward_speed) * 3.6, _time, clampf(_progress(cars[0]).distance / whole, 0.0, 1.0))
	var rumble: float = cars[0].surface.rumble * clampf(cars[0].speed_ratio(), 0.0, 1.0)
	if rumble > 0.02 and state == State.RACING:
		_shake.hold(rumble)


func _on_wall(strength: float) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if strength < wall_minimum or now - _last_wall < wall_gap or state != State.RACING:
		return
	_last_wall = now
	Sfx.play(&"car_wall", 1.0, linear_to_db(clampf(strength * 1.4, 0.2, 1.0)))
	_shake.shake(strength * wall_shake)
	cars[0].visual.nod(strength)
	if strength > pause_from:
		_hit_pause.play()


func _on_bump(strength: float) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_wall < wall_gap or state != State.RACING:
		return
	_last_wall = now
	Sfx.play(&"car_bump")
	_shake.shake(0.15 + strength * 0.4)


## The hook is the boost: it starts and ends with the music, with no button.
func _set_boost(on: bool) -> void:
	cars[0].boosting = on and state == State.RACING
	if cars[0].boosting:
		Sfx.play(&"boost_start")
		_shake.shake(boost_shake)
	elif state == State.RACING:
		Sfx.play(&"boost_end")


func _on_beat_hit(index: int) -> void:
	_hud.bounce()
	for car: Car in cars:
		car.visual.nod(1.0 if rap.in_hook else (0.6 if index % 2 == 1 else 0.35))
	# The whole world bounces to the player's track, and harder during the hook.
	get_tree().call_group(&"beat", &"beat", index, 1.6 if rap.in_hook else 0.8)


func _physics_process(delta: float) -> void:
	if state == State.RACING:
		_time += delta
		_update_place()


func _update_place() -> void:
	var now: int = 1
	var mine: float = _progress(cars[0]).distance
	for i: int in range(1, cars.size()):
		if _finish_order.has(cars[i]) or _progress(cars[i]).distance > mine:
			now += 1
	if now != place:
		if now < place:
			Sfx.play(&"race_overtake")
		place = now
		_hud.set_place(place)


func _on_lap_done(lap: int, car: Car) -> void:
	if lap >= track.laps and not _finish_order.has(car):
		_finish_order.append(car)
	if car != cars[0] or state != State.RACING:
		return
	_hud.set_lap(mini(lap + 1, track.laps), track.laps)
	_hud.hide_controls()
	if lap >= track.laps:
		_finish()
	elif lap == track.laps - 1:
		Sfx.play(&"race_final_lap")
	else:
		Sfx.play(&"race_lap")


func _finish() -> void:
	state = State.FINISHED
	cars[0].boosting = false
	place = _finish_order.find(cars[0]) + 1
	# The autopilot takes the wheel, so the car rolls on behind the results.
	_player_driver.enabled = false
	_player_driver.process_mode = Node.PROCESS_MODE_DISABLED
	_autopilot(cars[0]).enabled = true
	Sfx.play(&"race_win" if place == 1 else &"race_finish")
	_hud.show_results(place, _time)
	finished.emit(place)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"reset_car") and state == State.RACING:
		_progress(cars[0]).back_on_track()
		camera.snap()
		Sfx.play(&"car_reset")


func _on_pause_pressed() -> void:
	if state == State.COUNTDOWN or state == State.RACING:
		_set_paused(not get_tree().paused)


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_hud.show_pause(paused)
	if state != State.FINISHED:
		_player_driver.process_mode = Node.PROCESS_MODE_INHERIT


func _on_garage_pressed() -> void:
	_set_paused(false)
	stop()
	garage_chosen.emit()


## Freezes the race when its screen is hidden.
func stop() -> void:
	_run_id += 1
	state = State.IDLE
	rap.stop()
	_player_driver.enabled = false
	for car: Car in cars:
		_autopilot(car).enabled = false
		_effects(car).stop()


func _progress(car: Car) -> TrackProgress:
	return car.get_node(^"Progress") as TrackProgress


func _effects(car: Car) -> CarEffects:
	return car.get_node(^"%Effects") as CarEffects


func _autopilot(car: Car) -> RivalDriver:
	return car.get_node(^"Autopilot") as RivalDriver
