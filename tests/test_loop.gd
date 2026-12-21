extends Node
## Plays the whole loop through the real game: pick a car, race without a hook, make a track at
## night by pressing tiles, race with it. The three laps themselves are test_race's job.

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
	await get_tree().process_frame
	assert(garage.visible and not race.visible)
	assert(_focused() is PickTile, "a car must be focused, so one press starts")
	await _accept()
	assert(race.visible and not garage.visible, "picking a car goes straight to the race")
	assert(race.state == Race.State.COUNTDOWN)
	assert(race.rap_track.hook == null and not (race.get_node(^"%Hud/%HookRing") as Control).visible)
	assert(race.cars[0].def == garage.cars[0] and race.cars[1].def != race.cars[2].def)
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
	race.night_chosen.emit()
	await get_tree().process_frame
	assert(garage.visible and studio.visible and not race.visible)
	assert(race.state == Race.State.IDLE)

	var verse: Node = studio.get_node(^"%VerseTiles")
	var go: Button = studio.get_node(^"%GoButton")
	assert(_focused() == verse.get_child(0) and go.disabled)
	assert((studio.get_node(^"%Caption") as Label).text != "", "looking at a tile shows its words")
	await _accept()
	assert(studio.track().verse[0] != null)
	await _accept()
	assert(studio.track().verse[0] == null, "pressing again takes it out")
	for i: int in [0, 1, 4, 8]:
		(verse.get_child(i) as Control).grab_focus()
		await _accept()
	var slots: Node = studio.get_node(^"%VerseSlots")
	assert((slots.get_child(1) as TrackSlot).rhymes and not (slots.get_child(2) as TrackSlot).rhymes)
	assert(_focused().get_parent() == studio.get_node(^"%HookTiles"), "a full verse moves on to the hook")
	(verse.get_child(12) as Control).grab_focus()
	await _accept()
	assert(studio.track().verse.find(studio.lyrics[12]) < 0, "a full verse takes no fifth line")
	(studio.get_node(^"%BeatCards").get_child(2) as Control).grab_focus()
	await _accept()
	assert(studio.track().beat == garage.beats[2])
	(studio.get_node(^"%HookTiles").get_child(3) as Control).grab_focus()
	await _accept()
	assert(studio.track().is_complete() and not go.disabled and _focused() == go)
	await _accept()
	assert(race.visible and not garage.visible)
	assert(race.rap_track.hook != null and race.rap_track.beat == garage.beats[2])
	assert((race.get_node(^"%Hud/%HookRing") as Control).visible and not controls.visible)
	await race.started
	assert(race.rap.is_playing())
	race.night_chosen.emit()
	await get_tree().process_frame
	assert(studio.track().is_complete(), "last night's track is still there to change")
	return true
