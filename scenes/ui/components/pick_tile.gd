@tool
class_name PickTile
extends Button
## A colored tile with a picture. Used for lyrics, beats and cars. Hovering focuses it, so mouse,
## keys and pad all behave the same. Fires on press.

## The picture.
@export var picture: Texture2D:
	set(value):
		picture = value
		_refresh()
## Color of the tile.
@export var color: Color = Color(1.0, 0.48, 0.1):
	set(value):
		color = value
		_refresh()
## On when this tile is the current choice or already in the track.
@export var chosen: bool = false:
	set(value):
		chosen = value
		_refresh()


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		mouse_entered.connect(grab_focus)
		focus_entered.connect(_refresh)
		focus_exited.connect(_refresh)


func _refresh() -> void:
	if not is_node_ready():
		return
	(%Picture as TextureRect).texture = picture
	(%Back as Panel).self_modulate = color
	(%Chosen as Control).visible = chosen
	(%Focus as Control).visible = has_focus()
