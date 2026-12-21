@tool
class_name PositionBadge
extends PanelContainer
## Shows a race position as one big number on gold, silver or bronze.

## Position to show, 1 is first.
@export_range(1, 9) var place: int = 3:
	set(value):
		var changed: bool = value != place
		place = value
		if is_node_ready():
			_refresh()
			if changed and not Engine.is_editor_hint():
				(%Punch as Punch).play()
## Badge colors, first place first.
@export var colors: Array[Color] = [Color(1.0, 0.79, 0.16), Color(0.8, 0.85, 0.92), Color(0.85, 0.55, 0.3)]


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	(%Number as Label).text = str(place)
	self_modulate = colors[clampi(place - 1, 0, colors.size() - 1)]
