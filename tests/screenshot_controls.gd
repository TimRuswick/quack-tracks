extends Node
## Saves the first race's controls, for keyboard and for pad. Needs a rendered run.

@onready var _game: Game = %Game


func _ready() -> void:
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	while not _game.is_warm:
		await get_tree().process_frame
	var garage: Garage = _game.get_node(^"%Garage")
	garage.car_picked.emit(garage.cars[0])
	(garage.get_node(^"%Studio/%ShuffleButton") as Button).pressed.emit()
	(garage.get_node(^"%Studio/%GoButton") as Button).pressed.emit()
	await _shot("controls_keys", 40)
	var pad: InputEventJoypadMotion = InputEventJoypadMotion.new()
	pad.axis = JOY_AXIS_TRIGGER_RIGHT
	pad.axis_value = 1.0
	Input.parse_input_event(pad)
	await _shot("controls_pad", 30)
	get_tree().quit()


func _shot(shot_name: String, frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Shots.save(get_viewport().get_texture().get_image(), shot_name)
