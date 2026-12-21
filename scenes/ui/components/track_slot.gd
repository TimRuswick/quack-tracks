@tool
class_name TrackSlot
extends Control
## One line of the track being written: its number and its words, or a blank to fill in.

## The line in this place, or nothing.
@export var lyric: LyricDef:
	set(value):
		var filled: bool = value != null and value != lyric
		lyric = value
		if is_node_ready():
			_refresh()
			if filled and not Engine.is_editor_hint():
				(%Punch as Punch).play()
## What stands in front of the line.
@export var label: String = "1":
	set(value):
		label = value
		if is_node_ready():
			_refresh()
## Whether this line rhymes with the one above it.
@export var rhymes: bool = false:
	set(value):
		rhymes = value
		if is_node_ready():
			_refresh()
@export var blank_color: Color = Color(1.0, 1.0, 1.0, 0.28)
@export var spoken_color: Color = Color(1.0, 0.79, 0.16)


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	(%Number as Label).text = label
	(%Words as Label).text = lyric.text_key if lyric != null else "UI_BLANK"
	(%Words as Label).self_modulate = Color.WHITE if lyric != null else blank_color
	(%Edge as ColorRect).color = lyric.color() if lyric != null else blank_color
	(%Rhyme as Control).visible = rhymes
	(%Rhyme as Label).self_modulate = lyric.color() if lyric != null else blank_color


## Lights the line up while it is being rapped.
func set_spoken(on: bool) -> void:
	(%Words as Label).self_modulate = spoken_color if on else (Color.WHITE if lyric != null else blank_color)


## Bounces when its line is rapped, when it rhymes, or to say "this is full".
func bounce(power: float = 1.0) -> void:
	(%Punch as Punch).play(power)
