# CLAUDE.md: LOST PROPERTY | 忘れ物

First-person Japanese slow-burn horror (Godot 4.8, typed GDScript). The user directs and is **not a programmer**:
explain in plain language. Full brief: `PROMPT.md`. Story: `docs/STORY.md`. Roadmap: `docs/ROADMAP.md`.

## Rules that override everything

1. **We never generate assets with AI ourselves.** Changed by the user on 19 Dec 2026: third-party assets that
   were made or assisted by AI **may** be used, but every one must be marked `AI: yes` in `docs/ASSETS.md` and
   listed to the user. Unknown = treat as possibly AI and say so.
   Voices (user, 22 Dec 2026): VOICEVOX was tried and rejected by the user. Characters speak with wordless
   murmurs made in code by `tools/make_murmurs.py` (sound synthesis, no AI voice model; user allowed us to make
   a voice), one voice per character, played by JHTalkSounds; registered as `made_here/murmurs`, AI: yes.
   **Everything must be free** (user decision, 19 Dec 2026).
2. **Never model props in code.** No props built from primitives, CSG or Blender scripts. Missing asset means leave it
   out, or use a grey `PLACEHOLDER_*` node and report it. Exception: the plain room shell (walls, floor, ceiling,
   simple trim, collision) textured with sourced textures.
3. **Commercial-use licence with recorded proof** for every asset. No proof means not used.
4. **No real brands** (stores, food, logos, messaging apps). Check textures inside packs too.
5. **Stop at each checkpoint** and wait for approval. Never build past the current part.
6. **Be honest.** Never claim something works without running it. Report weak, missing and placeholder items first.

## Asset policy

- Accept: CC0, CC BY (credit), custom licences that clearly allow commercial games, OFL fonts.
- Reject: NC, ND, editorial-only, no/unclear licence, rips, re-uploads. **Ask before share-alike.**
- AI evidence, strongest first: page/site states no generative AI; published before 2022; WIP/wireframes/long
  consistent history. Still record this for every asset; AI-made assets are allowed but must be flagged `AI: yes`.
  Prefer human-made when quality is equal. Read comments.
- "NoAI" / "No AI training" licences are **not** proof of human-made.
- Register every pack in `docs/ASSETS.md` (one row per pack) with its licence file beside it.
  `python tools/check_assets.py` must pass.
- Downloads: direct only where the site openly allows (Poly Haven API: read terms, generic User-Agent, credit).
  Never bypass logins/paywalls/limits, never ask for passwords. Logged-in sites: give the user a list, they drop
  files into `_inbox/`.
- Archives are untrusted: unpack each into its own new folder, never run anything inside.
- Unify mixed assets: 1 unit = 1 m, one texture density, shared materials, limited palette. Consistency > quality.

## Folder rules

```
addons/jhorror_core/   Reusable core. MUST NOT reference /game (tests/test_core_isolation enforces this).
game/                  This game only: assets/<source>/<pack>/, levels/, data/
examples/minimal_room/ Demo using only the core
tests/  tools/  docs/  _inbox/ (git-ignored except README)
```

- Content is data: chores, objectives, dialogue, story beats and scares are `Resource` files (`.tres`).
  A simple "go there, hold E" chore must need no new code.
- Systems talk through signals and the `EventBus` autoload. Small components, no giant managers.
- Static layout lives in `.tscn` files editable in the editor. No runtime room building.
- Tool scripts that generate scenes must set `owner` on every node; reopen the scene to prove it saved.
- Never invent resource UIDs; let Godot create them.
- All player-facing text lives in `game/data/text/strings.csv` (`key,en,ja`). Never in scripts.
  Japanese lines are marked `needs_native_review` until a human checks them.
- Any new warning or error in the Godot log is a bug.

## Commands

Godot (pinned **4.8-stable**, standard build, not .NET): `tools/godot.cmd` wraps the console exe.

```
tools\godot.cmd --headless --path . --import          # import assets
tools\godot.cmd --headless --path . -s res://tests/run_tests.gd   # logic tests
tools\godot.cmd --path . -- --dev-scene=<scene> --dev-marker=<name> --dev-shot=<file.png> --dev-quit
python tools/check_assets.py                          # asset register check
```

Headless mode does not render. Screenshots need a real window; open and inspect every one.

## Git

Local, private repo. **Never push without asking.** Small clear commits. Tag the end of Part 1 `part-1`.

## Current status

- Part 1 (apartment) complete, tagged `part-1`; at Checkpoint B waiting for the user's approval.
- Next (user decision 19 Dec 2026): Part 2, leave home, walk at night to the konbini, an evening-shift clerk hands
  over (time clock, task list) and leaves, so Haru is alone. New asset hunt first (corridor, street, store, NPC).
- Build: `tools\godot.cmd --headless --path . --export-release "Windows Desktop" build/windows/LostProperty.exe`
- Part 2 (night walk, Yoake Mart, clerk handover) built with the Japanese street, houses, konbini drinks and
  shop door fix; 14/14 headless tests pass. Waiting for the user's Part 2 checkpoint approval. Earlier note: `tools/build_night_walk.gd` ->
  `game/levels/night_walk/night_walk.tscn`; tested headless (`tests/test_part2_flow.gd`). Not yet seen by the user.
- Part 2 night shift (user, 21 Dec 2026): after Sasaki leaves, four konbini jobs (2 customers, restock 3 gaps, bin 3 expired
  onigiri, sweep 3 dirt patches); the end card comes when the list is done. Customers walk via `game/scripts/konbini_customers.gd`.
- Game windows allowed (user, 21 Dec 2026) to check visuals: batch screenshots in one run and always quit.
- Part 2 polish (user, 22 Dec 2026): staff room with a door, radio, customer choices, scarier Sonoda, right-click
  put-back needs looking at the ghost spot, a pool of konbini mini-games where each night draws a few.
  Built 22 Dec: office (事務所) with JHSwingDoor + CCTV, office radio (JHRadio, Kevin MacLeod CC BY), reply choices
  (JHChoice, keys 1-4), hunched Sonoda (JHHunchPose), put-back ghost, JHJobDraw pool of 6 jobs drawn 3 per night at
  door lock (test sets all six). Murmur voices in (no VOICEVOX). New yard houses in (PSX Japanese House).
  Customer talks are mini cutscenes (JHChoice conversation: centred clickable replies, no timer, lore lines);
  cleaning shows the tool working (JHInteractable work_motion); scanned items pass a red scan line (JHUseMotion).
  22 Dec: modern till (Korean POS set, logos painted out), mop + bucket for the spill, bar towel for the glass.
  People restyled PS1-horror (user choice): Katcho Free Characters (CC0). Sasaki = John Doe, Sonoda = Granny
  (hunched, arm tracks removed), customers = the pack's office man/woman with their own (zombie-ish) idle/walk.
  Granny/John Doe were converted .blend -> .glb with portable Blender 4.2 in E:/tools/blender (the .dae copies
  do not bind to their skeletons in Godot). Rocketbox people removed.
- Other tools: `tools/build_apartment.gd`, `tools/build_minimal_room.gd`, `tools/build_gallery.gd`,
  `tools/contact_sheet.gd` (window), `tools/measure_fps.gd` (window), `tools/new_game.py`.
