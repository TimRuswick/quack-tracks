extends Node
## Drives the test pad by script, prints the handling numbers and checks the promises in the design:
## same input same result, a slide turns tighter, rough ground is slower, a boost is faster.
## Run with --fixed-fps 60 so it doesn't take real time.

const START: Vector3 = Vector3(0.0, 0.05, 60.0)

var _pad: Node3D
var _car: Car


func _ready() -> void:
	get_tree().create_timer(400.0).timeout.connect(func() -> void:
		print("test_handling FAILED: timed out")
		get_tree().quit(1))
	_pad = %Pad
	_car = _pad.get_node(^"%Car")
	(_pad.get_node(^"%PlayerDriver") as PlayerDriver).process_mode = Node.PROCESS_MODE_DISABLED
	# A failed assert ends _run early without a result, so only true counts as a pass.
	if await _run():
		print("test_handling PASSED")
		get_tree().quit()
	else:
		print("test_handling FAILED")
		get_tree().quit(1)


func _begin(x: float = 0.0) -> void:
	_drive(0.0, 0.0, 0.0)
	_car.boosting = false
	_car.place(Transform3D(Basis.IDENTITY, Vector3(x, START.y, START.z)))
	await _ticks(10)


func _drive(throttle: float, brake: float, steer: float) -> void:
	_car.throttle = throttle
	_car.brake = brake
	_car.steer = steer


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## Holds a turn at a set speed and returns [radius in m, speed after one second].
func _corner(speed: float, brake: float, steer: float) -> Array[float]:
	await _begin()
	_car.forward_speed = speed
	_drive(1.0, brake, steer)
	await _ticks(30)
	var yaw: float = _car.global_rotation.y
	var from: Vector3 = _car.global_position
	var length: float = 0.0
	for i: int in 60:
		await get_tree().physics_frame
		length += from.distance_to(_car.global_position)
		from = _car.global_position
	return [length / absf(angle_difference(yaw, _car.global_rotation.y)), _car.forward_speed]


func _run() -> bool:
	for id: String in ["greenhead", "breadwinner", "puddle_jumper"]:
		_car.def = load("res://assets/data/cars/%s.tres" % id) as CarDef
		await _begin()
		_drive(1.0, 0.0, 0.0)
		var ticks: int = 0
		while _car.forward_speed < 40.0 and ticks < 1200:
			await get_tree().physics_frame
			ticks += 1
		var to_forty: float = ticks / 120.0
		await _ticks(600)
		print("%s: 0-40 m/s %.2f s, top %.1f m/s" % [id, to_forty, _car.forward_speed])
		assert(absf(_car.forward_speed - _car.def.top_speed) < 0.5)
		await _begin()
		_car.forward_speed = 45.0
		var z: float = _car.global_position.z
		_drive(0.0, 1.0, 0.0)
		while _car.forward_speed > 0.0:
			await get_tree().physics_frame
		print("  stops from 45 m/s in %.0f m" % (z - _car.global_position.z))

	_car.def = load("res://assets/data/cars/greenhead.tres") as CarDef
	for speed: float in [15.0, 30.0, 45.0]:
		var normal: Array[float] = await _corner(speed, 0.0, 1.0)
		var slide: Array[float] = await _corner(speed, 1.0, 1.0)
		print("corner at %.0f: radius %.0f m (leaves at %.0f), sliding %.0f m (leaves at %.0f)" \
				% [speed, normal[0], normal[1], slide[0], slide[1]])
		assert(slide[0] < normal[0], "a slide must turn tighter")

	await _begin()
	_drive(1.0, 0.0, 1.0)
	await _ticks(120)
	print("one second of right turn from a standstill: x %.2f, yaw %.0f deg" % [_car.global_position.x, rad_to_deg(_car.global_rotation.y)])
	assert(_car.global_position.x > 1.0 and _car.global_rotation.y < 0.0, "steering right must go right")

	var ends: Array[Vector3] = []
	for run: int in 2:
		await _begin()
		_drive(1.0, 0.0, 0.0)
		await _ticks(240)
		_drive(1.0, 1.0, -0.7)
		await _ticks(90)
		_drive(1.0, 0.0, 0.4)
		await _ticks(120)
		ends.append(_car.global_position)
	print("same input twice: %.4f m apart" % ends[0].distance_to(ends[1]))
	assert(ends[0].distance_to(ends[1]) < 0.01)

	var speeds: Dictionary[String, float] = {}
	for lane: Array in [["asphalt", 0.0], ["mud", 130.0], ["water", 230.0], ["grass", -130.0]]:
		for id: String in ["greenhead", "puddle_jumper"]:
			_car.def = load("res://assets/data/cars/%s.tres" % id) as CarDef
			await _begin(lane[1])
			_drive(1.0, 0.0, 0.0)
			await _ticks(900)
			assert(_car.surface.id == StringName(lane[0]), "wrong surface under the car")
			speeds[lane[0] + " " + id] = _car.forward_speed
	print("top speed by surface: ", speeds)
	assert(speeds["mud greenhead"] < speeds["asphalt greenhead"])
	assert(speeds["water greenhead"] < speeds["mud greenhead"])
	assert(speeds["mud puddle_jumper"] > speeds["mud greenhead"], "rough strength must help")
	assert(speeds["grass puddle_jumper"] < 30.0, "cutting across grass must never pay")

	_car.def = load("res://assets/data/cars/greenhead.tres") as CarDef
	await _begin()
	_drive(1.0, 0.0, 0.0)
	await _ticks(600)
	_car.boosting = true
	await _ticks(240)
	print("boost: %.1f m/s after 2 s" % _car.forward_speed)
	assert(_car.forward_speed > _car.def.top_speed * 1.2)

	var hits: Array[float] = []
	_car.hit_wall.connect(func(strength: float) -> void: hits.append(strength))
	var waited: int = 0
	while hits.is_empty() and waited < 3600:
		await get_tree().physics_frame
		waited += 1
	assert(not hits.is_empty(), "the car never reached the end wall")
	await _ticks(120)
	print("at the wall: z %.1f" % _car.global_position.z)
	assert(_car.global_position.z > -880.0, "the end wall must hold")
	print("wall hit strength %.2f, speed after %.1f" % [hits[0], _car.forward_speed])
	return true
