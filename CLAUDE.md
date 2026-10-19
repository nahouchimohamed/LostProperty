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

- Parts 1 and 2 approved by the user. 22-23 Dec 2026 (user asleep, told to build the rest without stopping):
  the whole game is built: five nights, three endings, title screen. Plan + checklist: `docs/PLAN_FULL_GAME.md`.
  Downloads the user should fetch: `docs/DOWNLOADS_NEEDED.md`. Not yet seen by the user.
- Flow: title (`game/levels/title/title.tscn`, main scene) -> flat (apartment.tscn, night N) -> walk + shift
  (night_walk.tscn, night N) -> clock out at 06:00 -> day card -> next night. `LPGame` (game/scripts/lp_game.gd)
  keeps the night in Story `run_night`; flags starting `run_` survive Story.reset(). Each night autosaves at home.
- Night 1 = Parts 1 and 2 as approved (their beats require `night_1`), plus the rest of the shift. Shift clock:
  core JHShiftClock (22:00-06:00, holds at 01:50 until the jobs are done and at 05:40 until `night_beats_done`).
- Store nights: `tools/build_night_walk.gd` -> `_night_store`, `_lost_room`, `_night_beats`, `_late_night_talks`;
  events in `game/scripts/night_events.gd` (pale customer, cameras, door ring, Custodian, endings).
  Home nights: `tools/build_apartment.gd` (`_night_props`, `_night_beats`, `night_jobs`).
- Tests: `tests/test_nights.gd` (nights 2-4), `tests/test_endings.gd` (3 endings), shared steps in
  `tests/night_test_base.gd`. Text check: `python -I tools/check_strings.py`. Credits are generated:
  `python -I tools/make_credits.py` (from docs/ASSETS.md). Japanese review list: `docs/NATIVE_REVIEW.md`.
- Story editor (user, 25 Dec 2026): `tools/story_editor.cmd` (page at 127.0.0.1:8766) shows every night's beats,
  lines, choices and whether each answer changes the story. Word edits go straight into strings.csv (changing the
  English sets `_review` to `needs_translation_update`: rewrite the Japanese, set it back to `needs_native_review`).
  Bigger changes are drafts in `docs/story_drafts.json`. When the user says they changed the story: build every open
  draft into the build scripts (rebuild, test), then set its `status` to `done` with a short `reply_claude`; read the
  open `text_edit` drafts too (fix story/Japanese/voice fallout) and close them the same way.
- Voices: the user can record lines with `tools/voice_studio.cmd` (new spoken lines need furigana in
  `game/data/text/furigana.txt`). The user deleted their first three takes (backups in `_inbox/voice_backup`).
