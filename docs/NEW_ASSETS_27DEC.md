# New assets, 27 Dec 2026 (second download round)

Everything the user downloaded from `DOWNLOAD_LIST.md` Part 2 (plus the Mixamo patient clips and Josh),
sorted per dream, checked and installed. Every pack has a row in `docs/ASSETS.md` and its licence file beside it;
`python -I tools/check_assets.py` passes, Godot import is clean (no warnings or errors), `CREDITS.md` regenerated.
Nothing is placed in a level yet: these are ready to use in the dream builders.

**Weak spots first**

- `sketchfab/school_classroom` is **571,494 triangles** (a whole room). Use single pieces from it, never the whole scene.
- `sketchfab/japanese_squat_toilet` is 59,544 triangles (kept as is, just under the 60k limit; reduce it if the toilets get slow).
- `sketchfab/old_rusty_garage_door` is a 49,999-triangle photo scan; `sketchfab/small_shrine_scan` 54,440.
- "Chabudai Table" (`sketchfab/chabudai_table`) is really a long low table with a runner, not the round Showa table. The round one is `sketchfab/chabudai_light` (196 triangles, no textures: needs our own wood material).
- Untextured (material colours only): school chair, school entrance, hallway, stairs, classroom (that artist's style), `chabudai_light`, `hannya_mask` (plain red).
- `sketchfab/jizo_shrine` is hand-painted cartoon style; it will stand out next to the photo scans.
- Possibly AI (published 2023 or later, no statement): jizo_shrine, school_entrance, saisen_box (photo scan), tansu (museum scan), psx_ghost, psx_zombie_xqspx; and six sounds uploaded 2023-2026 (metal cabinet squeak,
  car-park metal door, wind + creaking wood, Hatoyama chime, woman humming, shoji sliding). All sound like real
  recordings, but nothing proves it. Flagged in ASSETS.md and CREDITS.md.
- Brand: the parking machine had a "... PARKING SERVICE" logo plate; painted over. No other brands found (every colour texture was looked at; posters on the bus stop are too small to read, the post box shows only 〒/POST).
- The photo scans and a few others had an "unlit" flag (they would glow in the dark); removed.
- Some normal / roughness maps were dropped where they used a second UV set Godot cannot read (autopsy ChemLab, doctor's MedicalCabinet, futon bed wood, jizo shrine normal). Three juyo packs (ornament, tea set, shoji screen) converted from spec-gloss to metal-rough.
- Long field recordings were cut to their first 3 minutes (gym room tone 19 min, wind+rain 9.5 min, farmhouse rain 6 min); big WAVs became Ogg. I could not listen to the sounds: check that none has a spoken intro (like the sliding-door one).

Triangle counts are what Godot draws (after our reduction where noted).

## The Tape: abandoned hospital

### Models

| Path | What | Triangles | Licence | AI | Intended use |
|---|---|---|---|---|---|
| `sketchfab/old_hospital_bed` | Old hospital bed (metal frame, mattress, blanket) (by tris.blend) | 15,922 | CC BY 4.0 | AI: no evidence of AI; published 2020-10-27 (before 2022) | Ward beds |
| `sketchfab/old_style_hospital_bed` | Old style hospital bed (by Connor Wassall) | 10,688 | CC BY 4.0 | AI: no evidence of AI; published 2016-11-12 (before 2022) | Second bed style for the wards |
| `sketchfab/iv_stand_and_bag` | IV drip stand with bag (by Somar52) | 3,834 | CC BY 4.0 | AI: no evidence of AI; published 2019-11-22 (before 2022) | Beside the ward beds |
| `sketchfab/bed_curtain_vital_monitor` | Bed curtain on a rail + vital signs monitor (by Ethan Cragun) | 8,812 | CC BY 4.0 | AI: no evidence of AI; published 2020-05-14 (before 2022) | Curtained beds in the ward |
| `sketchfab/old_medicine_cabinet` | Old glass medicine cabinet (door animation 'Scene') (by James Penman) | 2,216 | CC BY 4.0 | AI: no evidence of AI; published 2020-02-04 (before 2022) | Nurses' room |
| `sketchfab/asylum_gurney` | Mental asylum gurney (wheelchair-style restraint chair with syringe) (by Ellie) | 1,828 | CC BY 4.0 | AI: no evidence of AI; published 2017-09-08 (before 2022) | Corridors / mental ward |
| `sketchfab/hospital_stretcher` | Hospital stretcher (by Gunnar Correa) | 3,600 | CC BY 4.0 | AI: no evidence of AI; published 2018-01-01 (before 2022) | Corridors (backup gurney) |
| `sketchfab/rusty_medical_cart` | Rusty medical cart (by CarlosTorresVFX) | 24,096 | CC BY 4.0 | AI: no evidence of AI; published 2021-05-31 (before 2022) | Wards, theatre |
| `sketchfab/operating_table` | Operating table with surgical lamp (by shashkinv1ad) | 46,400 | CC BY 4.0 | AI: no evidence of AI; published 2021-01-29 (before 2022) | Basement operating theatre |
| `sketchfab/morgue_room` | Morgue room (body drawers, autopsy table, room) (by Levi Moresi) | 14,080 | CC BY 4.0 | AI: no evidence of AI; published 2020-04-09 (before 2022) | Basement morgue |
| `sketchfab/autopsy_lab_assets` | Autopsy lab props (dissection table, lamp, lab bits, curtain/drip) (by SeverDoes3D) | 46,706 | CC BY 4.0 | AI: no evidence of AI; published 2022-02-11, no AI statement on the page | Basement |
| `sketchfab/doctors_office_assets` | Doctor's office props (cabinet, stethoscope, surgery set, lab bits, curtain/drip) (by SeverDoes3D) | 32,208 | CC BY 4.0 | AI: no evidence of AI; published 2022-02-18, no AI statement on the page | Doctor's office |
| `sketchfab/psx_zombie_xqspx` | PSX zombie, rigged, 2 clips (Idle1, Walk1) (by xqspx) | 3,940 | CC BY 4.0 | Possibly AI (unknown): published 2026-12-15, no statement either way; new upload (Dec 2026) | Mental-ward patient (to be dressed in a gown) |
| `itch/codyanka_pills_bottle` | Pill bottle (PSX), cap + pill separate (by Codyanka) | 184 | CC0 | AI: no (page: No generative AI was used) | The hospital item |
| `itch/codyanka_syringe` | Syringe (PSX), moving plunger (by Codyanka) | 228 | CC0 | AI: no (page: No generative AI was used) | Doctor's syringe kill, props |
| `mixamo/josh` | Josh (Mixamo character) + 27 clips (by Adobe Mixamo) | 49,593 | Mixamo | AI: no evidence | Mental-ward patient |

### Sounds

| Path | Sound | Length | Licence | AI |
|---|---|---|---|---|
| `freesound/166326_water_dripping_echo/water_dripping_echo.wav` | Water_dripping_echoing.wav (by deleted_user_2104797) | 38 s | CC0 | AI: no evidence of AI; uploaded 2012-10-03 (before 2022) |
| `freesound/214879_wheelchair_squeak/wheelchair_squeak.wav` | The Big Squeek (9) Wooden Wheelchair (by Fantozzi) | 1 s | CC0 | AI: no evidence of AI; uploaded 2014-01-21 (before 2022) |
| `freesound/218890_door_smash/door_smash.ogg` | Door Smash 1 (by qubodup) | 6 s | CC0 | AI: no evidence of AI; uploaded 2014-02-13 (before 2022) |
| `freesound/369294_creepy_breathing/creepy_breathing.wav` | Creepy_Breathing.wav (by georgisound) | 24 s | CC0 | AI: no evidence of AI; uploaded 2016-11-26 (before 2022) |
| `freesound/475312_fire_door_push_bar/fire_door_push_bar.ogg` | Push-bar fire door opening (by wlabarron) | 1 s | CC0 | AI: no evidence of AI; uploaded 2019-06-25 (before 2022) |
| `freesound/557013_hospital_room_tone/hospital_room_tone.ogg` | kwun tong hospital ambience9.wav (by martian) | 122 s | CC0 | AI: no evidence of AI; uploaded 2021-02-06 (before 2022) |
| `freesound/65401_ekg_flatline/ekg_flatline.ogg` | ekg.wav (by guitarguy1985) | 60 s | CC0 | AI: no evidence of AI; uploaded 2008-12-28 (before 2022) |
| `freesound/713574_metal_cabinet_squeak/metal_cabinet_squeak.ogg` | squeaky-metal-cabinet-door (by Exarchik) | 66 s | CC0 | **Possibly AI** (unknown): uploaded 2023-12-04, sounds like a real recording but no statement either way |

## The Radio: car park + guard booth

### Models

| Path | What | Triangles | Licence | AI | Intended use |
|---|---|---|---|---|---|
| `sketchfab/japanese_parking_machine` | Japanese parking ticket machine (by AndreiVNK) | 5,222 | CC BY 4.0 | AI: no evidence of AI; published 2020-07-24 (before 2022) | Car-park dream, by the booth |
| `sketchfab/parking_barrier` | Parking barrier gate arm (by Forest Run Forever) | 19,999 | CC BY 4.0 | AI: no evidence of AI; published 2021-03-25 (before 2022) | Exit next to the booth |
| `sketchfab/barrier_traffic_cone_pack` | Barriers and traffic cones pack (by Sabri Ayeş) | 9,608 | CC BY 4.0 | AI: no evidence of AI; published 2017-02-08 (before 2022) | Closed bays, scattered cones |
| `sketchfab/worn_traffic_cone` | Worn traffic cone (by Kuutti Siitonen) | 1,136 | CC BY 4.0 | AI: no evidence of AI; published 2021-03-14 (before 2022) | Car park |
| `sketchfab/old_rusty_garage_door` | Old red rusty roll-up garage door (photo scan) (by matousekfoto) | 49,999 | CC BY 4.0 | AI: no evidence of AI; published 2021-05-27 (before 2022); photo scan | Closed bay / storeroom |
| `sketchfab/parking_garage_piece` | Low parking garage piece (pillars, bay lines) (by Idmenthal) | 5,370 | CC BY 4.0 | AI: no evidence of AI; published 2021-02-08 (before 2022) | Parts to borrow for the car park |

### Sounds

| Path | Sound | Length | Licence | AI |
|---|---|---|---|---|
| `freesound/154654_walkie_talkie_static/walkie_talkie_static.ogg` | Walkie_Talkie_Static.aif (by crcavol) | 12 s | CC0 | AI: no evidence of AI; uploaded 2012-05-04 (before 2022) |
| `freesound/165257_car_alarm_dying/car_alarm_dying.ogg` | car alarm dying out.mp3 (by ramas26) | 262 s | CC0 | AI: no evidence of AI; uploaded 2012-09-14 (before 2022) |
| `freesound/253396_night_parking_garage/night_parking_garage.ogg` | Night_Parking_Garage_Ambience.wav (by JonathanTremblay) | 71 s | CC BY 4.0 | AI: no evidence of AI; uploaded 2014-10-30 (before 2022) |
| `freesound/321906_walkie_roger_beep/walkie_roger_beep.ogg` | Walkie Talkie - Roger Beep (by bruce965) | 1 s | CC0 | AI: no evidence of AI; uploaded 2015-09-13 (before 2022) |
| `freesound/442136_car_park_footsteps/car_park_footsteps.ogg` | 180829_0478S12.wav (by halfharv12) | 118 s | CC0 | AI: no evidence of AI; uploaded 2018-10-03 (before 2022) |
| `freesound/444767_car_parking_underground/car_parking_underground.ogg` | Car Parking Underground.wav (by edfuentesg) | 57 s | CC0 | AI: no evidence of AI; uploaded 2018-10-26 (before 2022) |
| `freesound/510475_garage_ventilation/garage_ventilation.wav` | City_Garage_ventilation_system.wav (by Lydmakeren) | 23 s | CC0 | AI: no evidence of AI; uploaded 2020-03-24 (before 2022) |
| `freesound/552160_radio_tuning_static/radio_tuning_static.wav` | Radio tuning-static-interference (by quantumriver) | 19 s | CC0 | AI: no evidence of AI; uploaded 2021-01-01 (before 2022) |
| `freesound/62611_elevator_ding/elevator_ding.ogg` | elevator_ding.wav (by bsumusictech) | 54 s | CC0 | AI: no evidence of AI; uploaded 2008-11-07 (before 2022) |
| `freesound/758862_car_park_metal_door/car_park_metal_door.wav` | Creaky Metal Door in Underground Car Park (by Alex_hears_things) | 34 s | CC0 | **Possibly AI** (unknown): uploaded 2024-10-06, sounds like a real recording but no statement either way |

## The Pocket Watch: old minka house

### Models

| Path | What | Triangles | Licence | AI | Intended use |
|---|---|---|---|---|---|
| `sketchfab/japanese_tatami_room_set` | Japanese tatami room set (fusuma, ranma, chigaidana, tokonoma, shoji, writing desk) (by Geraldo Pratama Wahyu Teddy) | 57,611 | CC BY 4.0 | AI: no evidence of AI; published 2018-11-17 (before 2022) | Minka rooms |
| `sketchfab/japanese_tea_table` | Low Japanese tea table (by Geraldo Pratama Wahyu Teddy) | 8,760 | CC BY 4.0 | AI: no evidence of AI; published 2018-09-30 (before 2022) | Minka living room |
| `sketchfab/shoji_screen` | Shoji screen (by Geraldo Pratama Wahyu Teddy) | 1,356 | CC BY 4.0 | AI: no evidence of AI; published 2018-10-08 (before 2022) | Minka |
| `sketchfab/japanese_zabuton` | Zabuton floor cushion (by Geraldo Pratama Wahyu Teddy) | 7,998 | CC BY 4.0 | AI: no evidence of AI; published 2018-11-04 (before 2022) | Around the tea table |
| `sketchfab/japanese_ornament` | Japanese ornament (tokonoma piece) (by Geraldo Pratama Wahyu Teddy) | 5,152 | CC BY 4.0 | AI: no evidence of AI; published 2018-10-22 (before 2022) | Tokonoma alcove |
| `sketchfab/japanese_tea_set` | Japanese tea set (by Geraldo Pratama Wahyu Teddy) | 9,038 | CC BY 4.0 | AI: no evidence of AI; published 2018-10-15 (before 2022) | On the tea table |
| `sketchfab/fusuma_low_poly` | Fusuma sliding door (low poly) (by game_travel) | 1,032 | CC BY 4.0 | AI: no evidence of AI; published 2021-04-23 (before 2022) | Minka doors |
| `sketchfab/shoji_low_poly` | Shoji sliding door (low poly) (by game_travel) | 564 | CC BY 4.0 | AI: no evidence of AI; published 2021-06-20 (before 2022) | Minka doors |
| `sketchfab/chabudai_table` | "Chabudai Table" (actually a long low table with a table runner, not a round chabudai) (by jonii) | 15,995 | CC BY 4.0 | AI: no evidence of AI; published 2022-04-07, no AI statement on the page | Minka (low table) |
| `sketchfab/chabudai_light` | Chabudai, very light round folding table (untextured) (by moli0000) | 196 | CC BY 4.0 | AI: no evidence of AI; published 2022-02-02, no AI statement on the page | Minka family table |
| `sketchfab/tansu` | Tansu chest of drawers (museum scan; drawer-open animation) (by Museo de Zaragoza) | 15,736 | CC BY 4.0 | Possibly AI (unknown): published 2025-05-31, no statement either way; museum photo scan (Museo de Zaragoza), so AI very unlikely | Minka bedroom / storeroom |
| `sketchfab/japanese_doll` | Japanese doll (by Sakchai.Sompila) | 13,825 | CC BY 4.0 | AI: no evidence of AI; published 2019-07-13 (before 2022) | Minka (also the school lost-and-found shelf) |
| `sketchfab/ko_omote_mask` | Ko-omote Noh mask (rigged, 1 clip) (by n-) | 47,936 | CC BY 4.0 | AI: no evidence of AI; published 2019-02-10 (before 2022) | The house item / wall mask |
| `sketchfab/jubako` | Jubako lacquered food boxes (by seirogan) | 8,128 | CC BY 4.0 | AI: no evidence of AI; published 2019-02-06 (before 2022) | Altar offering / kitchen |
| `sketchfab/futon_bed` | Futon bed (by tobei) | 30,902 | CC BY 4.0 | AI: no evidence of AI; published 2019-09-04 (before 2022) | Minka bedroom |
| `sketchfab/psx_ghost` | PSX ghost (unrigged) (by petya-petyavich) | 818 | CC BY 4.0 | Possibly AI (unknown): published 2024-02-24, no statement either way; small hand-made PSX mesh by the maker of other PSX models | The dead wife's glimpses |

### Sounds

| Path | Sound | Length | Licence | AI |
|---|---|---|---|---|
| `freesound/172738_crying_woman/crying_woman.wav` | crying woman.wav (by AlucardsBride) | 26 s | CC0 | AI: no evidence of AI; uploaded 2012-12-30 (before 2022) |
| `freesound/213299_walking_on_tatami/walking_on_tatami.ogg` | Walking on a tatami.mp3 (by Taira Komori) | 8 s | CC BY 4.0 | AI: no evidence of AI; uploaded 2014-01-08 (before 2022) |
| `freesound/361862_farmhouse_footsteps/farmhouse_footsteps.ogg` | Japan_Ina_Farmhouse_Footsteps_TAKE_1_Wooden_Planks_Tatami_Mats_24bit_96KHz.wav (by RutgerMuller) | 194 s | CC0 | AI: no evidence of AI; uploaded 2016-10-08 (before 2022) |
| `freesound/361873_farmhouse_heavy_rain/farmhouse_heavy_rain.ogg` | Japan_Ina_Alps_Heavy_Rain_Traditional_Farmhouse_1_24bit_96KHz.wav (by RutgerMuller) | 180 s | CC0 | AI: no evidence of AI; uploaded 2016-10-08 (before 2022) |
| `freesound/501168_furin_wind_chime/furin_wind_chime.wav` | Furin japanese wind chime.wav (by ayustat2001) | 4 s | CC0 | AI: no evidence of AI; uploaded 2020-01-06 (before 2022) |
| `freesound/613091_broken_music_box/broken_music_box.ogg` | broken music box 2 (by f-r-a-g-i-l-e) | 78 s | CC0 | AI: no evidence of AI; uploaded 2021-12-28 (before 2022) |
| `freesound/796198_wind_creaking_wood/wind_creaking_wood.ogg` | Wind in the countryside, Leaves and creaking wood. (by fran_marenco) | 230 s | CC0 | **Possibly AI** (unknown): uploaded 2025-04-01, sounds like a real recording but no statement either way |
| `freesound/816687_woman_humming/woman_humming.ogg` | woman humming cathedral (by Pennywind) | 54 s | CC0 | **Possibly AI** (unknown): uploaded 2025-07-21, sounds like a real recording but no statement either way |
| `freesound/843263_shoji_sliding/shoji_sliding.wav` | SlidingDoors (by Sandwichbill) | 4 s | CC0 | **Possibly AI** (unknown): uploaded 2026-01-26, sounds like a real recording but no statement either way |

## The Cassette: high school at night

### Models

| Path | What | Triangles | Licence | AI | Intended use |
|---|---|---|---|---|---|
| `sketchfab/school_chair` | Japanese school chair (steel and wood; untextured, material colours) (by yuuuusukeeee) | 6,024 | CC BY 4.0 | AI: no evidence of AI; published 2022-09-28, no AI statement on the page; same artist as our apartment models, long consistent portfolio | Classrooms |
| `sketchfab/school_desk` | Japanese school desk (by yuuuusukeeee) | 11,998 | CC BY 4.0 | AI: no evidence of AI; published 2022-07-24, no AI statement on the page; same artist as our apartment models, long consistent portfolio | Classrooms |
| `sketchfab/school_entrance` | School entrance with getabako shoe lockers (by Comicaroid) | 56,824 | CC BY 4.0 | Possibly AI (unknown): published 2023-02-25, no statement either way; same artist as our apartment models, long consistent portfolio | School entrance hall |
| `sketchfab/school_hallway` | School hallway pieces (windows, doors, signs) (by yuuuusukeeee) | 39,940 | CC BY 4.0 | AI: no evidence of AI; published 2022-09-25, no AI statement on the page; same artist as our apartment models, long consistent portfolio | Corridors |
| `sketchfab/school_stairs` | School stairs (by yuuuusukeeee) | 47,636 | CC BY 4.0 | AI: no evidence of AI; published 2022-09-25, no AI statement on the page; same artist as our apartment models, long consistent portfolio | Stairwell |
| `sketchfab/school_classroom` | Whole Japanese classroom, light version (by yuuuusukeeee) | 571,494 | CC BY 4.0 | AI: no evidence of AI; published 2022-09-28, no AI statement on the page; same artist as our apartment models, long consistent portfolio | Take pieces (blackboard, lockers, teacher's desk) |
| `sketchfab/school_desk_and_chair` | School desk and chair (lighter backup pair) (by T I A N) | 11,230 | CC BY 4.0 | AI: no evidence of AI; published 2018-03-21 (before 2022) | Classrooms |
| `sketchfab/vintage_upright_piano` | Vintage upright piano with bench (by Zack_Hawley) | 10,834 | CC BY 4.0 | AI: no evidence of AI; published 2021-12-14 (before 2022) | Music room |
| `sketchfab/japanese_squat_toilet` | Japanese squat toilet (floor-level, with surround) (by nihaldevang4) | 59,544 | CC BY 4.0 | AI: no evidence of AI; published 2020-08-15 (before 2022) | Girls' toilets (third stall) |
| `sketchfab/school_locker` | Old metal school locker (by Lee Studio) | 1,257 | CC BY 4.0 | AI: no evidence of AI; published 2019-10-12 (before 2022) | Staff room / changing room |

### Sounds

| Path | Sound | Length | Licence | AI |
|---|---|---|---|---|
| `freesound/155843_piano_strings_gliss/piano_strings_gliss.wav` | FX Sample GLISS.wav (by day_tripper13) | 12 s | CC0 | AI: no evidence of AI; uploaded 2012-05-17 (before 2022) |
| `freesound/192576_gym_room_tone/gym_room_tone.ogg` | room-tone 44x22x6m gym LONG 130626_04.flac (by klankbeeld) | 180 s | CC BY 4.0 | AI: no evidence of AI; uploaded 2013-06-27 (before 2022) |
| `freesound/262507_ball_bouncing/ball_bouncing.ogg` | Dribbling basketball (by OBXJohn) | 45 s | CC0 | AI: no evidence of AI; uploaded 2015-01-26 (before 2022) |
| `freesound/370178_westminster_chime/westminster_chime.wav` | 4-tone chime WESTMINSTER (by mpaol2023) | 5 s | CC0 | AI: no evidence of AI; uploaded 2016-12-07 (before 2022) |
| `freesound/370181_electronic_school_bell/electronic_school_bell.wav` | Electronic School Bell (by mpaol2023) | 7 s | CC0 | AI: no evidence of AI; uploaded 2016-12-07 (before 2022) |
| `freesound/378400_chalk_on_blackboard/chalk_on_blackboard.wav` | Writing by chalk on the blackboard.wav (by deleted_user_7020630) | 15 s | CC0 | AI: no evidence of AI; uploaded 2017-01-29 (before 2022) |
| `freesound/536770_wooden_floor_footsteps/wooden_floor_footsteps.wav` | Footsteps on a wooden floor.wav (by doctorphil) | 43 s | CC0 | AI: no evidence of AI; uploaded 2020-09-27 (before 2022) |
| `freesound/652992_creepy_girl_laugh/creepy_girl_laugh.wav` | Creepy Girl Laugh (by IENBA) | 21 s | CC0 | AI: no evidence of AI; uploaded 2022-10-10, no AI statement on the page |
| `freesound/812140_town_chime_455pm/town_chime_455pm.ogg` | Hatoyama Chime 4:55pm (by mateo2322) | 58 s | CC0 | **Possibly AI** (unknown): uploaded 2025-06-15, sounds like a real recording but no statement either way |

## The Binoculars: mountain path to the shrine

### Models

| Path | What | Triangles | Licence | AI | Intended use |
|---|---|---|---|---|---|
| `sketchfab/torii_gate` | Torii gate (by Bazylonator) | 15,564 | CC BY 4.0 | AI: no evidence of AI; published 2020-04-16 (before 2022) | Along the shrine stairs |
| `sketchfab/old_torii` | Old weathered torii (by NPHoa_Kagoby) | 14,080 | CC BY 4.0 | AI: no evidence of AI; published 2022-05-18, no AI statement on the page | Top of the stairs |
| `sketchfab/toro_lantern_01` | Stone lantern (tōrō), shape 1 (by quornstar) | 5,265 | CC BY 4.0 | AI: no evidence of AI; published 2020-07-17 (before 2022) | Lining the stairs |
| `sketchfab/toro_lantern_02` | Stone lantern (tōrō), shape 2 (by panrichi) | 8,296 | CC BY 4.0 | AI: no evidence of AI; published 2022-01-20, no AI statement on the page | Lining the stairs |
| `sketchfab/japanese_shrine_hall` | Japanese shrine hall (by Wolvemancer) | 41,898 | CC BY 4.0 | AI: no evidence of AI; published 2020-09-04 (before 2022) | Shrine at the top |
| `sketchfab/japanese_shrine_greeng` | Japanese shrine (second option, GreenG) (by GreenG) | 34,846 | CC BY 4.0 | AI: no evidence of AI; published 2022-05-25, no AI statement on the page | Alternative shrine hall |
| `sketchfab/komainu_scan` | Komainu guardian lion-dogs (photo scan) (by seirogan) | 13,401 | CC BY 4.0 | AI: no evidence of AI; published 2021-09-08 (before 2022); photo scan | At the gate |
| `sketchfab/fox_statues_scan` | Kitsune fox statues (photo scan) (by seirogan) | 11,132 | CC BY 4.0 | AI: no evidence of AI; published 2021-09-10 (before 2022); photo scan | Inari guardians |
| `sketchfab/small_shrine_scan` | Small shrine, Yanagimori Shrine (photo scan) (by seirogan) | 54,440 | CC BY 4.0 | AI: no evidence of AI; published 2021-06-22 (before 2022); photo scan | Roadside shrine halfway up |
| `sketchfab/hokora` | Hokora (very light roadside shrine) (by Derik_Nicolas) | 644 | CC BY 4.0 | AI: no evidence of AI; published 2019-12-05 (before 2022) | Backup roadside shrine |
| `sketchfab/koshinto_stones_scan` | Kōshin-tō stone carvings at Hōei Inari Shrine, Shibuya (photo scan) (by seirogan) | 34,995 | CC BY 4.0 | AI: no evidence of AI; published 2021-10-04 (before 2022); photo scan | Weathered stones by the path |
| `sketchfab/jizo_mitama` | Jizo statues (by Ria_Xana) | 21,952 | CC BY 4.0 | AI: no evidence of AI; published 2019-12-14 (before 2022) | By the path |
| `sketchfab/jizo_shrine` | Jizo shrine (stylised, hand-painted look) (by cornylope) | 19,546 | CC BY 4.0 | Possibly AI (unknown): published 2023-01-18, no statement either way; hand-painted stylised model | By the path (style is more cartoon than the rest) |
| `sketchfab/japanese_cemetery` | Japanese cemetery corner (gravestones, sotoba) (by Kesiana) | 29,045 | CC BY 4.0 | AI: no evidence of AI; published 2020-07-14 (before 2022) | Graveyard beside the path |
| `sketchfab/kyoto_bus_stop` | Kyoto bus stop shelter with red post box and lantern (by Mikail Karaca) | 6,570 | CC BY 4.0 | AI: no evidence of AI; published 2020-01-28 (before 2022) | Rural bus stop |
| `sketchfab/paper_lantern` | Paper lantern (chōchin) (by Abel Gamero) | 1,312 | CC BY 4.0 | AI: no evidence of AI; published 2021-02-02 (before 2022) | Hanging at the shrine |
| `sketchfab/hannya_mask` | Hannya mask (untextured, red material) (by tadeomosconi) | 19,992 | CC BY 4.0 | AI: no evidence of AI; published 2019-04-22 (before 2022) | Storehouse / worn by the follower (or the house Hannya woman) |
| `sketchfab/saisen_box` | Saisen offering box, Kyoto (photo scan) (by MTSU Animation Virtual Production) | 19,999 | CC BY 4.0 | Possibly AI (unknown): published 2023-09-03, no statement either way; photo scan by a university virtual-production group, so AI unlikely | In front of the shrine hall |

### Sounds

| Path | Sound | Length | Licence | AI |
|---|---|---|---|---|
| `freesound/197023_small_forest_stream/small_forest_stream.ogg` | small stream forest (by Yuval) | 144 s | CC0 | AI: no evidence of AI; uploaded 2013-08-13 (before 2022) |
| `freesound/231851_footsteps_stone/footsteps_stone.ogg` | Walk Stone (by alegemaate) | 4 s | CC0 | AI: no evidence of AI; uploaded 2014-04-01 (before 2022) |
| `freesound/365257_japan_night_insects/japan_night_insects.ogg` | Japan_Kashiwa_Insects_Far_and_Upclose.wav (by RutgerMuller) | 203 s | CC0 | AI: no evidence of AI; uploaded 2016-10-27 (before 2022) |
| `freesound/368821_shrine_bell/shrine_bell.wav` | Japan_Kyoto_Temple_Donating_Bell2.wav (by RutgerMuller) | 8 s | CC0 | AI: no evidence of AI; uploaded 2016-11-21 (before 2022) |
| `freesound/400097_crickets_tokyo/crickets_tokyo.wav` | Crickets (by harrietniamh) | 11 s | CC BY 4.0 | AI: no evidence of AI; uploaded 2017-08-21 (before 2022) |
| `freesound/488068_footsteps_mud_single/footsteps_mud_single.wav` | Footsteps_Mud_01.wav (by BenDrain) | 6 s | CC0 | AI: no evidence of AI; uploaded 2019-10-10 (before 2022) |
| `freesound/503262_footsteps_wet_leaves/footsteps_wet_leaves.ogg` | Walking forest wet leaves foley trousers rustle.wav (by nickmaysoundmusic) | 54 s | CC0 | AI: no evidence of AI; uploaded 2020-01-23 (before 2022) |
| `freesound/519190_suzu_bell/suzu_bell.ogg` | Suzu - Japanese Bell (by DiSK) | 68 s | CC0 | AI: no evidence of AI; uploaded 2020-05-22 (before 2022) |
| `freesound/534478_footsteps_gravel/footsteps_gravel.wav` | 2 men walking on gravel path.wav (by Vital_Sounds) | 44 s | CC0 | AI: no evidence of AI; uploaded 2020-09-08 (before 2022) |
| `freesound/548384_footsteps_mud_boots/footsteps_mud_boots.wav` | Footsteps_Mountain_Boots_Mud_Mono.wav (by Nox_Sound) | 15 s | CC0 | AI: no evidence of AI; uploaded 2020-12-17 (before 2022) |
| `freesound/647289_wind_trees_night_rain/wind_trees_night_rain.ogg` | Wind slightly shaking trees at night, with very light rain, few birds sing far in the countryside in Nebraska (by felix.blume) | 180 s | CC0 | AI: no evidence of AI; uploaded 2022-08-17, no AI statement on the page |

## Mixamo (all dreams)

| Path | What | Licence | Notes |
|---|---|---|---|
| `mixamo/parasite/parasite.glb` | Parasite + 27 clips (was 15) | Mixamo | Added: Sitting Idle, Sitting Talking, Sitting Laughing, Sitting Disapproval, Sitting Idle Patient, Praying, Sleeping Idle, Sad Idle, Sad Idle 2, Dizzy Idle, Looking Around, Zombie Punching (all loop except Zombie Punching) |
| `mixamo/zombiegirl/zombiegirl.glb` | Zombiegirl + the same 27 clips | Mixamo | Same clip names as before, so the car-park tryout keeps working |
| `mixamo/josh/josh.glb` | Josh (49,593 triangles) + the same 27 clips | Mixamo | Mental-ward patient. Bones renamed from mixamorig5: to mixamorig:; textures 1024 px |

Raw FBX copies are in `build/mixamo_src/` (not committed). "Sad Idle 2" is the second Sad Idle download (the one that was in the house folder; it is a different take, 33 bones).

## Rejected

Nothing was rejected: every downloaded item had a commercial-use licence (all Sketchfab models CC BY 4.0, Freesound CC0 or CC BY 4.0, Codyanka CC0, Mixamo royalty-free). No NC, ND or share-alike item was downloaded.
Left out: one duplicate download (`758862 ... (1).wav`, identical, deleted), Unity material files and .blend sources in the Codyanka packs, the original heavy glTFs of the five reduced models.

## Still missing (not in the inbox)

- Monsters: PS1-PSX Horror Killer (itch, hospital/car park), PSX Horror Entity (itch, house), PSX Snatcher (shrine), PSX Spirit-Girl (school), PSX Eyeless Ghost (hospital), "PSX style zombie" by Weegee123 (second patient), Low Poly Japanese Yokai Starter Pack (Fab; needs a licence screenshot).
- Mixamo: the re-rigged **scientist** (the re-rigged secretary arrived in the house folder at 16:21 and was moved to `_inbox/mixamo/secretary_psx (Mixamo re-rig).fbx`, 932 triangles, mixamorig bones; not converted yet), a second patient body (Ty / Kate / Remy), and these clips: Mutant Roaring, Standing Taunt, Running, Mutant Swiping, Mutant Punch, Laying Idle, a calm Idle, Sit To Stand, Crawling, Zombie Agonizing, Crying, Zombie Stand Up, Stabbing, Walking Backwards, Mutant Walking, Mutant Run, Mutant Breathing Idle, Mutant Jumping.
- Not found free (from the list, unchanged): butsudan, kotatsu, kamado, irori, kakejiku, shimenawa, kura, Japanese cedars.
