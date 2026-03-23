# Roadmap

Parts 1 and 2 were built and approved one at a time. On 22-23 Dec 2026 the user asked for Parts 3-7 to be built
in one go overnight; they have not been reviewed by the user yet. Details: `docs/PLAN_FULL_GAME.md`.

| # | Part | Contents | Status |
|---|---|---|---|
| 1 | Apartment and chores | Waking up, chores, quiet wrongness, title card, asset gallery, example room | **Approved** |
| 2 | Leaving home | Corridor, locking the door, the Mrs. Sonoda scare, the walk; arriving, handover, customers, mini-games | **Approved** |
| 3 | The store, Night 1 | Rest of the first shift: the 1:00 call with the rules, the knock on the locked door, clocking out at 06:00 | Built, not reviewed |
| 4 | Nights 2 and 3 | Changes at home and work, the pale customer, tagging lost things, cameras, Aoi's name tag, Ren | Built, not reviewed |
| 5 | Nights 4 and 5 | The ringing behind the door, the blackout, the Lost Property room, the Custodian, three endings | Built, not reviewed |
| 6 | Polish and release | Title screen with night select, autosave, credits, store page text, Windows build | Mostly built; native Japanese review still needed |
| 7 | Template release | Clean copy of the core, ready for the next game (`tools/new_game.py`) | Checked: a fresh copy imports and passes its tests |

## Not built (would need a later pass)

- Toilet cleaning and rubbish jobs at the store (no suitable free models found yet).
- Achievements / store integration.
- More than one save slot (each night autosaves at home; the title screen can start any night already reached).

## Original notes from Part 1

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
