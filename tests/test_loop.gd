extends Node
## Plays the whole loop through the real game: pick a car, write a track by pressing lines, race
## to it, then change the track. The race itself is test_race's job.

@onready var _game: Game = %Game


func _ready() -> void:
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		print("test_loop FAILED: timed out")
		get_tree().quit(1))
	var passed: Variant = await _run()
	(_game.get_node(^"%Race") as Race).stop()
	(_game.get_node(^"%Garage") as Garage).stop()
	TestEnd.finish(self, "test_loop", passed)


## Presses the focused control the way a player would.
func _accept() -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"ui_accept"
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _run() -> bool:
	var garage: Garage = _game.get_node(^"%Garage")
	var race: Race = _game.get_node(^"%Race")
	var studio: StudioPanel = garage.get_node(^"%Studio")
	while not _game.is_warm:
		await get_tree().process_frame
	assert(garage.visible and not race.visible)
	assert(not AudioServer.is_bus_mute(0) and race.state == Race.State.IDLE, "the warm-up must clean up")
	for particles: CPUParticles3D in race.find_children("*", "CPUParticles3D", true, false):
		assert(not particles.emitting, "the warm-up left %s running" % particles.name)
	assert(_focused() is CarCard, "a car must be focused, so one press starts")
	await _accept()
	assert(garage.visible and studio.visible and not race.visible, "the song comes before the first race")
	studio.back_chosen.emit()
	await get_tree().process_frame
	assert(not studio.visible and _focused() is CarCard, "back leads to the cars")
	await _accept()

	var go: Button = studio.get_node(^"%GoButton")
	assert(_focused() == studio.tile_for(studio.lyrics[0]) and go.disabled)
	assert(not (studio.get_node(^"%VerseTiles").get_child(0) as PickTile).title.is_empty(), "a card shows its words")
	await _accept()
	assert(studio.track().verse[0] != null)
	await _accept()
	assert(studio.track().verse[0] == null, "pressing again takes it out")
	for i: int in [0, 1, 4, 8]:
		studio.tile_for(studio.lyrics[i]).grab_focus()
		await _accept()
	var slots: Node = studio.get_node(^"%VerseSlots")
	assert((slots.get_child(1) as TrackSlot).rhymes and not (slots.get_child(2) as TrackSlot).rhymes)
	assert(_focused().get_parent() == studio.get_node(^"%HookTiles"), "a full verse moves on to the hook")
	studio.tile_for(studio.lyrics[12]).grab_focus()
	await _accept()
	assert(studio.track().verse.find(studio.lyrics[12]) < 0, "a full verse takes no fifth line")
	(studio.get_node(^"%BeatCards").get_child(2) as Control).grab_focus()
	await _accept()
	assert(studio.track().beat == garage.beats[2])
	(studio.get_node(^"%HookTiles").get_child(3) as Control).grab_focus()
	await _accept()
	assert(studio.track().is_complete() and not go.disabled and _focused() == go)
	await _accept()
	assert(race.visible and not garage.visible, "a finished track goes straight to the race")
	assert(race.state == Race.State.COUNTDOWN and race.track.laps == 1)
	assert(race.cars[0].def == garage.cars[0] and race.cars[1].def != race.cars[2].def)
	assert(race.rap_track.hook != null and race.rap_track.beat == garage.beats[2])
	assert((race.get_node(^"%Hud/%BoostMeter") as Control).visible)
	var controls: Control = race.get_node(^"%Hud/%Controls")
	assert(controls.visible, "the first race shows the controls")
	await race.started
	for action: StringName in [&"accelerate", &"steer_left", &"brake"]:
		assert(controls.visible)
		for down: bool in [true, false]:
			var event: InputEventAction = InputEventAction.new()
			event.action = action
			event.pressed = down
			Input.parse_input_event(event)
			await get_tree().process_frame
			await get_tree().process_frame
	assert(not controls.visible, "the controls leave once all were used")
	assert(race.rap.is_playing())
	race.night_chosen.emit()
	await get_tree().process_frame
	assert(garage.visible and studio.visible and not race.visible)
	assert(race.state == Race.State.IDLE)
	assert(studio.track().is_complete(), "the last track is still there to change")
	(studio.get_node(^"%ShuffleButton") as Button).pressed.emit()
	assert(studio.track().is_complete() and _focused() == go)
	assert((slots.get_child(1) as TrackSlot).rhymes and (slots.get_child(3) as TrackSlot).rhymes, "a shuffled track rhymes")
	return true
