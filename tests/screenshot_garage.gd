extends Node
## Saves the garage by day and the studio empty and finished. Needs a rendered run.

@onready var _game: Game = %Game


func _ready() -> void:
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	var garage: Garage = _game.get_node(^"%Garage")
	while not _game.is_warm:
		await get_tree().process_frame
	await _shot("garage_day", 30)
	garage.show_night(garage.cars[0])
	await _shot("garage_night", 20)
	var studio: StudioPanel = garage.get_node(^"%Studio")
	for i: int in [0, 1, 4, 8]:
		studio.tile_for(studio.lyrics[i]).pressed.emit()
	(studio.get_node(^"%HookTiles").get_child(3) as Button).pressed.emit()
	await _shot("garage_done", 30)
	get_tree().quit()


func _shot(shot_name: String, frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Shots.save(get_viewport().get_texture().get_image(), shot_name)
