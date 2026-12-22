# Dump Daddy

A low-poly arcade driving game about picking up trash far too fast. Take a job at the dump, tear
through a neighborhood, fling the garbage into your truck and get back before the clock runs out.
Inspired by Crazy Taxi, made with [Godot](https://godotengine.org) 4.8.

It's an early version: one town, two neighborhoods, five kinds of trash, and stand-in sounds.

## Play

1. Install Godot 4.8 or newer (the standard version, not .NET).
2. Clone this repo and import `project.godot` in Godot's project manager.
3. Press F5.

Or from a terminal, in the project folder:

```bash
godot --headless --path . --import    # once, after cloning
godot --path .                        # play
godot --path . -e                     # open the editor
```

The first import prints a few errors about fonts that aren't imported yet. They're harmless and don't
come back.

| Control | Keyboard | Gamepad |
|---|---|---|
| Drive | WASD or arrows | Left stick, RT and LT |
| Drift | Space | A |
| Methane boost | Shift | X |
| Put a stuck truck back on the road | R | Y |
| Pause | Esc | Start |

## How it works

- **Pick a job** by driving through an arch at the dump.
- **Grab trash** by driving close to it. It flies into the hopper on its own.
- **Dump it** on the tipping pad to get paid and win back time. Fresh trash pays more.
- **Smash things.** In the Flats it earns tips. On Snob Hill it costs fines, but the jobs pay better.

## Change it

Most of the game can be tuned in the Godot editor without touching code:

| What | Where |
|---|---|
| Truck handling | `assets/data/vehicles/trash_truck.tres` |
| Jobs, trash and neighborhoods | `assets/data/jobs/`, `trash/`, `neighborhoods/` |
| Clock, chains and ranks | `assets/data/run_rules.tres`, `assets/data/ranks/` |
| Things to smash | `assets/data/smash/` and `scenes/entities/smash/` |
| The town | `scenes/levels/town/` |
| All text | `assets/data/localization/strings.csv` |
| Sounds | `assets/data/audio/sfx.json` |

See [CONTRIBUTING.md](CONTRIBUTING.md) for the tests and the project's conventions.

## License

The code, models, sounds and other art are under the [MIT License](LICENSE), except:

- **Lilita One** and **Fira Sans** (`assets/fonts/`) are under the SIL Open Font License. The full
  texts are next to the fonts.
- **`icon.svg`** is the Godot logo by Andrea Calabró, under
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
