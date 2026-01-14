# Starting a new game from this template

This is for you, not a programmer. You type the commands into a terminal (in Windows: open the
project folder, click the address bar, type `cmd`, press Enter). Or simply ask Claude to do each step.

The template gives you, ready to use: walking and looking, picking things up and using them,
chores and objectives, inner thoughts and phone messages, story beats, scares, menus and settings,
saving, the retro filter, a debug overlay and the asset gallery. All of it lives in
`addons/jhorror_core`. Nothing about *this* game (its apartment, story, text or assets) comes along.

## 1. Make the new project folder

From this project's folder, run (change the folder and the name):

```
python tools/new_game.py E:/projects/MyNextGame "My Next Game"
```

It refuses to write into a folder that already has files in it, so you cannot overwrite anything.

## 2. Go to the new folder

```
cd /d E:\projects\MyNextGame
```

## 3. Let Godot set it up

```
tools\godot.cmd --headless --path . --import
```

This takes a minute the first time. Run it a second time: it should print no lines that start with `ERROR`.

## 4. Check everything works

```
tools\godot.cmd --headless --path . -s res://tests/run_tests.gd
```

The last line must say `RESULT: 3 passed, 0 failed` (the core does not depend on any game, and the
example room plays from start to scare).

```
python tools/check_assets.py
```

must say `Asset check passed`.

## 5. Play the example room

```
tools\godot.cmd --path .
```

A dark room opens. Find the switch by the door, hold **E**, then walk to the far corner.
This shows the template working with nothing but the core.

## 6. Start Git (keeps every version safe)

```
git init
git add -A
git commit -m "Start from the jhorror template"
```

Keep it private. Many free asset packs allow use in a game but not sharing the raw files.

## 7. Make it your game

Tell Claude what the game is. These are the places things go:

| What | Where |
|---|---|
| Your levels (rooms, streets) | `game/levels/<name>/` as `.tscn` scenes |
| Models, textures, sounds | `game/assets/<source>/<pack>/`, one row per pack in `docs/ASSETS.md` |
| All player-facing text (English + Japanese) | `game/data/text/strings.csv` |
| Chores, objectives, story beats, scares, dialogue | `.tres` data files in `game/data/` |
| Credits | `CREDITS.md` |

Copy the rules section of this project's `CLAUDE.md` into the new project's `CLAUDE.md` so future
sessions follow the same asset and honesty rules.

When the first real level exists, open `project.godot` and change `run/main_scene` to it.

## If something goes wrong

- `tools\godot.cmd` not found: Godot 4.8 must be at `E:\tools\godot\4.8-stable\`, or set `GODOT_BIN`.
- Tests fail right after creating the project: run step 3 again (Godot sometimes needs two imports).
