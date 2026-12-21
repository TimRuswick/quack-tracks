@tool
class_name TextButton
extends Button
## A menu entry: words on a slanted bar. Hovering focuses it, so mouse, keys and pad behave the
## same. Fires on press.


func _ready() -> void:
	if not Engine.is_editor_hint():
		mouse_entered.connect(func() -> void:
			if focus_mode != Control.FOCUS_NONE and not disabled:
				grab_focus())
