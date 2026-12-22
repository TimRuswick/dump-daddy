# Contributing

Bug reports and pull requests are welcome. For a bigger change, open an issue first so nobody
builds something that doesn't fit.

## Tests

Each test is a scene that plays the real game and prints `PASSED` or `FAILED`:

```bash
godot --headless --path . --import
godot --headless --fixed-fps 60 --path . res://tests/test_core_loop.tscn
```

| Test | Checks |
|---|---|
| `test_core_loop` | Title, job, pickups, delivery, results, played by an autopilot |
| `test_input` | Menus and driving through the real controls |
| `test_truck` | Speed, braking, drift, boost, jumps, walls, wheels and tailgate |
| `test_chaos` | Smashing, traffic, tips and fines |
| `test_one_turn_rule` | Every pickup is at most one turn away from the dump |

`measure_shift.tscn` plays whole shifts for balancing, and `screenshot_play.tscn` saves pictures of
one. The screenshots need a window, so run that one without `--headless`.

## Conventions

- Typed GDScript. File and folder names are lowercase snake_case.
- Build scenes in the editor, not in code. A scene and its script sit side by side.
- Anything that affects feel or balance is an `@export` with a `##` comment, or lives in a `.tres`
  in `assets/data/`.
- Text shown to the player is a key in `assets/data/localization/strings.csv`.
- Sounds are played by id: `Sfx.play(&"grab")`. The ids are in `assets/data/audio/sfx.json`.
- Recurring UI is one scene in `scenes/ui/components/`. Effects use the nodes in
  `scripts/components/juice/`.
- Models are `.glb` files that share one material, `assets/models/palette.tres`. Forward is -Z.
  The truck's code looks for parts named `Bed`, `Tailgate`, `WheelFL`, `WheelFR`, `WheelRL` and
  `WheelRR`.

## Art and sounds

Only add things you made yourself or that have a license allowing reuse, and say which in the pull
request.
