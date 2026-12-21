class_name SurfaceDef
extends Resource
## One kind of ground. Add a new surface by making a new .tres of this.

## Name used by code and tests. Never shown to the player.
@export var id: StringName
## Main color of the ground and its spray.
@export var color: Color = Color.WHITE

@export_group("Driving")
## Sideways grip. 1 is asphalt, lower slides more.
@export_range(0.1, 1.5, 0.01) var grip: float = 1.0
## Share of the car's top speed that can be reached here.
@export_range(0.1, 1.2, 0.01) var top_speed: float = 1.0
## Share of the car's acceleration that works here.
@export_range(0.1, 1.2, 0.01) var acceleration: float = 1.0
## How quickly speed above this surface's limit is lost, per second.
@export_range(0.0, 10.0, 0.1) var drag: float = 1.5
## Whether a car's rough-ground strength helps here. Off for grass, so cutting corners never pays.
@export var is_rough: bool = false

@export_group("Feedback")
## Sound id from sfx.json when a car drives onto it. Empty is silent.
@export var enter_sound: StringName
## Spray thrown up by the wheels at full speed. 0 is none.
@export_range(0.0, 1.0, 0.05) var spray: float = 0.0
## Steady camera shake at full speed. 0 is smooth.
@export_range(0.0, 1.0, 0.01) var rumble: float = 0.0
