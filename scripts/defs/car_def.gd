class_name CarDef
extends Resource
## One car and the duck that drives it. Add a new car by making a new .tres of this.

## Name used by code and tests.
@export var id: StringName
## The car's looks: a scene with a CarVisual at its root.
@export var model: PackedScene
## The car's main color, used for its icon and position marker.
@export var color: Color = Color.WHITE
## The car's name, a strings.csv key.
@export var name_key: String
## The line about its driver, a strings.csv key.
@export var driver_key: String

@export_group("Speed")
## Top speed on asphalt.
@export_range(10.0, 100.0, 0.5, "suffix:m/s") var top_speed: float = 48.0
## Acceleration from a standstill.
@export_range(1.0, 60.0, 0.5, "suffix:m/s²") var acceleration: float = 22.0
## Share of the acceleration left as speed rises: x is speed (0 to 1 of top speed), y is the share.
@export var acceleration_curve: Curve
## Slowing down with the brake held.
@export_range(1.0, 100.0, 0.5, "suffix:m/s²") var braking: float = 38.0
## Slowing down with no pedal held.
@export_range(0.0, 30.0, 0.5, "suffix:m/s²") var coasting: float = 6.0
## Top speed in reverse.
@export_range(1.0, 30.0, 0.5, "suffix:m/s") var reverse_speed: float = 10.0

@export_group("Steering")
## Fastest the car can turn at low speed.
@export_range(0.5, 5.0, 0.05, "suffix:rad/s") var turn_rate: float = 2.1
## Share of the turn rate left as speed rises: x is speed (0 to 1 of top speed), y is the share.
@export var turn_curve: Curve
## Tightest circle at crawling speed.
@export_range(1.0, 20.0, 0.5, "suffix:m") var min_radius: float = 6.0
## How quickly the wheels follow the stick or keys, in full turns per second.
@export_range(1.0, 40.0, 0.5) var steer_speed: float = 5.0
## How quickly the wheels straighten when the stick is let go.
@export_range(1.0, 40.0, 0.5) var steer_return: float = 8.0

@export_group("Grip")
## How quickly sideways sliding stops, per second. Higher is more planted.
@export_range(0.5, 30.0, 0.1) var grip: float = 6.5
## Grip while braking in a turn. Lower slides wider.
@export_range(0.5, 30.0, 0.1) var slide_grip: float = 2.9
## Extra turning while braking in a turn. This is what makes the slide tighter.
@export_range(1.0, 3.0, 0.05) var slide_turn: float = 1.55
## Share of the normal braking used while sliding, so a slide keeps some speed.
@export_range(0.0, 1.0, 0.05) var slide_braking: float = 0.3
## Share of the speed lost to cornering that is given back. 1 means turning costs no speed.
@export_range(0.0, 1.0, 0.05) var corner_speed_kept: float = 0.6

@export_group("Rough ground")
## How much of the penalty on mud, water and grass is ignored. 0 is none, 1 is all of it.
@export_range(0.0, 1.0, 0.05) var rough_strength: float = 0.0

@export_group("Boost")
## Top speed while the hook plays, as a multiple of the normal one.
@export_range(1.0, 2.0, 0.01) var boost_speed: float = 1.28
## Acceleration added while the hook plays.
@export_range(0.0, 60.0, 0.5, "suffix:m/s²") var boost_push: float = 16.0


## Fastest turn in rad/s at a speed in m/s, without sliding.
func turn_limit(speed: float) -> float:
	var most: float = turn_rate * turn_curve.sample_baked(clampf(speed / top_speed, 0.0, 1.0))
	return minf(most, speed / min_radius)


## The three bars in the garage, 0 to 1. Worked out from the real values, so they never lie.
func speed_stat() -> float:
	return clampf(inverse_lerp(45.0, 50.5, top_speed), 0.05, 1.0)


func pull_stat() -> float:
	return clampf(inverse_lerp(16.0, 28.0, acceleration), 0.05, 1.0)


func rough_stat() -> float:
	return clampf(0.2 + rough_strength * 1.8, 0.05, 1.0)
