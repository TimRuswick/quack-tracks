@tool
class_name HookRing
extends Control
## A ring around a pair of headphones. It fills as the hook gets close, then turns gold and
## drains while the boost lasts.

## How full the ring is.
@export_range(0.0, 1.0, 0.01) var charge: float = 0.6:
	set(value):
		charge = value
		if is_node_ready():
			(%Bar as TextureProgressBar).value = value
## On while the hook plays.
@export var hot: bool = false:
	set(value):
		var turned_on: bool = value and not hot
		hot = value
		if is_node_ready():
			_refresh()
			if turned_on and not Engine.is_editor_hint():
				(%Punch as Punch).play()
@export var fill_color: Color = Color(1.0, 0.96, 0.84)
@export var hot_color: Color = Color(1.0, 0.72, 0.1)


func _ready() -> void:
	charge = charge
	_refresh()


func _refresh() -> void:
	(%Bar as TextureProgressBar).tint_progress = hot_color if hot else fill_color
	(%Icon as TextureRect).self_modulate = hot_color if hot else fill_color


## A small bounce on every beat, so the ring moves with the music.
func bounce() -> void:
	(%BeatPunch as Punch).play()
