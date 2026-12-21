@tool
class_name ButtonPrompt
extends HBoxContainer
## Shows which key or pad button does something, next to a picture of what it does. Switches
## between keyboard and pad by itself, and lights up once the player has used it.

## The player pressed it for the first time.
signal learned

const PAD_NAMES: Dictionary[int, String] = {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}
const PAD_BUTTONS: Dictionary[int, String] = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y"}

## Whether the player last touched a pad.
static var using_pad: bool = false

## The Input Map actions this stands for. Two for left and right.
@export var actions: Array[StringName] = [&"accelerate"]
## What it does.
@export var picture: Texture2D:
	set(value):
		picture = value
		if is_node_ready():
			(%Picture as TextureRect).texture = value
## Shown in place of a key when the action is on a pad stick.
@export var stick_picture: Texture2D
## Color once it has been used.
@export var used_color: Color = Color(1.0, 0.79, 0.16)

var used: bool = false

var _shown_pad: bool = false


func _ready() -> void:
	(%Picture as TextureRect).texture = picture
	if not Engine.is_editor_hint():
		visibility_changed.connect(_refresh)
	_refresh()


## Remembers which device an input came from. The game calls this for every input.
static func note(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	note(event)
	if using_pad != _shown_pad:
		_refresh()
	if used:
		return
	for action: StringName in actions:
		if event.is_action_pressed(action):
			used = true
			modulate = used_color
			(%Punch as Punch).play()
			learned.emit()
			return


func _refresh() -> void:
	_shown_pad = using_pad
	var caps: Array[Node] = %Caps.get_children()
	for i: int in caps.size():
		(caps[i] as Control).visible = i < actions.size() and not (using_pad and i > 0)
		if i < actions.size():
			(caps[i].get_node(^"Name") as Label).text = _name_of(actions[i])
	var stick: bool = using_pad and _name_of(actions[0]) == ""
	(%Stick as TextureRect).texture = stick_picture
	(%Stick as Control).visible = stick
	(%Caps as Control).visible = not stick


## The key's letter, or the pad button's name. Empty means a stick.
func _name_of(action: StringName) -> String:
	if Engine.is_editor_hint():
		return "W"
	for event: InputEvent in InputMap.action_get_events(action):
		if using_pad and event is InputEventJoypadMotion:
			return PAD_NAMES.get((event as InputEventJoypadMotion).axis, "")
		if using_pad and event is InputEventJoypadButton:
			return PAD_BUTTONS.get((event as InputEventJoypadButton).button_index, "")
		if not using_pad and event is InputEventKey:
			var key: Key = (event as InputEventKey).physical_keycode
			# Shows the letter printed on the player's own keyboard. Headless runs have no keyboard.
			if DisplayServer.get_name() != "headless":
				key = DisplayServer.keyboard_get_keycode_from_physical(key)
			return OS.get_keycode_string(key)
	return ""
