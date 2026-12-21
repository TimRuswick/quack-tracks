extends Node
## Drives The Big Pond with the autopilot: every car must finish laps without touching a wall,
## and the water shortcut must only pay off with a boost or the rough-ground car.
## Run with --fixed-fps 60.

const CARS: Array[String] = ["greenhead", "breadwinner", "puddle_jumper"]

var _hits: int = 0

@onready var _track: Track = %Track
@onready var _car: Car = %Car
@onready var _progress: TrackProgress = %Progress
@onready var _driver: RivalDriver = %Driver


func _ready() -> void:
	get_tree().create_timer(900.0).timeout.connect(func() -> void:
		print("test_track FAILED: timed out")
		get_tree().quit(1))
	_car.hit_wall.connect(func(_strength: float) -> void: _hits += 1)
	if await _run():
		print("test_track PASSED")
		get_tree().quit()
	else:
		print("test_track FAILED")
		get_tree().quit(1)


func _setup(id: String) -> void:
	_car.def = load("res://assets/data/cars/%s.tres" % id) as CarDef
	_car.boosting = false
	_car.place(_track.grid[0].global_transform)
	_progress.restart()
	_driver.plan()
	_hits = 0


func _run() -> bool:
	print("lap length %.0f m" % _track.length())
	assert(_track.length() > 1500.0)
	for id: String in CARS:
		_setup(id)
		_driver.enabled = true
		assert(_progress.distance < 0.0, "the grid must be behind the line")
		var times: PackedFloat32Array = PackedFloat32Array()
		var ticks: int = 0
		var seen: Dictionary[StringName, bool] = {}
		while times.size() < 2 and ticks < 120 * 200:
			await get_tree().physics_frame
			ticks += 1
			seen[_car.surface.id] = true
			if _progress.laps_done > times.size():
				times.append(ticks / 120.0)
		assert(times.size() == 2, "%s never finished two laps, stuck at %.0f m" % [id, _progress.distance])
		print("%s: first lap %.1f s, second %.1f s, wall touches %d, surfaces %s" \
				% [id, times[0], times[1] - times[0], _hits, seen.keys()])
		assert(_hits == 0, "the autopilot must not need the walls")
		assert(seen.has(&"mud"))

	for id: String in CARS:
		var road: float = await _section(id, false, false)
		var cut: float = await _section(id, true, false)
		var road_boost: float = await _section(id, false, true)
		var cut_boost: float = await _section(id, true, true)
		print("%s, first corner: road %.2f s, water %.2f s; boosted: road %.2f s, water %.2f s" \
				% [id, road, cut, road_boost, cut_boost])
		assert(cut_boost < road_boost, "a boost must make the water worth it")
		if id != "puddle_jumper":
			assert(cut > road, "without a boost the road must be faster")

	_setup("greenhead")
	_driver.enabled = false
	_car.place(_track.frame(600.0).translated(Vector3(3.0, 0.2, 2.0)))
	_progress.restart()
	await _wait(5)
	_progress.back_on_track()
	await _wait(5)
	var home: Transform3D = _track.frame(600.0)
	assert(_car.global_position.distance_to(home.origin) < 4.0)
	assert((-_car.global_basis.z).dot(-home.basis.z) > 0.99, "must face the right way")
	return true


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


## Seconds from 130 m to 370 m around the first corner, arriving at 46 m/s.
func _section(id: String, shortcut: bool, boost: bool) -> float:
	_setup(id)
	_car.place(_track.frame(130.0).translated(Vector3.UP * 0.1))
	_car.forward_speed = 46.0
	_progress.restart()
	_car.boosting = boost
	_driver.enabled = not shortcut
	var curve: Curve3D = (_track.get_node(^"Shortcut") as Path3D).curve
	var ticks: int = 0
	while _progress.distance < 370.0 and ticks < 120 * 30:
		if shortcut:
			var at: float = curve.get_closest_offset(_car.global_position)
			var goal: Vector3 = curve.sample_baked(minf(at + 16.0, curve.get_baked_length()))
			if at > curve.get_baked_length() - 14.0:
				goal = _track.frame(_progress.distance + 18.0).origin
			var local: Vector3 = _car.to_local(goal)
			_car.throttle = 1.0
			_car.brake = 0.0
			_car.steer = clampf(atan2(local.x, -local.z) * 3.0, -1.0, 1.0)
		await get_tree().physics_frame
		ticks += 1
	return ticks / 120.0
