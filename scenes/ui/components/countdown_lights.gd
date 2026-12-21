class_name CountdownLights
extends PanelContainer
## Three red lamps that light one by one, then all turn green.

@export var off_color: Color = Color(0.25, 0.28, 0.38)
@export var ready_color: Color = Color(0.9, 0.22, 0.18)
@export var go_color: Color = Color(0.2, 0.85, 0.4)


## lit is how many lamps are on. go turns all of them green.
func show_state(lit: int, go: bool) -> void:
	var index: int = 0
	for child: Node in %Lamps.get_children():
		var lamp: Panel = child as Panel
		lamp.self_modulate = go_color if go else (ready_color if index < lit else off_color)
		if go or index == lit - 1:
			(lamp.get_node(^"Punch") as Punch).play()
		index += 1
