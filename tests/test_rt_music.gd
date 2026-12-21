extends Node
## Plays a full track in a real race and checks that every line, the hook and the boost land on
## the bar. Runs in real time, about 20 s.

@onready var _race: Race = %Race

var _slots: Array[int] = []
var _worst: float = 0.0


func _ready() -> void:
	get_tree().create_timer(50.0).timeout.connect(func() -> void:
		print("test_rt_music FAILED: timed out")
		get_tree().quit(1))
	var passed: Variant = await _run()
	await _quiet()
	if passed == true:
		print("test_rt_music PASSED")
		get_tree().quit()
	else:
		print("test_rt_music FAILED")
		get_tree().quit(1)


func _run() -> bool:
	var beats: PackedStringArray = ["slow_heavy", "middle", "quick"]
	var lyrics: Array[LyricDef] = []
	for file: String in DirAccess.get_files_at("res://assets/data/lyrics"):
		lyrics.append(load("res://assets/data/lyrics/" + file) as LyricDef)
	assert(lyrics.size() == 20)
	for beat_id: String in beats:
		var beat: BeatDef = load("res://assets/data/beats/%s.tres" % beat_id) as BeatDef
		assert(absf(beat.stream.get_length() - beat.loop_length()) < 0.02, "%s is not 8 bars long" % beat_id)
		for lyric: LyricDef in lyrics:
			var room: float = beat.bar_length() * (2.0 if lyric.is_hook() else 1.0) + RapPlayer.LEAD
			assert(lyric.voices[beat.id].get_length() <= room + 0.02, "%s is too long for %s" % [lyric.id, beat_id])
			assert(tr(lyric.text_key) != lyric.text_key, "%s has no words" % lyric.id)

	var track: RapTrack = RapTrack.new()
	track.beat = load("res://assets/data/beats/quick.tres") as BeatDef
	track.verse.assign(lyrics.filter(func(l: LyricDef) -> bool: return not l.is_hook()).slice(0, 4))
	track.hook = lyrics.filter(func(l: LyricDef) -> bool: return l.is_hook())[0]
	assert(track.is_complete())
	var rap: RapPlayer = _race.rap
	rap.line_started.connect(func(slot: int) -> void:
		_slots.append(slot)
		_worst = maxf(_worst, rap._mixed() - (slot * track.beat.bar_length() - RapPlayer.LEAD) if slot > 0 else 0.0))
	var defs: Array[CarDef] = []
	for id: String in ["greenhead", "breadwinner", "puddle_jumper"]:
		defs.append(load("res://assets/data/cars/%s.tres" % id) as CarDef)
	_race.begin(defs[0], [defs[1], defs[2]], track)
	await _race.started
	assert(not _race.cars[0].boosting)
	await rap.hook_started
	var from: float = rap._heard()
	assert(absf(from - 4.0 * track.beat.bar_length()) < 0.05, "the hook must land on bar 5")
	assert(_race.cars[0].boosting and not _race.cars[1].boosting, "the hook boosts the player only")
	assert(rap.hook_charge() > 0.95)
	await rap.hook_ended
	var lasted: float = rap._heard() - from
	assert(absf(lasted - 2.0 * track.beat.bar_length()) < 0.05, "the boost lasts two bars")
	assert(not _race.cars[0].boosting)
	print("lines %s, latest voice start %.0f ms, boost at %.2f s for %.2f s" % [_slots, _worst * 1000.0, from, lasted])
	assert(_slots == [0, 1, 2, 3, 4])
	assert(_worst < 0.06, "voices must start inside their quiet lead")
	return true


## Stops the music and gives the audio thread time to let go of it before quitting.
func _quiet() -> void:
	_race.stop()
	for i: int in 6:
		OS.delay_msec(20)
		await get_tree().process_frame
