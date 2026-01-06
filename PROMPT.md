# BUILD BRIEF: "LOST PROPERTY | 忘れ物", Part 1

You are the lead developer on a small first-person Japanese horror game for PC. You write the code, find the assets, assemble the scenes, test them and show me the results. I direct and approve. I am not a programmer, so explain things to me in plain language.

Read this whole brief before doing anything.

**You are building Part 1 only: waking up in the apartment and doing the chores.** The rest of the game is described so that Part 1 is built in the right direction. Do not build it yet.

Part 1 has two purposes:

1. **An asset test.** I want to walk around the apartment and judge whether the models, textures and sounds you picked are good.
2. **The foundation of a reusable template.** I will make many games of this type. The code from this one must be easy to reuse for the next.

---

## 1. Rules that override everything else

1. **Zero AI-generated assets.** This covers models, textures, images, sounds, music, voices, animations and fonts. Never generate one yourself, and never use one somebody else generated. Section 6 explains how to check.
2. **You do not model props in code.** No cups, furniture, food or cats built from boxes, cylinders, CSG or Blender scripts. If you cannot find a real asset, leave it out, or put in an obvious grey placeholder named `PLACEHOLDER_*` and report it. The one exception is the plain room shell (flat walls, floor, ceiling, simple trim, collision shapes), textured with sourced textures.
3. **Every asset has a licence that allows use in a commercial game**, with the proof recorded. No proof means it is not used.
4. **No real brands.** No real convenience store chains, food brands, logos or messaging apps. Check textures inside downloaded packs for these too.
5. **Stop at the end of Part 1** and wait for my approval.
6. **Be honest.** Never say something works unless you ran it. If something looks bad, is missing or is a placeholder, tell me first, not last.

---

## 2. The game

| | |
|---|---|
| Working title | LOST PROPERTY \| 忘れ物 (Wasuremono, "something left behind") |
| Genre | First-person slow-burn psychological horror with everyday job tasks |
| Full length | 60 to 90 minutes, five nights, three endings |
| Platform | Windows PC first. Keyboard and mouse, plus gamepad |
| Reference feel | The short Japanese horror games of Chilla's Art, such as *The Convenience Store*: ordinary chores, quiet rooms, long tension, few scares |

Use that reference for tone and pacing only. Do not copy its story, characters, layouts, names or assets.

**Why this type of game works:** the player does boring, familiar tasks until they feel safe and know the space by heart. Then one small thing is wrong. The chores are the horror engine, so they must feel good to do, and the rooms must be memorable enough that a change gets noticed.

### Language

- The world is Japanese: signs, packaging, posters, phone messages and spoken dialogue.
- The player reads English: menus, objectives, prompts, inner thoughts and subtitles.
- Interacting with Japanese text shows a small English translation.
- All text lives in one localisation file with `key`, `en` and `ja` columns. No player-facing text inside scripts.
- Write natural, everyday Japanese suited to the speaker. Mark every Japanese line `needs_native_review` until a human has checked it.
- **No AI voices and no text-to-speech.** Dialogue runs on subtitles with non-verbal sound. Build the dialogue system so human recordings can be dropped in later by file name.

---

## 3. Story bible (contains the full plot)

Save this to `docs/STORY.md`. Part 1 only hints at it.

### Setup

**Haru Minase**, 22, has moved to the small town of Kagehara (fictional) for a fresh start. She found a night job at **Yoake Mart** (夜明けマート, "Dawn Mart", fictional) through a phone call. The manager, **Mr. Kuroda**, hired her without meeting her. He also arranged a very cheap apartment. One condition: a cat already lives there, and she has to look after it. Haru calls the cat **Mochi**.

At the store there is a locked door in the back corridor marked 忘れ物 (Lost Property). Mr. Kuroda phones during each shift. He is polite, knows a little too much, and repeats two rules:

- Never open the Lost Property room.
- If someone hands in a lost item after 2:00 a.m., do not write your own name on the tag.

### The truth

Something lives in the Lost Property room. It is called the **Custodian** (預かり手, *azukarite*, "the one who keeps"). It keeps things that have been forgotten, and that includes people. When a person is taken, everyone slowly forgets them. Only their belongings stay behind.

It always needs someone on the night shift. It speaks on the phone with the voice of someone it kept before. The real Mr. Kuroda opened the door a year ago. The calls come from a telephone inside the locked room.

