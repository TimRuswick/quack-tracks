extends Node
## Saves the race screen at the lights, mid-race, paused and finished. Needs a rendered run.

@onready var _race: Race = %Race


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(100.0).timeout.connect(func() -> void: get_tree().quit(1))
	var defs: Array[CarDef] = []
	for id: String in ["greenhead", "breadwinner", "puddle_jumper"]:
		defs.append(load("res://assets/data/cars/%s.tres" % id) as CarDef)
	var rap: RapTrack = RapTrack.new()
	rap.beat = load("res://assets/data/beats/quick.tres") as BeatDef
	rap.hook = load("res://assets/data/lyrics/hook_loaf.tres") as LyricDef
	_race.begin(defs[0], [defs[1], defs[2]], rap)
	await _shot("race_lights", 50)
	await _race.started
	(_race.get_node(^"%PlayerDriver") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(_race.cars[0].get_node(^"Autopilot") as RivalDriver).enabled = true
	await _shot("race_running", 100)
	var hud: RaceHud = _race.get_node(^"%Hud")
	hud.pause_pressed.emit()
	await _shot("race_paused", 20)
	hud.pause_pressed.emit()
	hud.set_laps_done(2)
	hud.show_results(1)
	await _shot("race_results", 20)
	get_tree().quit()


func _shot(shot_name: String, frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Shots.save(get_viewport().get_texture().get_image(), shot_name)
