# Roadmap

Only Part 1 is being built. Everything else is listed here so nobody writes empty systems for it early.

| # | Part | Contents | Status |
|---|---|---|---|
| 1 | Apartment and chores | Waking up, chores, quiet wrongness, title card, asset gallery, example room | **Done** (tag `part-1`), awaiting approval |
| 2 | Leaving home | Corridor, locking the door, the Mrs. Sonoda scare, the walk to work at night; arrive at the store, evening clerk hands over (time clock, tasks) and leaves | Next |
| 3 | The store, Night 1 | Register, customers, coffee, hot food, shelves, toilet cleaning, rubbish, first calls, the locked door | Not started |
| 4 | Nights 2 and 3 | Changes at home and work, cameras, Aoi's name tag, Ren | Not started |
| 5 | Nights 4 and 5 | The ringing behind the door, the Lost Property room, three endings | Not started |
| 6 | Polish and release | Balance, accessibility, native Japanese review, store page materials, build | Not started |
| 7 | Template release | Clean copy of the core, ready for the next game | Not started |

## Systems deliberately NOT built in Part 1

These belong to later parts. Do not stub them out in code; add them when the part that needs them starts.

- **Customers / NPC AI and pathing** (Part 3): queueing, walking to the counter, simple animations.
- **Register / barcode / payment minigame** (Part 3).
- **Security camera view switching** (Part 4).
- **Lost-item tagging and name-writing input** (Parts 3 and 5), which the endings depend on.
- **Ending selection logic** (Part 5): evaluates names written, calls answered, late items returned.
- **Full scare director content** (Parts 2–5). Part 1 has only a thin director used by the example room
  and for the quiet-wrongness events.
- **Outdoor level streaming / walking between locations** (Part 2).
- **Multiple save slots and chapter select** (Part 6). Part 1 has one save slot.
- **Achievements / store integration** (Part 6).
- **Voice acting.** The dialogue system already looks up voice files by line key, so recordings can be
  dropped in later with no code changes.