The last clerk was **Aoi Tachibana**. Haru's apartment was Aoi's apartment. The cat was Aoi's cat, and its real name is **Komugi**. The small wrong things at home, such as a second toothbrush or a second cup, belong to Aoi.

In Buddhist custom, 49 days is the period a soul spends between lives. The game starts on day 45 after Aoi vanished. The fifth night is day 49. After that, nobody will remember her, and Haru's name goes on the next tag.

### People

- **Mrs. Sonoda**, the elderly neighbour. She appears silently and stares. She seems threatening but is the only person trying to help. She writes everything in a diary, so she still remembers Aoi. She stares because she is checking that Haru is still Haru.
- **Ren**, a young man who buys the same rice ball every night at 3:33. He is Aoi's brother. He no longer knows why he keeps coming.
- **The Custodian**, rarely seen. A tall shape that stands the way a clerk stands behind a counter, with hands folded. Paper tags hang from it. Less is more.

### Five nights

1. **Normal.** Learn the store: register, hot food, coffee, shelves, toilets, rubbish. One scare from the neighbour, one unexplained thing.
2. **Off.** A customer hands in an item at 2:10. Small changes at home. The locked door has a light under it.
3. **Wrong.** Security cameras show someone in an empty aisle. Haru finds Aoi's name tag behind the lockers.
4. **Broken.** Haru calls Mr. Kuroda back, and **hears the phone ringing behind the locked door.** This is the main turning point.
5. **Day 49.** The door is open.

### Ending mechanic

In the room, Haru can free people only by naming them correctly on their tags. The answers come from things the player handled during ordinary chores: the cat's real name on a vet card, a name on an envelope, the name Ren mentions. Players who paid attention can win.

- **Clocked Out:** correct names. Aoi is remembered. Haru leaves with the cat.
- **Shift Handover:** Haru writes her own name or fails. The last scene is her voice phoning the next clerk.
- **Nobody's Shift (secret):** she never answers a single call and returns every late item.

### Scare rules for the full game

- Six to eight real jump scares in total. Between them, build dread with sound, light and small changes.
- Every scare needs a setup, a quiet moment, the scare, and time to recover.
- Never repeat the same trick.
- **Signature scare (Part 2, not now):** Haru leaves, turns her back to lock the front door with the key, turns round, and Mrs. Sonoda is standing right there.

---

## 4. Technology

**Engine: Godot 4, standard build (not .NET), written in typed GDScript.**

Reasons, so you don't reopen the question: scenes and settings are text files you can read and edit, the whole project can be run and tested from the terminal, and it is free with no royalties, which suits someone making many small games. *The Convenience Store* was made in Unity, so this is a deliberate choice for the way we work, not an imitation.

- As of 19 December 2026 the newest stable version is **4.8**, released 10 December 2026. Use the newest stable 4.8.x patch. Pin the exact version in the README.
- This version may be newer than your training. Read its official documentation and migration notes before relying on remembered APIs.
- Detect my operating system first. If Godot, its export templates or Git are missing, tell me exactly what to install and where to get it, or ask before installing it yourself.
- Use the Forward+ renderer, with a lower-quality setting for weak computers.
- Target 60 fps at 1080p on an ordinary laptop. Measure it. State which machine you measured on.
- Ask before adding any third-party plugin. It must be open source, licensed for commercial use and compatible with the pinned version. For the retro look, study `scolastico/psx_visuals_gd4` (MIT) first, then decide whether to use it or write a small shader of our own.

### Working with Godot from the terminal

- Import with `godot --headless --path . --import`. Run logic tests headless.
- **Headless mode does not render pictures.** For screenshots, run the game in a real window, wait a few frames, then save the viewport image. Open every screenshot and look at it yourself.
- Build a development launch option that loads a named scene, places the player at a named marker, sets the story state, takes a screenshot and quits. Use it constantly.
- Static layout belongs in `.tscn` scenes that I can open and edit in the Godot editor. Do not build the rooms from code at runtime.
- If you generate scenes with a tool script, set the `owner` of every node so it is saved, then reopen the scene to prove it.
- Let Godot create resource UIDs. Do not invent them.
- Treat any new warning or error in the log as a bug.

---

## 5. Architecture: this is my template for future games

Split the project into a reusable core and this game's content.

