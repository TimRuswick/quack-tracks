class_name BeatDef
extends Resource
## One backing beat: an 8-bar loop of 4 verse bars, 2 hook bars and 2 beat bars.

## Name used by code, and the folder its voice files are in.
@export var id: StringName
## Name shown in the studio, a strings.csv key.
@export var name_key: String
@export var color: Color = Color.WHITE
## The loop. Must be exactly 8 bars at this tempo.
@export var stream: AudioStream
@export_range(40.0, 220.0, 0.1, "suffix:BPM") var tempo: float = 92.0


func bar_length() -> float:
	return 240.0 / tempo


func loop_length() -> float:
	return bar_length() * 8.0
