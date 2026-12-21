extends Node
## Saves the boost, a slide, mud, water and a win. Needs a rendered run.

@onready var _race: Race = %Race


func _ready() -> void:
	get_tree().create_timer(80.0).timeout.connect(func() -> void: get_tree().quit(1))
	var defs: Array[CarDef] = []
	for id: String in ["greenhead", "breadwinner", "puddle_jumper"]:
		defs.append(load("res://assets/data/cars/%s.tres" % id) as CarDef)
	var rap: RapTrack = RapTrack.new()
	rap.beat = load("res://assets/data/beats/quick.tres") as BeatDef
	rap.hook = load("res://assets/data/lyrics/hook_loaf.tres") as LyricDef
	_race.begin(defs[0], [defs[1], defs[2]], rap)
	await _race.started
	(_race.get_node(^"%PlayerDriver") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var car: Car = _race.cars[0]
	car.throttle = 1.0
	await _shot("fx_before", 90)
	_race.rap.hook_started.emit()
	await _shot("fx_boost", 14)
	_race.rap.hook_ended.emit()
	car.brake = 1.0
	car.steer = 1.0
	await _shot("fx_slide", 24)
	car.brake = 0.0
	car.steer = 0.0
	_put(car, _race.track.frame(1500.0))
	await _shot("fx_mud", 40)
	var from: Vector3 = Vector3(196.0, 0.3, -114.0)
	_put(car, Transform3D(Basis.IDENTITY, from).looking_at(Vector3(112.0, 0.3, -219.0)))
	await _shot("fx_water", 40)
	(_race.get_node(^"%Hud") as RaceHud).show_results(1)
	await _shot("fx_win", 60)
	_race.stop()
	get_tree().quit()


func _put(car: Car, at: Transform3D) -> void:
	car.place(at)
	car.forward_speed = 35.0
	_race.camera.snap()


func _shot(shot_name: String, frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Shots.save(get_viewport().get_texture().get_image(), shot_name)