```
/addons/jhorror_core/     Reusable. Knows nothing about this game.
    player/               First-person controller, camera, footsteps
    interaction/          Look-at, press, hold, pick up, place, inspect
    tasks/                Objectives and chore sequences
    story/                Story flags, day and night progression, triggers
    dialogue/             Subtitles, choices, phone, voice-file hooks
    scares/               Scare director
    audio/                Ambience zones, buses, random variations
    visuals/              Retro filter, presets, light flicker
    ui/                   HUD, menus, settings, translation overlay
    save/                 Save and load
    debug/                Debug menu, screenshot tool, asset gallery
/game/                    Only this game: levels, story data, text, assets
    assets/<source>/<pack>/
    levels/apartment/
    data/
/examples/minimal_room/   Small demo using only the core
/tests/
/tools/
/docs/
/_inbox/                  Where I drop files I downloaded by hand
```

Rules:

- `jhorror_core` never refers to anything in `/game`. Write an automatic test that fails if it does.
- Content is data. Chores, objectives, dialogue, story beats and scares are Godot Resource files with clear fields, not logic buried in scripts. Adding a simple "go there, hold E" chore must need no new code.
- Systems talk through signals and one small event bus. Avoid giant manager scripts. Prefer small components.
- Each level is its own scene with named markers for spawns and scares.
- `/examples/minimal_room` has one room, one chore, one line of dialogue and one scare. It proves the core works without this game.
- Build only what Part 1 uses, plus a thin working version of the scare director for the example room. Do not write empty systems for later parts. List them in `docs/ROADMAP.md`.

### Documents to create

- `CLAUDE.md`: short permanent rules for future sessions (section 1, the asset policy, commands, folder rules, current status). Keep it under 150 lines.
- `docs/STORY.md`: section 3.
- `docs/ROADMAP.md`: section 11.
- `docs/ASSETS.md`: the asset register, described below.
- `docs/NEW_GAME.md`: step by step, how to start the next game from this template, written for a non-programmer.
- `CREDITS.md`: attributions, also shown on the in-game credits screen.

Use Git from the start, with small clear commits. Tag the end of this work `part-1`. **Keep the repository private:** many free packs allow use in a game but forbid sharing the raw files. Do not push anywhere without asking me.

---

## 6. Asset policy

### Licences

| Accept | Reject |
|---|---|
| CC0 / public domain | Non-commercial (CC BY-NC and variants) |
| CC BY, with credit | No-derivatives (ND) |
| Custom licence that clearly allows commercial games | "Editorial use only" |
| OFL fonts | No licence stated, or unclear |
| | Models ripped from other games, or re-uploads |

Ask me before using share-alike (SA) assets.

### Checking for AI

For each asset, open its actual page and look for evidence. In order of strength:

1. The page states that no generative AI was used, or the site has a human-made policy.
2. It was published before 2022.
3. The author shows wireframes, work in progress or a long consistent history.

Reject it if the page discloses AI help, if it is tagged as AI-generated, or if it shows typical signs (melted details, nonsense lettering, chaotic mesh). Read comments too. If you are unsure, do not use it, or list it as "unclear" and ask me.

**A common trap:** "NoAI", "No AI training" and "Royalty Free No AI License" usually mean *you may not train AI on this*. They do **not** say the asset was made without AI. Do not count them as proof.

### Asset register

`docs/ASSETS.md` has one row per pack: name, author, page link, download date, licence, proof of licence, AI evidence, files used, changes made, credit text. Save each pack's licence file beside it. Write a script in `/tools` that fails if any file in `/game/assets` is missing from the register.

### Downloading

- Download directly only where the site openly permits it. Poly Haven has a public API: read its terms first, use a clear User-Agent, and include the credit its terms ask for.
- Sketchfab downloads need a logged-in account, and itch.io usually needs a click in a browser. **Do not bypass logins, payment pages or download limits, and do not ask me for passwords.**
- For those, give me one numbered list: link, the exact button or file to pick, and where to put it (`/_inbox`). Make it as short as possible, with the important ones first. Ask once, then wait. While waiting, do work that doesn't depend on those files.
- Treat downloaded archives as untrusted. Unpack each into its own folder. Never run programs or scripts found inside.

### Starting points

These were looked up on 19 December 2026. They are leads, not approvals. Open each page and check licence, AI evidence and quality yourself. You should also search for better ones.

**Apartment**

