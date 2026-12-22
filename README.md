# Quack Tracks

A 3D arcade racer about ducks who rap. Pick a car, write a rap track, then race one lap to it.
The hook you wrote is your speed boost.

*ALL GAS. NO GEESE.*

Made with [Godot](https://godotengine.org) 4.8. This is an early version: one circuit, three cars,
three beats and twenty rap lines.

## Play

1. Install Godot 4.8 or newer (the standard version, not .NET).
2. Clone this repo.
3. Open `project.godot` in Godot and press F5. Or, from this folder:

```bash
godot --path . --headless --import    # once after cloning
godot --path .
```

The very first import prints a few errors about the font and the theme, because the theme loads
before the fonts are ready. They're harmless and don't come back.

## Controls

| | Keyboard | Gamepad |
|---|---|---|
| Steer | A / D or left / right | Left stick |
| Gas | W or up | Right trigger |
| Brake (hold it in a turn to slide) | S or down | Left trigger |
| Back on track | R | Y |
| Pause | Esc | Start |
| Menus | Arrows and Enter, or the mouse | Stick and A |

There is no boost button. Your hook plays by itself, so know your track and be pointed at a
straight when it lands.

## Find your way around

| Folder | What is in it |
|---|---|
| `scenes/screens/` | The game flow, garage and studio, race |
| `scenes/levels/big_pond/` | The circuit and its scenery |
| `scenes/entities/` | Car, road, surfaces, camera, rap player |
| `scenes/ui/components/` | Reusable menu and race display parts |
| `scripts/components/` | Driving, juice effects, scenery that bounces to the beat |
| `assets/data/` | Cars, surfaces, beats, lyrics, sounds and all on-screen text |
| `tests/` | Test scenes and screenshot scenes |

Most things can be changed in the Godot editor without touching code:

- **Car handling:** `assets/data/cars/*.tres`. Every value has a tooltip.
- **Grip and drag on mud, water and grass:** `assets/data/surfaces/*.tres`.
- **Laps:** `laps` on the root node of the track scene.
- **On-screen text:** `assets/data/localization/strings.csv`.
- **A new rap line:** a `LyricDef` in `assets/data/lyrics/` with one recording per beat, a text key
  in `strings.csv`, and a place in the `lyrics` list in `studio_panel.tscn`. Each recording starts
  0.2 seconds before its bar line.
- **A new beat:** a `BeatDef` in `assets/data/beats/`. The loop must be exactly 8 bars.

## Tests

Run one test scene at a time, after importing the project:

```bash
godot --path . --headless --fixed-fps 60 res://tests/test_race.tscn
```

It prints `test_race PASSED`. No `PASSED` line means it failed. Leave out `--fixed-fps 60` for
`test_rt_music`, which checks the audio timing in real time.

The `tests/screenshot_*.tscn` scenes save pictures and need a window, so run them without
`--headless`.

## Contributing

`CLAUDE.md` holds the project's conventions, for people as well as AI coding tools. In short:
typed GDScript, layout in scenes and not in code, tunable values as documented exports, and no
text or sound paths in scripts.

## License

The code, art, music, sounds and voices are under the [MIT License](LICENSE).

The one exception is the Saira Condensed font by Omnibus-Type, which is under the
[SIL Open Font License 1.1](assets/fonts/OFL.txt).
