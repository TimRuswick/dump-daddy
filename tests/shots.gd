class_name Shots
## Where the screenshot tests (tests/screenshot_*.gd) save PNGs: TOOLS/SHOTS/ next to the project
## folder if there is a TOOLS folder, otherwise the game's user data folder. Never in the repo.


static func dir() -> String:
	var tools: String = ProjectSettings.globalize_path("res://").path_join("../TOOLS").simplify_path()
	if DirAccess.dir_exists_absolute(tools):
		return tools.path_join("SHOTS")
	return ProjectSettings.globalize_path("user://shots")


## Saves `img` as SHOTS/<shot_name>.png and returns the full path.
static func save(img: Image, shot_name: String) -> String:
	DirAccess.make_dir_recursive_absolute(dir())
	var path := dir().path_join(shot_name + ".png")
	img.save_png(path)
	return path
