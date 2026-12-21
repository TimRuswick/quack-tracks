class_name StudioPanel
extends Control
## The studio: pick a beat, four verse lines and a hook. Looking at a line makes the duck say it
## on the next beat. Pressing it puts it in the track, pressing it again takes it out.

## The finished track, when the player heads out to race.
signal done(track: RapTrack)
## The player wants another car.
signal back_chosen
## Something worth a nod happened. power is 0 to 1.
signal reacted(power: float)

@export var lyrics: Array[LyricDef] = []

var _beats: Array[BeatDef] = []
var _rap: RapPlayer
var _track: RapTrack = RapTrack.new()
var _tiles: Dictionary[LyricDef, PickTile] = {}
var _verse_slots: Array[TrackSlot] = []

@onready var _hook_slot: TrackSlot = %HookSlot
@onready var _go: Button = %GoButton


func setup(beats: Array[BeatDef], rap: RapPlayer) -> void:
	_beats = beats
	_rap = rap
	_track.beat = beats[1]
	_track.verse.resize(Garage.VERSE_LINES)
	for child: Node in %VerseSlots.get_children():
		_verse_slots.append(child as TrackSlot)
	for i: int in beats.size():
		var card: PickTile = %BeatCards.get_child(i) as PickTile
		card.title = beats[i].name_key
		card.note = "%d BPM" % roundi(beats[i].tempo)
		card.color = beats[i].color
		card.pressed.connect(_choose_beat.bind(i))
	var verse_index: int = 0
	var hook_index: int = 0
	for lyric: LyricDef in lyrics:
		var tile: PickTile
		if lyric.is_hook():
			tile = %HookTiles.get_child(hook_index) as PickTile
			hook_index += 1
		else:
			# One column per rhyme, so lines that rhyme stand together.
			var columns: int = (%VerseTiles as GridContainer).columns
			tile = %VerseTiles.get_child((verse_index % 4) * columns + int(verse_index / 4.0)) as PickTile
			verse_index += 1
		tile.title = lyric.text_key
		tile.color = lyric.color()
		tile.focus_entered.connect(_look_at.bind(lyric))
		tile.pressed.connect(_press.bind(lyric))
		_tiles[lyric] = tile
	_go.pressed.connect(_finish)
	(%ShuffleButton as Button).pressed.connect(_shuffle)
	(%BackButton as Button).pressed.connect(_leave)
	_rap.line_started.connect(_on_line_started)
	_rap.hook_ended.connect(_light.bind(null))


## Opens with the last track still in place, so changing one line is quick.
func open() -> void:
	_rap.play_lines = false
	_rap.play(_track)
	_refresh()
	if _track.is_complete():
		_go.grab_focus()
	else:
		(%VerseTiles.get_child(0) as Control).grab_focus()


func track() -> RapTrack:
	return _track


## The card for a line.
func tile_for(lyric: LyricDef) -> PickTile:
	return _tiles[lyric]


func _choose_beat(index: int) -> void:
	if _track.beat == _beats[index]:
		return
	_track.beat = _beats[index]
	_rap.play(_track)
	_refresh()
	reacted.emit(1.0)


func _look_at(lyric: LyricDef) -> void:
	_light(null)
	_rap.play_lines = false
	_rap.preview(lyric)


func _press(lyric: LyricDef) -> void:
	if lyric.is_hook():
		_track.hook = null if _track.hook == lyric else lyric
		Sfx.play(&"studio_place")
	elif _track.verse.has(lyric):
		_track.verse[_track.verse.find(lyric)] = null
		Sfx.play(&"ui_back")
	else:
		var free: int = _track.verse.find(null)
		if free < 0:
			# Full: the slots bounce to show why nothing was added.
			for slot: TrackSlot in _verse_slots:
				slot.bounce(0.6)
			Sfx.play(&"ui_back")
			return
		_track.verse[free] = lyric
		Sfx.play(&"studio_place", 1.0 + free * 0.08)
		if _rhymes_with_left(free):
			Sfx.play(&"studio_rhyme")
			_verse_slots[free - 1].bounce(1.5)
			reacted.emit(1.0)
		else:
			reacted.emit(0.6)
	_refresh()
	if _track.is_complete():
		_go.grab_focus()
	elif _track.hook == null and not _track.verse.has(null):
		(%HookTiles.get_child(0) as Control).grab_focus()


func _rhymes_with_left(index: int) -> bool:
	if index == 0 or _track.verse[index] == null or _track.verse[index - 1] == null:
		return false
	return _track.verse[index].rhyme == _track.verse[index - 1].rhyme


func _refresh() -> void:
	for i: int in _verse_slots.size():
		_verse_slots[i].lyric = _track.verse[i]
		_verse_slots[i].rhymes = _rhymes_with_left(i)
	_hook_slot.lyric = _track.hook
	for lyric: LyricDef in _tiles:
		_tiles[lyric].chosen = lyric == _track.hook or _track.verse.has(lyric)
	for i: int in _beats.size():
		(%BeatCards.get_child(i) as PickTile).chosen = _track.beat == _beats[i]
	var complete: bool = _track.is_complete()
	_go.disabled = not complete
	_go.focus_mode = Control.FOCUS_ALL if complete else Control.FOCUS_NONE
	# While it can't be pressed, the button says what is missing.
	var missing: int = _track.verse.count(null)
	if complete:
		_go.text = "UI_RACE"
	elif missing > 0:
		_go.text = tr("UI_LINES_LEFT").format({"count": missing})
	else:
		_go.text = "UI_NEEDS_HOOK"


## Writes a whole track at once: two pairs that rhyme and a hook.
func _shuffle() -> void:
	var rhymes: Array[int] = [0, 1, 2, 3]
	rhymes.shuffle()
	var verse: Array[LyricDef] = []
	for rhyme: int in rhymes.slice(0, 2):
		var family: Array[LyricDef] = lyrics.filter(func(lyric: LyricDef) -> bool: return lyric.rhyme == rhyme)
		family.shuffle()
		verse.append_array(family.slice(0, 2))
	_track.verse = verse
	_track.hook = lyrics.filter(func(lyric: LyricDef) -> bool: return lyric.is_hook()).pick_random()
	Sfx.play(&"studio_rhyme")
	_refresh()
	_go.grab_focus()
	reacted.emit(1.0)


func _leave() -> void:
	Sfx.play(&"ui_back")
	back_chosen.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


## Lights the line being rapped, and only that one.
func _light(spoken: TrackSlot) -> void:
	for slot: TrackSlot in _verse_slots:
		slot.set_spoken(slot == spoken)
	_hook_slot.set_spoken(_hook_slot == spoken)


## Looking at the race button plays the whole track from the top.
func _on_go_focused() -> void:
	_light(null)
	_rap.stop_preview()
	if _track.is_complete():
		_rap.play_lines = true
		_rap.play(_track)


func _on_line_started(slot: int) -> void:
	if not visible:
		return
	var line: TrackSlot = _hook_slot if slot == RapPlayer.HOOK_SLOT else _verse_slots[slot]
	_light(line)
	line.bounce()
	reacted.emit(1.0 if slot == RapPlayer.HOOK_SLOT else 0.8)


func _finish() -> void:
	Sfx.play(&"studio_done")
	done.emit(_track.duplicate())
