extends Node
## Saves The Big Pond from above and from the chase camera at a few places. Needs a rendered run.

@onready var _track: Track = %Track
@onready var _car: Car = %Car
@onready var _chase: ChaseCamera = %Chase
@onready var _top: Camera3D = %Top


func _ready() -> void:
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit(1))
	_top.make_current()
	await _shot("track_top")
	_chase.make_current()
	for at: Array in [["start", -8.0], ["shortcut", 140.0], ["chicane", 440.0], ["hairpin", 1025.0], ["mud", 1465.0], ["home", 1800.0],
			["statue", 215.0], ["boombox", 700.0], ["stage", 845.0], ["bridge", 1235.0], ["bakery", 1330.0]]:
		var frame: Transform3D = _track.frame(at[1])
		frame.origin += Vector3.UP * 0.1
		_car.place(frame)
		await get_tree().physics_frame
		_chase.snap()
		await _shot("track_" + str(at[0]))
	get_tree().quit()


func _shot(shot_name: String) -> void:
	for i: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("%s: %d draw calls, %d k triangles" % [shot_name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)])
	Shots.save(get_viewport().get_texture().get_image(), shot_name)
