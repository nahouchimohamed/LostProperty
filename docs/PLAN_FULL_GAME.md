# Plan: Parts 3 to 7 (overnight run, 22-23 Dec 2026)

The user approved Part 2 and asked for the rest of the game without checkpoint stops. Parts 1 and 2 are the
quality bar. Missing downloads go to `docs/DOWNLOADS_NEEDED.md` (links, not names). This file is the working
plan so the work can be resumed after a restart: tick items as they are done.

## Shape of the full game (five nights, 60-90 min)

Each night N (Story int `run_night`, kept across scenes) is:

1. **Home** (`apartment.tscn`, night N): short wake-up, a small chore list for that night, home changes.
   Night 1 is all of Part 1. Nights 2-5 are short (feed the cat, dress, leave + one night thing).
2. **Walk** (`night_walk.tscn`, night N): lock the door, walk to Yoake Mart. Night 1 = Part 2 (Sonoda scare,
   Sasaki handover). Nights 2-5: nobody to hand over, small changes on the way.
3. **Shift**: clock in, tonight's drawn jobs (JHJobDraw pool) + that night's story beats, a shift clock
   (22:00 -> 06:00) that holds at story times until their beats are done, clock out at dawn.
4. Dawn card ("46日目 / Day 46") -> next night's home. Night 5 ends in the Lost Property room -> an ending.

Flags that must survive scene changes start with `run_` (Story.reset() keeps them; Story.new_game() clears all).

## Story placement

| Night | Home | Store | Scare (never repeat a trick) |
|---|---|---|---|
| 1 (Day 45) | Part 1 as is; vet card under a fridge magnet (こむぎ / Komugi, owner 立花 葵) | Part 2 handover + jobs; **Kuroda's first store call: the two rules**; knocks behind the door | Sonoda behind Haru (Part 2) |
| 2 (Day 46) | Second cup now on the low table; envelope in the letter slot (立花 葵 様) | 2:10 a pale customer hands in an umbrella: tag it (write a name) or hand it back; light under the 忘れ物 door; Ren (salaryman = Ren) at 3:33 | The pale customer is not on the CCTV / gone when Haru looks up |
| 3 (Day 47) | Closet: a coat that is not Haru's; Mochi sits by the closet | **Security camera console**: someone stands in an empty aisle; Aoi's name tag (立花) behind the lockers | Figure fills the monitor when Haru comes back to it |
| 4 (Day 48) | Sonoda's diary page under the door ("立花葵さん。猫はこむぎ。") | Haru calls Kuroda back -> **phone rings behind the locked door**; Ren says the old manager was Kuroda Makoto | Lights die, the door handle rattles |
| 5 (Day 49) | Aoi's things are gone from the flat (only the cat stays) | The door is open. Lost Property room: three tags to name | The Custodian standing like a clerk; then right behind Haru |

Ending answers (accepted in romaji either order, kana or kanji): **Komugi** (cat), **Tachibana Aoi**,
**Kuroda Makoto**. Writing Haru's own name (Minase / Haru / 水瀬 / ハル) on any tag = Shift Handover.

- **Clocked Out**: all three correct -> dawn, Aoi remembered, Haru leaves with the cat.
- **Shift Handover**: own name, or two or more wrong -> last scene is Haru's voice phoning the next clerk.
- **Nobody's Shift (secret)**: `run_calls_answered == 0` and every late item handed back
  (`run_late_returned == run_late_total`, at least 1). Night 5 plays differently: the phone in the room rings
  and rings, the Custodian takes the shift itself, Haru walks out.

Calls are optional from the store onward (ringing stops after ~25 s); answering adds `run_calls_answered`.
The Part 2 walk call also counts. Late items: night 2 (umbrella) and night 4 (a child's shoe).

## Build order (tick as done)

- [x] 0. Commit Part 2 fixes (TVs, video, notice, counter, voice studio)
- [x] 1. Run state (`run_` flags, new_game), title screen scene (New / Continue / Nights / Settings / Credits / Quit)
- [x] 2. Night flow: apartment + walk read `run_night`; dawn card; JHNightGate (show nodes only on some nights)
- [x] 3. Shift clock (core JHShiftClock): time on the note, holds at story times, sets `time_HHMM` flags
- [x] 4. Part 3 (night 1 rest): Kuroda store call with the rules, clock out, dawn (toilet + rubbish jobs not added: the six-job pool stays)
- [x] 5. Optional calls (ring timeout) + counters
- [x] 6. Night 2: home changes, lost-item tagging UI (core JHTagInput), pale customer, light under door, Ren 3:33
- [x] 7. Night 3: camera console (core JHCameraConsole), aisle figure, lockers + name tag, monitor scare
- [x] 8. Night 4: diary page, call back -> ringing behind the door, blackout + handle
- [x] 9. Night 5: Lost Property room (shell + shelves + lost things + wall phone), Custodian, three tags, endings
- [x] 10. Credits roll, ending cards, end-of-game menu
- [~] 11. Part 6: save per night / Continue, night select, accessibility pass, balance, build, store page text,
      native-review list
- [x] 12. Part 7: clean template copy of the core + minimal room, NEW_GAME.md checked
- [ ] Tests for every night and every ending; full suite green; asset check green

## Assets

Have: lockers (metal_locker), toilet (room_toilet), trash bags + trash station, security camera, id card (name
tag), umbrellas, backpack, shoes, boxes, steel shelves, wall phone (Poly Haven `vintage_telephone_wall_clock`,
to download via API), suitcase / crutches / wheelchair / hats / gloves / pocket watch (Poly Haven), pull-chain
bulb (Poly Haven). Missing (logged): coffee machine, hot-food case / oden, cat collar, landline for the counter.
Coffee and hot food stay out of the job pool until downloaded.
