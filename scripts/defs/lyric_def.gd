class_name LyricDef
extends Resource
## One line a duck can rap. Verse lines are one bar, hooks are two.

## Which sound a line ends on. Lines with the same sound rhyme.
enum Rhyme { ORANGE, YELLOW, BLUE, PURPLE, HOOK }

const COLORS: Array[Color] = [
	Color(1.0, 0.48, 0.1), Color(1.0, 0.79, 0.16), Color(0.18, 0.61, 0.9),
	Color(0.61, 0.36, 0.9), Color(0.07, 0.63, 0.36)]

## Name used by code. Never shown to the player.
@export var id: StringName
@export var icon: Texture2D
@export var rhyme: Rhyme = Rhyme.ORANGE
## The words, as a key in strings.csv.
@export var text_key: String
## The recording for each beat, by the beat's id.
@export var voices: Dictionary[StringName, AudioStream] = {}


func color() -> Color:
	return COLORS[rhyme]


func is_hook() -> bool:
	return rhyme == Rhyme.HOOK
