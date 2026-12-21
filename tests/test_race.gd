extends Node
## Runs a whole race through the real screen, with the autopilot driving the player's car,
## then checks pause, restart and the results. Run with --fixed-fps 60.

@onready var _race: Race = %Race


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(600.0).timeout.connect(func() -> void:
		print("test_race FAILED: timed out")
		get_tree().quit(1))
	var passed: Variant = await _run()
	_race.stop()
	TestEnd.finish(self, "test_race", passed)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func _run() -> bool:
	var defs: Array[CarDef] = []
	for id: String in ["greenhead", "breadwinner", "puddle_jumper"]:
		defs.append(load("res://assets/data/cars/%s.tres" % id) as CarDef)
	var rap: RapTrack = RapTrack.new()
	rap.beat = load("res://assets/data/beats/quick.tres") as BeatDef
	_race.begin(defs[0], [defs[1], defs[2]], rap)
	var player: Car = _race.cars[0]
	var from: Vector3 = player.global_position
	assert(_race.state == Race.State.COUNTDOWN and _race.place == 3, "the player starts last")
	Input.action_press(&"accelerate")
	await get_tree().create_timer(1.0).timeout
	assert(player.global_position.distance_to(from) < 0.2, "nobody moves before green")
	await _race.started
	await get_tree().create_timer(1.0).timeout
	assert(player.forward_speed > 10.0, "holding the gas through the countdown must work")

	var speaker: BeatPulse = get_tree().get_first_node_in_group(&"beat") as BeatPulse
	var rest: float = speaker.scale.y
	await _race.rap.beat_hit
	await get_tree().process_frame
	await get_tree().process_frame
	assert(speaker.scale.y > rest, "the world must bounce to the track")

	await _press(&"pause")
	assert(get_tree().paused)
	var held: Vector3 = player.global_position
	await get_tree().create_timer(0.3).timeout
	assert(player.global_position == held, "pause must stop the car")
	await _press(&"pause")
	assert(not get_tree().paused)
	Input.action_release(&"accelerate")

	_race.restart()
	assert(_race.state == Race.State.COUNTDOWN and _race.place == 3)
	await _race.started
	(_race.get_node(^"%PlayerDriver") as PlayerDriver).process_mode = Node.PROCESS_MODE_DISABLED
	(player.get_node(^"Autopilot") as RivalDriver).enabled = true
	var bumps: Array[int] = [0]
	for car: Car in _race.cars:
		car.hit_car.connect(func(_strength: float) -> void: bumps[0] += 1)
	var began: int = Engine.get_physics_frames()
	var place: int = await _race.finished
	print("finished %d in %.1f s, car touches %d" % [place, (Engine.get_physics_frames() - began) / 120.0, bumps[0]])
	for car: Car in _race.cars:
		print("  %s: %.0f m" % [car.def.id, (car.get_node(^"Progress") as TrackProgress).distance])
	assert(_race.state == Race.State.FINISHED)
	assert((_race.get_node(^"%Hud/%Results") as Control).visible)
	assert((_race.get_node(^"%Hud/%NightButton") as Button).has_focus(), "one press must go on")
	_race.restart()
	assert(not (_race.get_node(^"%Hud/%Results") as Control).visible)
	return true


## Stops the music and gives the audio thread time to let go of it before quitting.
