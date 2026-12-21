extends Node
## Checks that every car in assets/data/cars has a complete model.

const DIR: String = "res://assets/data/cars"


func _ready() -> void:
	if _run():
		print("test_cars PASSED")
		get_tree().quit()
	else:
		print("test_cars FAILED")
		get_tree().quit(1)


func _run() -> bool:
	var count: int = 0
	for file: String in DirAccess.get_files_at(DIR):
		var def: CarDef = load(DIR.path_join(file.trim_suffix(".remap"))) as CarDef
		assert(def != null and def.model != null, file)
		var visual: CarVisual = def.model.instantiate() as CarVisual
		add_child(visual)
		assert(visual.body != null, "%s has no body" % def.id)
		assert(visual.duck_head != null, "%s has no duck" % def.id)
		assert(visual.front_wheels.size() == 2 and visual.rear_wheels.size() == 2)
		for wheel: Node3D in visual.front_wheels + visual.rear_wheels:
			assert(wheel != null, "%s is missing a wheel" % def.id)
		for wheel: Node3D in visual.front_wheels:
			assert(wheel.global_position.z < 0.0, "front wheels must be at the front")
		visual.free()
		count += 1
	assert(count == 3)
	return true
