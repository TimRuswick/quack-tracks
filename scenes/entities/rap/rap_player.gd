class_name RapPlayer
extends Node
## Plays a RapTrack and is the one beat clock for the game. Everything that has to land on the
## music (the boost, the hook ring, duck nods, studio previews) listens to this.

## A beat of the bar was heard. index is 0 to 3.
signal beat_hit(index: int)
signal hook_started
signal hook_ended
## A line reached its bar line. slot is 0 to 3 for the verse, 4 for the hook.
signal line_started(slot: int)

## Every voice file starts this long before its bar line, so a word's first consonant can come
## early. Recordings have to be cut with the same lead.
const LEAD: float = 0.2
const HOOK_SLOT: int = 4
const HOOK_BAR: int = 4
const HOOK_BARS: int = 2
const SLOTS: int = 5

@export_group("Feel")
## A line that couldn't start on time is skipped if it is later than this. Counted from the start
## of its file, LEAD before the bar line.
@export_range(0.05, 1.0, 0.05, "suffix:s") var latest_start: float = 0.45

## Off keeps the lines quiet, so the studio can play single lines over the beat.
@export var play_lines: bool = true

var track: RapTrack
## True while the hook is being heard.
var in_hook: bool = false
## How late the last voice was started, in seconds.
var last_delay: float = 0.0

var _loops: int = 0
var _last_position: float = 0.0
var _next_line: int = 0
var _last_beat: int = -1
var _spoken_slot: int = -1
var _spoken_at: float = 0.0
var _preview: LyricDef
var _preview_at: float = 0.0

@onready var _beat: AudioStreamPlayer = %Beat
@onready var _voices: Array[AudioStreamPlayer] = [%VoiceA, %VoiceB]


func _ready() -> void:
	set_process(false)


func play(new_track: RapTrack) -> void:
	stop()
	track = new_track
	var ogg: AudioStreamOggVorbis = track.beat.stream as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
	_beat.stream = track.beat.stream
	_beat.play()
	_loops = 0
	_last_position = 0.0
	_next_line = 0
	_last_beat = -1
	_spoken_slot = -1
	_preview = null
	set_process(true)


func stop() -> void:
	_beat.stop()
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
	set_process(false)
	if in_hook:
		in_hook = false
		hook_ended.emit()


## Says one line, starting on the next beat of the bar.
func preview(lyric: LyricDef) -> void:
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
	_preview = lyric
	var beat_length: float = track.beat.bar_length() / 4.0
	_preview_at = ceilf((_mixed() + LEAD) / beat_length) * beat_length - LEAD


## Drops a line that preview() is about to say, or is saying.
func stop_preview() -> void:
	_preview = null
	for voice: AudioStreamPlayer in _voices:
		voice.stop()


func is_playing() -> bool:
	return is_processing()


## How close the next hook is: 0 right after a hook, 1 as it lands. While the hook plays it runs
## back from 1 to 0, so a gauge can drain. 0 for a track without a hook.
func hook_charge() -> float:
	if not is_playing() or track.hook == null:
		return 0.0
	var bar: float = fposmod(_heard(), track.beat.loop_length()) / track.beat.bar_length()
	if in_hook:
		return clampf(1.0 - (bar - HOOK_BAR) / HOOK_BARS, 0.0, 1.0)
	return clampf(fposmod(bar - HOOK_BAR - HOOK_BARS, 8.0) / (8.0 - HOOK_BARS), 0.0, 1.0)


## Seconds of music mixed so far, over all loops.
func _mixed() -> float:
	return _loops * track.beat.loop_length() + _last_position


## Seconds of music the player has heard so far.
func _heard() -> float:
	return maxf(_mixed() - AudioServer.get_output_latency(), 0.0)


func _process(_delta: float) -> void:
	var length: float = track.beat.loop_length()
	var now: float = _beat.get_playback_position() + AudioServer.get_time_since_last_mix()
	now = minf(now, length)
	if now < _last_position - length * 0.5:
		_loops += 1
		_last_position = now
	else:
		_last_position = maxf(now, _last_position)
	_start_lines()
	if _preview != null and _mixed() >= _preview_at:
		var voice: AudioStreamPlayer = _voices[0]
		voice.stream = _preview.voices[track.beat.id]
		voice.play(_mixed() - _preview_at)
		_preview = null

	var bar_length: float = track.beat.bar_length()
	var heard: float = _heard()
	if _spoken_slot >= 0 and heard >= _spoken_at:
		var slot: int = _spoken_slot
		_spoken_slot = -1
		line_started.emit(slot)
	var beat: int = int(heard / bar_length * 4.0)
	if beat != _last_beat:
		_last_beat = beat
		beat_hit.emit(beat % 4)
	var bar: float = fposmod(heard, length) / bar_length
	var hook_now: bool = track.hook != null and bar >= HOOK_BAR and bar < HOOK_BAR + HOOK_BARS
	if hook_now != in_hook:
		in_hook = hook_now
		if in_hook:
			hook_started.emit()
		else:
			hook_ended.emit()


func _start_lines() -> void:
	var slot: int = _next_line % SLOTS
	var due: float = int(float(_next_line) / SLOTS) * track.beat.loop_length() + slot * track.beat.bar_length() - LEAD
	var late: float = _mixed() - due
	if late < 0.0:
		return
	_next_line += 1
	var lyric: LyricDef = track.hook if slot == HOOK_SLOT else \
			(track.verse[slot] if slot < track.verse.size() else null)
	if not play_lines or lyric == null or late > latest_start:
		return
	var voice: AudioStreamPlayer = _voices[_next_line % _voices.size()]
	voice.stream = lyric.voices[track.beat.id]
	voice.play(late)
	last_delay = late
	_spoken_slot = slot
	_spoken_at = due + LEAD
