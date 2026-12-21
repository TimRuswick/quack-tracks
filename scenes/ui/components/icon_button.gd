@tool
class_name IconButton
extends Button
## A button with a picture instead of words. Fires on press.

## Color of the picture.
@export var icon_color: Color = Color(0.106, 0.125, 0.2):
	set(value):
		icon_color = value
		for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			add_theme_color_override("icon_%s_color" % state, value)


func _ready() -> void:
	icon_color = icon_color