| Asset | What is known | Still to check |
|---|---|---|
| [Room_[simple apartment], Comicaroid](https://sketchfab.com/3d-models/room-simple-apartment-2d3533db67d04a03b47a73849df4d3e1) | CC BY, Japanese apartment interior, about 171k triangles, published around 2022 | Textures, layout, whether parts can be separated, AI evidence |
| [Japanese Tatami Room Set, G. P. W. Teddy](https://sketchfab.com/3d-models/japanese-tatami-room-set-8b5108dde0f24f76bda2313750e80134) | CC BY, 2018, about 58k triangles | Traditional style, so take only the pieces that suit a modern flat |
| [Tatami-za, Elhumo](https://sketchfab.com/3d-models/tatami-za-aff552405642469fb82da398a3028be7) | CC BY, about 1.7k triangles, tagged kotatsu | AI evidence, quality |
| [Table and tatami, BitSoft](https://bitsoft.itch.io/japanese-table-and-tatami) | Free, commercial use allowed, no redistribution | AI evidence |
| [Bedroom Desk, BitSoft](https://bitsoft.itch.io/bedroom-desk) | Free, commercial use allowed, no redistribution | AI evidence |
| "Japanese Products", BitSoft (itch.io) | Free, 12 household and food items | Page could not be opened: licence, AI evidence, brand names |
| [Poly Haven](https://polyhaven.com) | CC0, states its assets are made by humans without generative AI | Pick textures, props and a night sky |
| [ambientCG](https://ambientcg.com), [Kenney](https://kenney.nl) | Known as CC0 libraries | Confirm the licence and how each asset was made |

**Cat**

| Asset | What is known | Still to check |
|---|---|---|
| [Lowpoly Cat, dailylowpoly](https://dailylowpoly.itch.io/lowpoly-cat-running) | Free, commercial use allowed, rigged FBX, 794 triangles, run animation only | No AI statement, no sitting or eating animation |
| [Low Poly cat pack, CGTrader](https://www.cgtrader.com/free-3d-models/animal/other/low-poly-cat-pack-rigged-animation-game-ready) | Free, rigged and animated | Licence, AI evidence, animation list |

The cat matters most emotionally. Search widely for one that can idle, sit, walk and eat. If no clip exists for something, you may add simple movement to a human-made model in code (breathing, head turning to look at the player).

**Sound**

| Asset | What is known | Still to check |
|---|---|---|
| [PSX horror pack, pabloalegria9](https://pabloalegria9.itch.io/psxhorrorpack) | Royalty-free, tagged No AI, includes ambience, footsteps, doors and phone | Full licence text |
| [THRESHOLD, dohsk](https://dohsk.itch.io/threshold) | Free for commercial use, page states no generative AI | Which sounds fit |
| [Kenney RPG Audio](https://www.kenney.nl/assets/rpg-audio) | CC0 | Which sounds fit |
| [Freesound](https://freesound.org) | Licence differs for each sound | Filter to CC0 or CC BY. Needs an account |

**For later parts (do not download now)**

- [Japanese Convenience Store Drinks, YumeForge](https://yumeforge.itch.io/japanese-convenience-store-drinks): free, commercial use allowed, states it is 100% human-made, includes a fridge.
- [Universal Base Characters](https://quaternius.itch.io/universal-base-characters) and [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html), Quaternius: CC0 people and animations.

**Already rejected**

| Asset | Reason |
|---|---|
| JAPAN HOME and its free sampler, DPC Labs | Page says it was made with help from Claude and OpenAI Codex |
| Free Horror SFX packs, liminal-space-dev | Page says AI-generated |
| Always Fear kit, pegadance | AI-assisted sounds disclosed |
| Retro Furniture PSX pack, swickster | A commenter says AI was used. Unresolved, so avoid |
| Japanese Apartment 亀谷荘 (tasklong), Japanese Interior Props Pack (KotovV.04), Tatami Room (Raja Arnold), Japanese studio apartments (Home Design 3D) | Non-commercial licences |

### Making mixed assets look like one game

Assets will come from different artists, and this is the biggest visual risk. Unify them:

- One scale: 1 unit is 1 metre. Check every prop against a door and a hand.
- Choose one texture density target and resize to match.
- One shared material setup, with a limited palette.
- Reject a good model that does not fit the set. Consistency matters more than individual quality.
- Prefer one larger pack over ten unrelated single items.

---

## 7. Visual and sound direction

**Look:** late PS2-era realism seen through an old video camera. Low to medium detail models, believable proportions, real materials, dirty with age.

- Render at reduced internal resolution, with light grain, slight colour loss and subtle dithering. Text and menus stay sharp at full resolution.
- If you use vertex wobble, keep it very light.
- Give me three presets in settings: **Clean**, **Retro** (default) and **Heavy VHS**.
- The effect must never hide bad lighting. The room has to look good in Clean.

**Light:** this makes or breaks the game.

- It is about 8:40 p.m. in late November, with light rain.
- Haru wakes in near darkness: a cold phone screen, and orange street light through thin curtains.
- Turning on the main light gives a slightly green, buzzing fluorescent glow. Safe, but not cosy.
- The kitchen and bathroom have their own switches and colours. The corridor to the front door stays darker than is comfortable.
- The player must always be able to see enough to play. Include a brightness setting.

**Sound:** no music during chores. Layer a fridge hum, rain on the balcony, a distant train, pipes, a muffled television through the wall and cat sounds. Each surface has its own footsteps, with several variations. Every chore action needs a satisfying sound. Use silence deliberately.

---

## 8. Part 1: the apartment

### The space

A **1K apartment**, the typical small Japanese flat for one person: one main room plus a kitchen in the entry corridor. About 20 m², second floor, built around 1990. Use realistic measurements:

- **Main room:** 2.7 × 3.6 m (about six tatami), ceiling 2.4 m. Bed or futon, low table, floor cushion, small television, shelf, closet, curtain rail, wall air conditioner, power strips, clutter.
- **Balcony:** a narrow strip through a sliding glass door. Laundry pole, outdoor AC unit, view of a wet street and distant windows.
- **Kitchen corridor:** about 1 m of clear width. Short counter, sink, small gas stove, fridge, kettle, rice cooker or microwave, rubbish bags, washing machine.
- **Unit bathroom:** about 1.2 × 1.6 m. Sink, mirror, toilet, small tub.
- **Entrance (genkan):** a lowered floor where shoes come off, shoe cabinet, umbrella, steel front door with peephole, chain, letter slot and intercom.
- A proper door between the kitchen and the main room, as in a real 1K.

Look at photos of real 1K apartments before placing anything. It should feel lived in: cables, receipts, magnets, a calendar, things in slightly wrong places. It must not look like a showroom or a traditional inn.

### Opening

Black screen. Rain. A phone alarm vibrates. Haru opens her eyes lying down, the phone lit beside her. The player turns off the alarm, sits up, and gains control. A short thought: *"Already dark. I hate night shifts."* Objective: **Get ready for work.** Shift starts at 22:00.

### Chores

Allow about 8 to 12 minutes at a natural pace. After the light is on, let the player do most chores in any order. Show the list as a handwritten-style note, opened with a key, not a permanent checklist on screen.

| Chore | How it should feel |
|---|---|
| **Turn on the light** | Cross the dark room to the switch or pull cord. Flicker, buzz, on. |
| **Feed the cat** | Take food from the shelf, open it, fill the bowl, refill the water. The cat comes, eats, and can be petted afterwards. |
| **Wash the dishes** | Tap on. Pick up each item, hold and move to scrub, watch dirt disappear, rinse, place on the rack. Four to six items. |
| **Bring in the laundry** | Out on the balcony in the rain. Take items off the pole and put them in the basket. |
| **Eat something** | Boil the kettle, pour it into cup noodles, wait a short time while doing something else, eat at the low table. |
| **Wash and brush teeth** | Bathroom sink. The mirror is steamed up, so no reflection is needed. |
| **Take out the rubbish** | Tie the bag and leave it by the door for later. |
| **Get dressed and pack** | Uniform from the closet, then wallet, name tag and keys into the bag. |
| **Leave** | Shoes on at the entrance, hand on the door handle. |

Each action needs a clear prompt, visible progress, sound, and a visible result that stays (clean rack, full bowl, empty pole). Hold times are short, 1 to 3 seconds. Nothing can be failed. No step can become impossible.

If you cannot find fitting assets for a chore, tell me and propose a swap. Do not fill the gap with poor models.

### Quiet wrongness

No loud jump scare in Part 1. Place these small things and **do not point them out** with objectives or music:

1. There are two toothbrushes in the cup. If inspected: *"...Did I buy two?"*
2. One dirty cup in the sink is not Haru's style. *"I don't remember using this one."*
3. While washing up, the cat walks to the front door, sits, and stares at it.
4. Just after the cat is fed, the phone buzzes. Mr. Kuroda: 「餌をやってくれて、ありがとう。」 *"Thank you for feeding her."* Haru: *"...I didn't tell him that."*
5. When the player is in the bathroom, the intercom chimes once. Through the peephole, the corridor is empty. Use a dark, simple view here, since the real corridor belongs to Part 2.
6. Once, when the player returns to the main room, the closet is open a hand's width wider than it was.

Items 4 and 5 must not happen close together. Every event fires once, and the game still works if the player never notices.

### Ending of Part 1

When every chore is done and Haru touches the door handle, look back once at the room: the cat is watching. Cut to black. Title card: **LOST PROPERTY | 忘れ物**. Then a simple screen: Restart, Asset Gallery, Credits, Quit.

### Controls and settings

- WASD, mouse look, **E** or left click to interact (tap or hold), right click to put down or cancel, **F** phone light, **Tab** note, **Esc** pause. Gamepad equivalents.
- Slow natural walk and slight head movement, with an option to turn it off. Eye height about 1.5 m. No jumping, no combat.
- Small centre dot that changes near interactive objects. The player never gets stuck on furniture.
- Settings: mouse sensitivity, invert Y, field of view, brightness, volume sliders, retro preset, head movement, subtitle size, window mode, hold or toggle.

---

## 9. Asset gallery

Because I am judging your choices, build a second scene available from the menu and through a debug key. It shows every model used, on plain stands under neutral light, with name, author, licence, AI evidence and triangle count on a label. Include a button to play each sound. Add a key to toggle the retro filter so I can see each asset clean.

Also export a contact sheet image of all the models.

---

## 10. How to work

Show a short plan first, then proceed without asking permission for every step. Stop only for the two checkpoints below, for installs, or for something you cannot resolve.

1. **Setup.** Check the machine, create the project, Git, documents and `CLAUDE.md`.
2. **Grey room.** Build the apartment shell at real measurements. Walk through it, fix the proportions.
3. **Asset hunt.** Search, verify, fill in the register. Download what you can. Compare at least three candidates for the bed, kitchen, low table and cat.
4. **CHECKPOINT A.** Send me the manual download list and a short table of chosen assets. Wait for the files.
5. **One finished corner.** Finish the low table area completely: assets, light, sound, filter. Take screenshots. Look at them critically and improve them before doing the rest. This sets the standard.
6. **Dress the whole apartment** to the same standard.
7. **Core systems and chores.** Finish one full chore first (dishes), then the others.
8. **Story beats, sound, menus, settings, save.**
9. **Gallery, example room, documents.**
10. **Test, fix, export a Windows build.**
11. **CHECKPOINT B.** Show me Part 1 and stop.

### Judging your own pictures

After each visual step, take screenshots from at least six fixed viewpoints and look for: floating or sinking objects, wrong scale, stretched textures, light leaking through walls, flat lighting, empty walls, repeated props, mixed styles, unreadable darkness. Ask yourself, "Would a player believe someone lives here?" Fix the worst three things, then check again. Do at least three rounds.

### Definition of done

Verify each of these and report the evidence:

- [ ] The game runs from start to title card with no errors in the log.
- [ ] An automated test completes every chore in at least two different orders.
- [ ] Every story event fires exactly once, and skipping the optional ones breaks nothing.
- [ ] Saving and loading in the middle of the chores restores the room correctly.
- [ ] The player cannot leave the apartment, fall through the floor or get stuck.
- [ ] No player-facing text is stored in scripts.
- [ ] The asset check script passes. No AI assets. No real brands visible.
- [ ] The core has no reference to the game, and the example room runs alone.
- [ ] Measured frame rate reported, with the machine named.
- [ ] The exported Windows build was started and tested. If you are not on Windows, say it is untested.
- [ ] `docs/NEW_GAME.md` was followed once from the start to prove that it works.

### Final report at Checkpoint B

Keep it short and plain:

1. How to start the game, in one or two steps.
2. Six screenshots and the contact sheet.
3. The asset table: what, who made it, licence, AI evidence.
4. What is weak, missing or a placeholder, worst first.
5. Any assets you think I should replace, with alternatives.
6. Questions for me, at most three.

Then stop and wait.

---

## 11. Roadmap (do not build yet)

1. **Apartment and chores.** This brief.
2. **Leaving home.** Corridor, locking the door, the Mrs. Sonoda scare, the walk to work at night.
3. **The store, Night 1.** Register, customers, coffee, hot food, shelves, toilet cleaning, rubbish, first calls, the locked door.
4. **Nights 2 and 3.** Changes at home and work, cameras, Aoi's name tag, Ren.
5. **Nights 4 and 5.** The ringing behind the door, the Lost Property room, three endings.
6. **Polish and release.** Balance, accessibility, native Japanese review, store page materials, build.
7. **Template release.** Clean copy of the core, ready for the next game.

---

Begin now. Show me your short plan, then start with step 1.
