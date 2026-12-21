@tool
class_name LapPips
extends HBoxContainer
## One pip per lap: done laps are filled, the current one is bright, the rest are dim.
## Holds up to the number of pips authored in the scene.

## Laps in the race.
@export_range(1, 5) var laps: int = 3:
	set(value):
		laps = value
		_refresh()
## Laps finished.
@export_range(0, 5) var done: int = 0:
	set(value):
		var grew: bool = value > done
		done = value
		_refresh()
		if grew and is_node_ready() and not Engine.is_editor_hint():
			(%Punch as Punch).play()
@export var done_color: Color = Color(1.0, 0.79, 0.16)
@export var current_color: Color = Color(1.0, 0.96, 0.84)
@export var ahead_color: Color = Color(0.05, 0.06, 0.11, 0.55)


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	var index: int = 0
	for child: Node in get_children():
		var pip: Panel = child as Panel
		if pip == null:
			continue
		pip.visible = index < laps
		pip.self_modulate = done_color if index < done else (current_color if index == done else ahead_color)
		index += 1
