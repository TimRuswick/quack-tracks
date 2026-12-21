extends Node
## Saves the test pad at rest, at speed and in a slide. Needs a rendered run.

func _ready() -> void:
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	var pad: Node3D = %Pad
	var car: Car = pad.get_node(^"%Car")
	(pad.get_node(^"%PlayerDriver") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await _shot("drive_rest", 10)
	car.throttle = 1.0
	await _shot("drive_speed", 180)
	car.brake = 1.0
	car.steer = 1.0
	await _shot("drive_slide", 30)
	get_tree().quit()


func _shot(shot_name: String, frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Shots.save(get_viewport().get_texture().get_image(), shot_name)
