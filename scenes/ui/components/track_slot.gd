@tool
class_name TrackSlot
extends Control
## One place in a track. Empty shows a faint outline, filled shows the lyric's picture and color.

## The line in this place, or nothing.
@export var lyric: LyricDef:
	set(value):
		var filled: bool = value != null and value != lyric
		lyric = value
		if is_node_ready():
			_refresh()
			if filled and not Engine.is_editor_hint():
				(%Punch as Punch).play()
## Color of the outline while empty.
@export var empty_color: Color = Color(1.0, 0.96, 0.84, 0.5):
	set(value):
		empty_color = value
		if is_node_ready():
			_refresh()
## Whether to show the link that marks a rhyme with the place to the left.
@export var rhymes: bool = false:
	set(value):
		rhymes = value
		if is_node_ready():
			(%Link as Control).visible = value


func _ready() -> void:
	(%Link as Control).visible = rhymes
	_refresh()


func _refresh() -> void:
	(%Back as Control).visible = lyric != null
	(%Outline as Control).self_modulate = empty_color
	(%Outline as Control).visible = lyric == null
	(%Picture as TextureRect).texture = lyric.icon if lyric != null else null
	if lyric != null:
		(%Back as Control).self_modulate = lyric.color()
		(%Link as Control).self_modulate = lyric.color()


## Bounces when its line is rapped, when it rhymes, or to say "this is full".
func bounce(power: float = 1.0) -> void:
	(%Punch as Punch).play(power)
