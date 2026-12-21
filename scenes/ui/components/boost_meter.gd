@tool
class_name BoostMeter
extends VBoxContainer
## Fills up as the hook gets close, then burns down while the boost lasts.

@export_range(0.0, 1.0, 0.01) var charge: float = 0.6:
	set(value):
		charge = value
		if is_node_ready():
			(%Bar as ProgressBar).value = value
## On while the hook plays.
@export var hot: bool = false:
	set(value):
		var turned_on: bool = value and not hot
		hot = value
		if is_node_ready():
			_refresh()
			if turned_on and not Engine.is_editor_hint():
				(%Punch as Punch).play()
@export var fill_color: Color = Color(0.85, 0.88, 0.95)
@export var hot_color: Color = Color(1.0, 0.6, 0.08)


func _ready() -> void:
	charge = charge
	_refresh()


func _refresh() -> void:
	(%Bar as Control).self_modulate = hot_color if hot else fill_color
	(%Name as Label).text = "UI_BOOST" if hot else "UI_HOOK_NEXT"
	(%Name as Label).self_modulate = hot_color if hot else fill_color


## A small bounce on every beat, so it moves with the music.
func bounce() -> void:
	(%BeatPunch as Punch).play()
