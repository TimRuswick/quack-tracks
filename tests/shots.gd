class_name Shots
## Where dev screenshot harnesses (tests/screenshot_*.gd) save PNGs: TOOLS/SHOTS/ next to the
## project folder if there is a TOOLS folder, or else .godot/shots/ (never in git).


static func dir() -> String:
	var project: String = ProjectSettings.globalize_path("res://")
	var tools: String = project.path_join("../TOOLS").simplify_path()
	if DirAccess.dir_exists_absolute(tools):
		return tools.path_join("SHOTS")
	return project.path_join(".godot/shots")


## Saves `img` as SHOTS/<shot_name>.png and returns the full path.
static func save(img: Image, shot_name: String) -> String:
	DirAccess.make_dir_recursive_absolute(dir())
	var path := dir().path_join(shot_name + ".png")
	img.save_png(path)
	return path