- Earlier notes on Part 2 (still true): JHJobDraw pool of 6 jobs, 3 per night; Katcho PS1-style people;
  game windows only on the side monitor without focus (scratchpad runwin.sh), launch for the user only if asked.
  Granny/John Doe were converted .blend -> .glb with portable Blender 4.2 (E:/tools/blender); the .dae copies do
  not bind to their skeletons in Godot. Theora video: encode through that Blender (this ffmpeg's libtheora is broken).
  vinrax PSX models (scientist = Custodian, secretary = pale customer / camera figure) have no clips; they are
  posed with core JHBonePose, and their mesh boxes ignore the skeleton (height = the box's longest side).
- Build: `tools\godot.cmd --headless --path . --export-release "Windows Desktop" build/windows/LostProperty.exe`

- Night 5 (user, 23 Dec 2026; goal changed 27 Dec): the Lost Property door opens on a stair down into a 12x12 maze
  under the street (`_lost_room` in build_night_walk.gd, fixed seed; room shell only, props are sourced). Five dream
  rooms (2x2 cells, `MZ_ROOMS`, `lk_room` + `lk_room_<id>`, script game/scripts/lp_maze_room.gd) open off it, each
  built from props its dream uses, with its light and faint ambience. Haru carries the belonging of every dream seen
  this run (`carry_<id>`, set on entering; none on record = all five); placing all of them (`place:<id>` ->
  `placed_<id>`, count `returned`) = Clocked Out; the optional blank tag on a placed belonging frees its owner
  (`freed_<id>`). The Custodian (itch "The Wrapped", CC0, played by core `JHCreatureAnimator`) hunts with core
  `JHMazeStalker` (moves only while unseen; catches send Haru back to `MazeStart`, the 3rd catch = handover ending).
  Jump scares all go through core `JHJumpscare.hit()` (layered loud sounds, flash, FOV punch, shake; Master bus has a
  limiter). Dev: Ctrl+M / `-- --dev-maze` (top of the stairs), Ctrl+P / `-- --dev-pale`.
- Back alley + camcorder (user, 25 Dec 2026): the side street is now a narrow back alley (`_alley` in
  build_night_walk.gd: room shell + Poly Haven "hidden alley" props, vending machines at the dog-leg). Scares per night
  in `game/scripts/alley_events.gd` (N1 steps + figure at the exit, N2 cat, N3 flicker woman, N4 camcorder found on a
  crate + woman only on tape, N5 blackout + Custodian that moves while unseen). Core `JHCamcorder`
  (addons/jhorror_core/player/camcorder.gd): right mouse / C, night vision, battery, tape-only render layer 16;
  owned via run flag `run_camcorder`; 3 battery pickups in the maze. Tests: `tests/test_alley.gd`. Dev: Shift+1-5.
- Dreams (user, 26-27 Dec 2026; the main gameplay): five dreams, one a night. Nights 1-4 a desk of lost
  things waits in the back corridor (`_lost_crate` in build_night_walk.gd, game/scripts/lp_lost_crate.gd); Haru
  takes one home and its owner's dream plays after clocking out (`LPGame.finish_night` -> dream ->
  `LPGame.finish_dream` -> day card). Night 5: the one never chosen sits on her desk at home
  (game/scripts/lp_home_dream.gd, `LPGame.home_dream`); she wakes and the night goes on. Title "Dreams" list
  replays any dream seen in any run (progress `dream_seen_<id>`). List: game/scripts/lp_dreams.gd +
  game/data/dreams/*.tres (tools/build_dream_data.gd; a dream whose scene is missing is left out). Frame:
  LPDreamLevel (checkpoints "cp_*", catch = retry). Lore: core JHLoreReader (notes + tapes). Each dream:
  tools/build_dream_<id>.gd -> game/levels/dreams/<id>.tscn, game/scripts/dream_<id>.gd:
  tape (hospital, camcorder, doctor hunts by sound, basement), radio (car-park booth, CCTV, power cut walk),
  watch (minka time loop, P.T.-like), cassette (school, torch; "It" moves only unlit), binoculars (forest
  shrine path, lantern, don't look back; core JHBinoculars). Dev: Ctrl+D/B/H/K/J, `-- --dev-dream=<id>`.
  Tests: tests/test_dreams.gd. Wanted assets: docs/DOWNLOADS_NEEDED.md.
- Dreams round 2 (27 Dec 2026): each dream is a 3-act mini-game (~30 min) with 14-15 lore entries, a hidden
  kept tag (flag `run_kept_<id>`) and a true ending (`run_true_<id>`, needs the tag + ~10 lore). Every owner
  was kept by the Custodian; canon names in docs/STORY.md ("The dreams"). Main-game links in
  game/scripts/lp_dream_links.gd (preload, no class_name): night-5 maze shelves with optional name tags
  (`freed_<id>`), Kuroda call lines, newspaper, home slips, day-card names; tests/test_dream_links.gd.
  Dream helpers per builder are prefixed (tp_ hospital, rd_ booth, wt_ watch, cs_ cassette, bn_ forest).
  After text changes: --import, then rebuild the builders (they size note fonts from translations).
- Release: `python -I tools/export_filter.py` (leaves unused packs, gallery, examples out) then the export
  command below; playtester readme docs/PLAYTEST_README.txt. Trailer: tools/record_trailer.gd (window, movie
  maker) + `python -I tools/make_trailer.py` -> build/trailer/LostProperty_trailer.mp4. Huge models (over
  100 MB) must never be committed: GitHub refuses them (reduce in Blender, as with fir_tree_01_lite.glb).
- Dev keys (debug runs, or a release build with `-- --dev-tools`): core autoload DevTools
  (`addons/jhorror_core/debug/dev_tools.gd`: F1 list, F6 finish target/mini-game, F7 next job, F8 speed, F10 fast
  walk, F11 fly, PgUp/PgDn clock) + game keys in `game/scripts/lp_dev_commands.gd` (Ctrl+1-5 nights, F12 shop).
- Other tools: `tools/build_apartment.gd`, `tools/build_minimal_room.gd`, `tools/build_gallery.gd`,
  `tools/contact_sheet.gd` (window), `tools/measure_fps.gd` (window), `tools/new_game.py`.
