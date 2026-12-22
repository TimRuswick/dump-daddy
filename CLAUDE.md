# Dump Daddy

Godot 4.8 (GL Compatibility) project. Open source: only add art, sounds, fonts and code whose license
allows it, and never anything private. `README.md` and `CONTRIBUTING.md` are for the public.

The author's copy of this repo sits in a workspace folder. If `../CLAUDE.md` exists, read it first: it
says where tools, screenshots, source files and docs go (never in this repo). Every `../` path below
exists only there.

- Design: `../DOCS/GAME-DESIGN.md`. Tasks: `../TO-DO.md`.
- Folders: `assets/` (sprites/<category>/, audio/sfx|music, data, fonts, shaders, themes),
  `autoload/`, `scenes/` (screens, levels, entities, ui, effects; each scene's script beside it),
  `scripts/` (systems, components, defs), `tests/`. Folder and file names are lowercase
  snake_case: rename incoming art (no capitals, hyphens or spaces).
- Models: `assets/models/<set>/*.glb`, built by `../TOOLS/models/`. Look: `../DOCS/art-audio/ART-GUIDE.md`.
- Art planned but not used yet: `assets/sprites/incoming/<category>/`.

## Conventions

- **Text.** Every player-visible string is a key in `assets/data/localization/strings.csv`
  (`keys,en`). Labels in scenes hold keys; code uses `tr("KEY")`. Run `--headless --import`
  after editing the CSV or the game shows raw keys.
- **Sound.** Code plays sounds by id from `assets/data/audio/sfx.json` / `music.json`, never by
  file path. A new effect gets a row (empty path until it has a sound).
- **Tests** are scenes in `tests/` that `assert` and print `... PASSED`. Screenshot harnesses
  save through `Shots.save(img, name)` (`tests/shots.gd`) to `../TOOLS/SHOTS/`.

## Human-Editable Project

- This is a Godot 4 project using typed GDScript. A human must be able to open it in the editor and
  understand, tweak, and rearrange everything visually.
- Static structure (nodes, hierarchy, positions, sizes, sprites, collision shapes, UI layout) lives
  in .tscn files, never built in code. Code only instances scenes at runtime when the count is
  dynamic, using an exported or preloaded `PackedScene`.
- Layout lives in the scene. UI uses Containers, anchors, and size flags.
- Write valid .tscn files and say which scenes to open and check after changes.

## Exposed Variables

- Any value that affects feel or balance is an `@export`: speeds, damage, cooldowns, timings, ranges,
  spawn rates, colors, sizes, curves. No magic numbers.
- Use `@export_range`, `@export_enum`, `@export_flags`, and `@export_group`. Add a `##` doc comment
  above every export so the inspector tooltip explains it and its units.
- Prefer Curve and Gradient resources for anything feel-related.

## Data in Resources

- Game data is custom Resource classes with `class_name` (in `scripts/defs/`), saved as .tres in
  `assets/data/<kind>/`. Adding new content means creating a .tres, not editing code.
- Resources hold shared visual identity (icon, name, color, description) so every display of that
  thing matches. Names and descriptions are `strings.csv` keys.
- Exception: a game that already keeps game data in JSON (a `construct-to-godot-port` port, for
  example) stays on JSON. When merging these rules into one, replace the `.tres` rules above with how
  that game stores its data.
- `assets/data/audio/*.json` and `assets/data/localization/strings.csv` stay as they are: they're
  lookup tables, not game content.

## Reusable UI

- All recurring UI must use reusable, editor-editable scenes, with layout owned by the scene and not
  by code.
- One scene per element type in `scenes/ui/components/`. Check there before making anything new.
- Small variations are exported options. Inherited scenes only when the layout genuinely differs.
- Visual components use `@tool` for live editor preview, with runtime logic guarded by
  `Engine.is_editor_hint()`.
- One shared Theme (`assets/themes/`) for fonts, colors, and styles. Avoid per-node overrides unless
  there's a noted reason.
- Text and icons must never overlap, even with long text or large numbers.

## Structure

- Reference nodes with `%UniqueName` or exported node references, not long paths.
- Cross-scene communication goes through exports or signals.
- Favor composition: reusable behavior as child component nodes (`scripts/components/`).
- Inputs use named Input Map actions. Collision layers are named. Keep autoloads minimal and explain
  each one.
- Use the project's top-level folders, and organize by feature inside them
  (`scenes/entities/<feature>/`). Scene and script sit side by side with matching names.

## Snappiness & Polish

- Instant, responsive feel is a core design pillar.
- Screen changes are straight cuts. Any animation plays on the new screen as its arrival, never as a
  wait before it. Buttons fire on press, and input never waits on an animation.
- Preload by default. Pool frequently spawned objects. Warm up effects during load moments.
- Frame budget is 16.6 ms.
- No artificial delays without a gameplay justification, documented in the export's doc comment. List
  any that stay, with why.
- Don't break player immersion. Minimize interruptions and let the player skip non-essential things.
- Cut waiting, keep meaningful feedback.
- Check new features for hitches and load times before calling them done.
- The `polish-pass` skill audits and enforces this.

## Juice

- All new features need juice that is fast, readable, and scaled to importance.
- Use the reusable juice components (`scripts/components/juice/`). Don't hand-write one-off tween
  chains.
- Feedback starts on the same frame as the input. Nothing important waits for an animation.
- Hit pause never freezes UI or input.
- Juice must communicate something: what happened, how big it was, where to look. Keep the screen
  readable.
- Save the biggest effects for the rarest moments. Respect the reduced shake and flashing options.

## Clarity

- The game should be playable with no tutorial.
- Every interaction gets instant feedback.
- Hover and focus preview what will happen before the player commits.
- Visual hierarchy makes the most important thing the most noticeable.
- Interactive things look interactive. Colors, icons, and sounds mean the same thing everywhere.
- Disabled or locked elements always explain why.
