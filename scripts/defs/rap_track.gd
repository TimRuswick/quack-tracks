class_name RapTrack
extends Resource
## A finished track: a beat, up to four verse lines and a hook. With no hook there is no boost.

@export var beat: BeatDef
## Up to four lines, one per bar. Empty places stay quiet.
@export var verse: Array[LyricDef] = []
@export var hook: LyricDef


func is_complete() -> bool:
	return beat != null and hook != null and verse.size() == 4 and not verse.has(null)
