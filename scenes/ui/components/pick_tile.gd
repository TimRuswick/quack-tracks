@tool
class_name PickTile
extends Button
## A card with a title and an optional second line. Used for lyrics and beats. Hovering focuses
## it, so mouse, keys and pad all behave the same. Fires on press.

## Main text, a strings.csv key.
@export var title: String = "LYRIC_BREAD":
	set(value):
		title = value
		_refresh()
## Second line, or empty for none.
@export var note: String = "":
	set(value):
		note = value
		_refresh()
## Color of the edge, and of the whole card while chosen.
@export var color: Color = Color(1.0, 0.48, 0.1):
	set(value):
		color = value
		_refresh()
## On when this card is the current beat, or a line that is in the track.
@export var chosen: bool = false:
	set(value):
		chosen = value
		_refresh()
@export var text_color: Color = Color(0.93, 0.94, 0.98)
@export var focus_text_color: Color = Color(0.05, 0.06, 0.11)


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		mouse_entered.connect(grab_focus)
		focus_entered.connect(_refresh)
		focus_exited.connect(_refresh)


func _refresh() -> void:
	if not is_node_ready():
		return
	(%Title as Label).text = title
	(%Note as Label).text = note
	(%Note as Control).visible = note != ""
	(%Edge as ColorRect).color = color
	(%Fill as ColorRect).color = Color(color, 0.5)
	(%Fill as Control).visible = chosen and not has_focus()
	(%Title as Label).self_modulate = focus_text_color if has_focus() else text_color
	(%Note as Label).self_modulate = Color(focus_text_color, 0.75) if has_focus() else Color(text_color, 0.65)
