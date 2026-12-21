@tool
class_name CarCard
extends Button
## One car in the garage: its name, its driver and three stat bars.

@export var def: CarDef:
	set(value):
		def = value
		_refresh()
@export var focus_text_color: Color = Color(0.05, 0.06, 0.11)


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		mouse_entered.connect(grab_focus)
		focus_entered.connect(_refresh)
		focus_exited.connect(_refresh)


func _refresh() -> void:
	if not is_node_ready() or def == null:
		return
	(%Name as Label).text = def.name_key
	(%Driver as Label).text = def.driver_key
	(%Edge as ColorRect).color = def.color
	(%Speed as ProgressBar).value = def.speed_stat()
	(%Pull as ProgressBar).value = def.pull_stat()
	(%Rough as ProgressBar).value = def.rough_stat()
	(%Words as CanvasItem).modulate = focus_text_color if has_focus() else Color.WHITE
