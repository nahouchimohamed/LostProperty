# PSX Japanese Mountain Village

A mountain village in Japan on the evening of 20 August 1983, in the style of late-90s survival horror. The last bus came and nobody got on: Kiriyama, an invented place at the end of the road behind a tunnel, with its shop, bath house, school, farmhouses and shrine. Everything is a snapping kit: earth-plastered and boarded houses you can walk into, with sliding paper doors, tatami, hearth and kitchen, tile, thatch and iron roofs with hips and valleys, dry stone terraces, lanes, rice paddies, a stair of red gates, graves in the cedar forest, and all that people left standing in the rooms. All names, signs and notices are invented, and every Japanese text says something that fits its place.

**357 low-poly models** (171,664 triangles in total), **498 PS1-style textures**, 135 moving parts, PS1 shaders for Godot 4 and Unity and a ready-made example level.

## Contents

- **Kit Walls (39):** Seven kinds of wall on one grid: plank, burnt board, ochre clay, white plaster, school, bath house and thick storehouse walls, as plain pieces of 1 m and 2 m, with window, sliding opening or entrance from the ground, a worn and a broken one, an alcove and a low bath partition, plus corner posts and stone bases.
- **Kit Doors and Windows (26):** Paper doors whole, torn and lit from behind, painted doors with pine and reeds, lattice, glass, plank, school and storehouse doors, a door nailed shut with paper strips, storm shutters with their box, five kinds of window, reed blinds, and door curtains for the bath house and the shop. The leaves slide or turn.
- **Kit Floors and Ceilings (26):** Boards, broken boards, packed earth, bath tiles, tatami as single mats and as whole rooms of 4.5, 6 and 8 mats, a sunken hearth, floor edges, verandas with corners and a broken one, ceilings, roof beams, a ladder, a chest stair and a plain stair with rail.
- **Kit Tile Roof (20):** Grey clay tiles: slopes, hips, valleys, eaves, verges, ridges with end tiles and ridge knots, a roof with a hole, a small pent roof and the gables to go with them.
- **Kit Thatch and Iron Roof (20):** Thick thatch with the same set of pieces, a smoke vent for the ridge and a rotten hole, and a rusty corrugated iron roof for sheds.
- **Kit Stone and Steps (19):** Dry stone terrace walls 1 m high with corners, a drain hole and a collapsed piece, stone stairs with cheeks and landings, shrine paving, a step stone, a stone fence, and a road tunnel: its mouth, the lining in the light, three pieces that lead into the dark and a rockfall that closes it.
- **Kit Lane and Ground (41):** Earth lane, wheel ruts, asphalt road, grass, forest floor and moss, with wavy edges and corners between them, a road mouth, banks, a stone drain, rice paddies with ridges and two stages of rice, bamboo and plank fences, guard rail, plants for the foot of a wall and overhead wires.
- **Shrine and Graves (25):** Red gates large, small and leaning, a hall front with offering box, bell rope and steps, fox figures, stone lanterns, a water basin, prayer plaques, straw rope and paper streamers, grave stones, an old row of graves, flower vases, incense burner and a wayside figure with its hut.
- **House Furniture (22):** Low table, heated table, bedding laid, folded and hung out, cushions, chests, a wide chest left open, household altar with doors, a photo frame without a photo, folding screen, scroll, sewing machine, television on legs, telephone, fan, clock that stands at 6:50, calendar, wind chime, toys and a red school bag.
- **Kitchen and Hearth (19):** Clay stove with pots, stone sink, water jar, rice barrel, pickle tub, rice cooker, shelf, firewood, hearth hook, kettle, tea things, bowls with a meal still in them, a sake bottle, sieve and a string of radishes.
- **School and Bath (18):** Blackboard, desks and chairs, teacher's desk with drawers, organ, letter strip, village map, a register with names crossed out, abacus, tiled bath tub, painted lake for the bath wall, attendant's stand, lockers, stools, buckets, basket, boiler and a milk box.
- **Shop and Street (19):** The last bus with a door that opens and an aisle you can walk down, a small pickup, bicycle, handcart, bus shelter and stop sign, drinks machine, ice chest, cigarette window, shop counter, full shelf, sweet jars, post box, notice board, road mirror, street lamp, two poles for the wires and a fire bell ladder.
- **Festival and Dolls (15):** A festival that never took place: stall, drum, portable shrine, tall banners, lantern strings and lanterns, three masks, and the doll steps with emperor, empress and attendants. One doll is missing from its place. It sits on the well.
- **Yard and Field (21):** Well with a crank, pump hut, foot-driven thresher, drying rack, sheaves, scarecrows, straw bags, hoe, rake, mortar, basket, straw hat, raincoat and sandals, clogs, oiled paper umbrellas, a little windmill, and twelve pairs of sandals in a row.
- **Plants (11):** Cedars, persimmon tree, garden pine, two bamboos, ferns, tall weeds, grass, moss and red spider lilies.
- **Lamps and Signs (15):** Ceiling lamps, paper floor lamp, paper lantern, signs for shop, bath, school, bus and fire water, festival poster, notices, paper strips, and stains of moss, soot and water to put on walls.
- **Far View (1):** A ring of evening sky with misty mountain ridges, 220 m across, to stand around the whole village.
- **Example level:** Kiriyama at dusk, one place you can walk from end to end: the road from the tunnel, closed by a rockfall after a few steps, to the turning place with the last bus, the shop, the merchant's house that was closed from outside and stands open at the back, a storehouse, a thatched cottage, the bath house with changing room and tiled bath, the school with corridor, class room and teachers' room, the farmhouse with kitchen, hearth and four rooms, the well, the square made ready for the festival, the stair of red gates, the graves in the forest, the shrine and the rice terraces that go down into the mist. As `Example_Level/PSX_Japanese_Village_Example_Level.glb` and `.fbx`, and as a second scene with lights and cameras in the Blender file. **The sky** is a model, the ring `sky_evening_ridges`, and it already stands in the level: you need no other background. Its picture `T_SkyEvening` lies in `Textures` too, for a sky of your own. Leave the ring out of the fog and give it no light: in the GLB files it is unlit already, with the FBX files take an unlit one-sided material for it (in Unity *Universal Render Pipeline/Unlit* or *Unlit/Texture*), otherwise it gets too bright.

## Building with the kit

Everything snaps to a 2 x 2 m grid. House floors lie 0.40 m above the ground on stone bases, walls are 2.60 m high, so the wall top and the foot of the roof are at 3.00 m; entrances and storehouse walls stand on the ground and are 3.00 m high. An upper storey is set at 3.00 m and gets its roof at 5.60 m. Terraces rise 1.00 m. Tatami are 2 x 1 m to fit the grid.

- **Walls:** the origin is on the floor at the left end, the piece runs 2 m to the right and is centred on the grid line. Fronts face -Y in Blender and +Z in glTF.
- **Doors, windows and gates:** every pair of doors, every window, blind, curtain and shutter has the origin of the wall piece it belongs to: on its lower edge at the left end, not in the middle. The leaves inside a pair are parts of their own that slide along the wall or turn.
- **Floors and ceilings:** the origin is a corner of the tile. The top of a floor and the underside of a ceiling are at height 0, so a ceiling goes to the wall height.
- **Corner posts and columns** stand on the grid points and cover the joints between walls.
- **Props** have their origin on the ground, on the wall behind them or on the ceiling above them, depending on where they belong (`stands_on` in `asset_manifest.json`).

## Moving parts

Doors, drawers, lids and wheels are separate child objects with their origin on the hinge, runner or axle, so they open in any engine with one rotation or one move. In the GLB files every part that turns, spins or slides carries its range as custom data (glTF `extras`): `open_deg` with `axis`, `spin` with `axis` for what turns all the way round, or `slide` in metres. The same list is in `asset_manifest.json`.

## Engines

- **Godot 4:** copy the `GLB` folder into your project and drag the models into your scene. Textures are inside, sharp pixel filtering is already on, and every moving part is a node of its own. `Example_Level/PSX_Japanese_Village_Example_Level.glb` opens as one scene; add your own lights. The PS1 materials and the low-resolution screen are in `Shaders/Godot4`. With these materials, turn automatic LODs off: untick *Generate LODs* in the Import dock, or set *Rendering > Mesh LOD > LOD Change > Threshold Pixels* to 0 in the project settings. Godot otherwise merges flat wall faces, and the PS1 texture warp then bends tiles and stripes. For collision, choose a physics shape in the import settings of the model.
- **Unity:** use the FBX files. Their pictures are inside: select the models, open *Materials* in the Inspector, press *Extract Textures* and choose the folder the models are in, then every material finds its picture. Set the textures to Point and no compression, and take the materials from `Shaders/Unity` (Universal Render Pipeline and Built-in).
- **Everything else:** any engine or program that reads GLB, FBX or OBJ.

## Technical details

- **Formats:** GLB (textures inside), FBX (textures embedded), OBJ + MTL, and a Blender 5 `.blend` with every model marked as an asset for the Asset Browser.
- **Scale:** 1 unit = 1 metre.
- **Textures:** 346 model textures, 26 shared ones for lights and signs, glass and cut-outs, and 126 tileable materials for your own walls, floors and props. 32 to 1024 pixels, up to 48 colours each, as PNG.
- **Look:** use point / nearest filtering and no texture compression. All materials are matte.
- **Cut-outs** (alpha clip / masked, two-sided): `T_CutBamboo_Dark`, `T_CutCedar_Dim`, `T_CutDry_Orange`, `T_CutDry_Yellow`, `T_CutFern_Dark`, `T_CutLeaf_Yellow`, `T_CutPine_Yellow`, `T_CutTuftWide_Green`, `T_CutTuft_Dim`, `T_CutWeeds_Dim`, `T_GateText`, `T_Ink`, `T_Persimmon_Orange`, `T_RiceCut_Yellow`, `T_SkyEvening`, `T_SpiderLily_Orange`, `T_StainMoss`, `T_StainSoot`, `T_StainWater`, `T_ThatchFringe`.
- **See-through** (alpha blend): `T_FrostGlass_Green`.
- **Glowing** (emissive): `T_GlowWarm`, `T_LanternBox`, `T_LanternC`, `T_PaperGlow`, `T_SkyEvening`.
- **Which side is outside:** the front of a wall (-Y in Blender, +Z in glTF) is the OUTSIDE of plank, burnt, school, bath and storehouse walls. Their back is finished for the room: clay, plaster, boards or tiles. Ochre and white walls look the same on both sides and serve as walls between rooms. With `wall_white_alcove` the front is the ROOM side; the niche stands 0.55 m deep behind it.
- **One rule for almost everything:** what fills, covers or hangs on a 2 m wall piece has the same origin as that piece. Give the doors, the window, the shutters, the blind, the curtain, the base or the pent roof the position and rotation of the wall (the base at height 0, the wall at 0.40) and it sits where it belongs.
- **Entrances** (`_entry`) take `lattice_door_pair`, `door_entry_glass_pair`, `door_school_entry_pair` or `door_sealed_strips`. The raised openings (`_slide`) take the paper doors, painted doors, `door_school_pair` and the shutters. `fusuma_pine_pair` next to `fusuma_pine_pair_b` is one picture over 4 m; the reeds work the same way.
- **Corners of a house:** `post_corner` on every grid point where walls meet, `base_corner` below it. The storehouse has its own `wall_store_corner`, turned by 0 degrees at the front left, 90 front right, 180 back right, 270 back left.
- **Roofs** stand at the wall top. A slope covers 2 x 2 m; tile rises 1 m on that, thatch 2 m, iron 1 m. A house 4 m deep has a gable at each end: `verge_l` at the left end, `verge_r` with its origin 2 m before the right end, and the same for the `verge_eave_` pieces. A house 8 m deep gets a hipped roof: one ring of hips and slopes, a second ring 2 m further in and one slope higher, then the ridge with a `ridge_knot` at each end. Valleys and inner eave corners are for houses with a wing.
- **Ground edges:** `_edge_grass_2m` has its grass on the +Y side. `_corner` has grass in one quarter only, at +X +Y, `_corner_inner` has grass everywhere but there. The same three pieces exist for lane, road and forest floor. `road_to_lane_left`, `_2m` and `_right` open the road into a lane.
- **Banks:** `bank_2m` rises 1 m towards +Y, `bank_corner` is high at +X +Y, `bank_corner_inner` is low at -X -Y. Where a bank ends beside flat ground, `stone_steps_cheek_2m` closes its open side.
- **Stairs cut into a terrace** have terrace walls on both sides. A stair that stands free gets a `stone_steps_cheek_2m` left and right. `gate_red_small` goes over the stair, one for every metre.
- **Paddies:** set them 0.12 m lower than the ground around them and put `paddy_edge_2m` with its corners on the border.
- **Poles** stand 8 m apart. From the foot of a pole, `wire_span_8m` starts 0.115 m to the back at 6.25 m height, 0.55 m to the left and right, and the third 0.29 m to the front at 5.48 m.
- **The tunnel:** `tunnel_wall_2m`, then `tunnel_wall_dim_2m`, `tunnel_wall_dark_2m` and `tunnel_wall_black_2m`, one behind the other. The last three bring their own road and get darker by their textures, so it is dark in there without any light setting. `tunnel_rockfall` has the origin of the piece it stands in and is nearly black too, it is made for the end of the dark.
- **Collision:** leave door curtains, paper streamers, grass and leaves without it. In the example level a figure of 0.35 m radius and 1.70 m height that climbs steps of 0.45 m gets into every house.
- **Against flicker:** the stains (`decal_`) lie 4 mm in front of the wall, so do not put two of them on one spot.
- **Lamps, lanterns and lit paper doors** glow, but bring no light source: put one 0.3 m below a lamp or just inside the paper. The positions and strengths of the example level are in the Blender file.
- **Fog:** a warm evening mist (around #8C7C74) from 13 to 92 m gives the look of the pictures.
- **Shaders:** `Shaders/` holds PS1-style materials with wobbling vertices and warped textures and a low-resolution 15-bit screen effect. See `Shaders/README_Shaders.txt`.

## Asset list

### Kit Walls (39)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `base_1m` | 204 | 1.00 x 0.20 x 0.40 |
| `base_2m` | 420 | 2.00 x 0.20 x 0.40 |
| `base_corner` | 48 | 0.24 x 0.24 x 0.40 |
| `post_corner` | 28 | 0.16 x 0.16 x 2.59 |
| `wall_bath_1m` | 160 | 1.00 x 0.14 x 2.60 |
| `wall_bath_2m` | 184 | 2.00 x 0.14 x 2.60 |
| `wall_bath_low_partition` | 484 | 2.00 x 0.35 x 1.07 |
| `wall_bath_window_high` | 252 | 2.00 x 0.14 x 2.60 |
| `wall_burnt_1m` | 108 | 1.00 x 0.14 x 2.60 |
| `wall_burnt_2m` | 144 | 2.00 x 0.14 x 2.60 |
| `wall_burnt_entry` | 440 | 2.00 x 0.24 x 3.00 |
| `wall_burnt_slide` | 136 | 2.00 x 0.14 x 2.60 |
| `wall_burnt_window` | 272 | 2.00 x 0.14 x 2.60 |
| `wall_ochre_1m` | 72 | 1.00 x 0.14 x 2.60 |
| `wall_ochre_2m` | 84 | 2.00 x 0.14 x 2.60 |
| `wall_ochre_broken` | 724 | 2.00 x 0.35 x 2.60 |
| `wall_ochre_door_1m` | 72 | 1.00 x 0.14 x 2.60 |
| `wall_ochre_slide` | 416 | 2.00 x 0.14 x 2.60 |
| `wall_ochre_window` | 224 | 2.00 x 0.14 x 2.60 |
| `wall_plank_1m` | 152 | 1.00 x 0.14 x 2.60 |
| `wall_plank_2m` | 188 | 2.00 x 0.14 x 2.60 |
| `wall_plank_entry` | 440 | 2.00 x 0.24 x 3.00 |
| `wall_plank_slide` | 136 | 2.00 x 0.14 x 2.60 |
| `wall_plank_window` | 288 | 2.00 x 0.14 x 2.60 |
| `wall_plank_worn` | 240 | 2.04 x 0.43 x 2.60 |
| `wall_school_1m` | 156 | 1.00 x 0.14 x 2.60 |
| `wall_school_2m` | 216 | 2.00 x 0.14 x 2.60 |
| `wall_school_entry` | 428 | 2.00 x 0.24 x 3.00 |
| `wall_school_slide` | 136 | 2.00 x 0.14 x 2.60 |
| `wall_school_window` | 356 | 2.00 x 0.14 x 2.60 |
| `wall_store_2m` | 144 | 2.00 x 0.42 x 3.00 |
| `wall_store_corner` | 76 | 0.40 x 0.40 x 3.00 |
| `wall_store_door` | 284 | 2.00 x 0.43 x 3.00 |
| `wall_white_1m` | 72 | 1.00 x 0.14 x 2.60 |
| `wall_white_2m` | 84 | 2.00 x 0.14 x 2.60 |
| `wall_white_2m_b` | 84 | 2.00 x 0.14 x 2.60 |
| `wall_white_alcove` | 216 | 2.00 x 0.62 x 2.60 |
| `wall_white_door_1m` | 72 | 1.00 x 0.14 x 2.60 |
| `wall_white_slide` | 416 | 2.00 x 0.14 x 2.60 |

### Kit Doors and Windows (26)

| Model | Tris | Size W x D x H (m) | Moving parts |
| --- | ---: | --- | --- |
| `bamboo_blind_2m` | 276 | 1.90 x 0.07 x 1.72 | - |
| `bamboo_blind_rolled` | 236 | 1.88 x 0.20 x 0.30 | - |
| `door_entry_glass_pair` | 336 | 1.87 x 0.10 x 2.07 | 2 leaves |
| `door_plank_single_1m` | 168 | 0.86 x 0.11 x 1.99 | leaf |
| `door_school_entry_pair` | 288 | 1.87 x 0.10 x 2.07 | 2 leaves |
| `door_school_pair` | 288 | 1.87 x 0.10 x 2.00 | 2 leaves |
| `door_sealed_strips` | 476 | 1.99 x 0.16 x 2.07 | 2 leaves |
| `door_store_thick_pair` | 624 | 1.22 x 0.17 x 2.07 | 2 leaves |
| `fusuma_pine_pair` | 480 | 1.87 x 0.10 x 2.00 | 2 leaves |
| `fusuma_pine_pair_b` | 480 | 1.87 x 0.10 x 2.00 | 2 leaves |
| `fusuma_plain_pair` | 480 | 1.87 x 0.10 x 2.00 | 2 leaves |
| `fusuma_reeds_pair` | 480 | 1.87 x 0.10 x 2.00 | 2 leaves |
| `fusuma_reeds_pair_b` | 480 | 1.87 x 0.10 x 2.00 | 2 leaves |
| `lattice_door_pair` | 600 | 1.87 x 0.10 x 2.07 | 2 leaves |
| `noren_2m` | 564 | 1.80 x 0.12 x 0.66 | - |
| `noren_shop_2m` | 564 | 1.80 x 0.12 x 0.66 | - |
| `shoji_pair` | 408 | 1.87 x 0.10 x 2.00 | 2 leaves |
| `shoji_pair_lit` | 408 | 1.87 x 0.10 x 2.00 | 2 leaves |
| `shoji_pair_torn` | 1100 | 1.87 x 0.12 x 2.00 | 2 leaves |
| `shutter_box` | 108 | 1.12 x 0.20 x 2.13 | - |
| `shutter_pair` | 328 | 2.00 x 0.11 x 2.09 | 2 leaves |
| `window_bath_high` | 240 | 1.87 x 0.11 x 0.54 | 2 leaves |
| `window_glass_pair` | 264 | 1.87 x 0.10 x 1.20 | 2 leaves |
| `window_lattice` | 552 | 1.87 x 0.16 x 1.25 | 2 leaves |
| `window_school_sash` | 252 | 1.87 x 0.19 x 1.22 | 2 leaves |
| `window_shoji` | 312 | 1.87 x 0.10 x 1.20 | 2 leaves |

### Kit Floors and Ceilings (26)

| Model | Tris | Size W x D x H (m) | Moving parts |
| --- | ---: | --- | --- |
| `beam_roof_4m` | 244 | 4.00 x 0.30 x 0.91 | - |
| `beam_smoked_2m` | 12 | 2.00 x 0.15 x 0.22 | - |
| `ceiling_boards_2m` | 60 | 2.00 x 2.00 x 0.05 | - |
| `ceiling_boards_stained` | 136 | 2.00 x 2.00 x 0.23 | - |
| `floor_boards_1m` | 12 | 1.00 x 2.00 x 0.05 | - |
| `floor_boards_2m` | 12 | 2.00 x 2.00 x 0.05 | - |
| `floor_boards_broken` | 572 | 2.00 x 2.00 x 0.40 | - |
| `floor_earth_2m` | 12 | 2.00 x 2.00 x 0.10 | - |
| `floor_edge_2m` | 100 | 2.00 x 0.15 x 0.41 | - |
| `floor_edge_corner` | 60 | 0.14 x 0.14 x 0.41 | - |
| `floor_hearth_2m` | 350 | 2.00 x 2.00 x 0.42 | - |
| `floor_tiles_bath_2m` | 84 | 2.00 x 2.00 x 0.06 | - |
| `ladder_attic` | 172 | 0.48 x 0.80 x 2.96 | - |
| `stair_box_drawers` | 2756 | 2.00 x 0.81 x 2.60 | 5 doors, 11 drawers |
| `stair_plain_4m` | 376 | 0.90 x 4.03 x 2.60 | - |
| `stair_rail_4m` | 60 | 0.06 x 4.03 x 3.45 | - |
| `tatami_1x1m` | 20 | 1.00 x 1.00 x 0.06 | - |
| `tatami_2x1m` | 20 | 2.00 x 1.00 x 0.06 | - |
| `tatami_room_4half` | 100 | 3.00 x 3.00 x 0.06 | - |
| `tatami_room_6` | 120 | 4.00 x 3.00 x 0.06 | - |
| `tatami_room_8` | 160 | 4.00 x 4.00 x 0.06 | - |
| `veranda_1m` | 64 | 1.00 x 0.95 x 0.37 | - |
| `veranda_2m` | 100 | 2.00 x 0.95 x 0.37 | - |
| `veranda_broken_2m` | 364 | 2.00 x 0.95 x 0.39 | - |
| `veranda_corner` | 76 | 1.02 x 1.01 x 0.37 | - |
| `veranda_corner_inner` | 60 | 0.96 x 0.95 x 0.37 | - |

### Kit Tile Roof (20)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `gable_ochre_2m` | 60 | 2.00 x 0.14 x 1.02 |
| `gable_white_2m` | 60 | 2.00 x 0.14 x 1.02 |
| `pent_roof_2m` | 412 | 2.00 x 0.79 x 0.82 |
| `roof_tile_broken` | 708 | 2.00 x 2.00 x 1.24 |
| `roof_tile_eave_1m` | 216 | 1.00 x 0.87 x 0.60 |
| `roof_tile_eave_2m` | 400 | 2.00 x 0.87 x 0.60 |
| `roof_tile_eave_corner` | 350 | 0.95 x 0.95 x 0.78 |
| `roof_tile_eave_corner_inner` | 646 | 2.11 x 2.11 x 0.71 |
| `roof_tile_hip` | 326 | 2.16 x 2.16 x 1.39 |
| `roof_tile_ridge_1m` | 44 | 1.00 x 0.33 x 0.38 |
| `roof_tile_ridge_2m` | 44 | 2.00 x 0.33 x 0.38 |
| `roof_tile_ridge_end` | 236 | 0.57 x 0.52 x 0.56 |
| `roof_tile_ridge_knot` | 36 | 0.47 x 0.47 x 0.54 |
| `roof_tile_slope_1m` | 96 | 1.00 x 2.00 x 1.24 |
| `roof_tile_slope_2m` | 184 | 2.00 x 2.00 x 1.24 |
| `roof_tile_valley` | 314 | 2.23 x 2.23 x 1.33 |
| `roof_tile_verge_eave_l` | 140 | 0.50 x 0.82 x 0.71 |
| `roof_tile_verge_eave_r` | 172 | 0.50 x 0.82 x 0.71 |
| `roof_tile_verge_l` | 72 | 0.50 x 2.00 x 1.32 |
| `roof_tile_verge_r` | 76 | 0.50 x 2.00 x 1.32 |

### Kit Thatch and Iron Roof (20)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `gable_ochre_steep_2m` | 72 | 2.00 x 0.14 x 2.02 |
| `roof_iron_2m` | 272 | 2.00 x 2.00 x 1.17 |
| `roof_iron_edge_2m` | 248 | 2.00 x 0.45 x 0.34 |
| `roof_iron_ridge_2m` | 184 | 2.00 x 0.48 x 0.15 |
| `roof_iron_rusted_through` | 1022 | 2.00 x 2.00 x 1.17 |
| `roof_thatch_broken` | 258 | 2.00 x 2.06 x 2.70 |
| `roof_thatch_eave_2m` | 118 | 2.00 x 0.90 x 1.12 |
| `roof_thatch_eave_corner` | 126 | 1.19 x 1.19 x 1.23 |
| `roof_thatch_eave_corner_inner` | 286 | 2.22 x 2.22 x 1.39 |
| `roof_thatch_hip` | 278 | 2.67 x 2.67 x 2.78 |
| `roof_thatch_ridge_2m` | 232 | 2.00 x 1.55 x 1.11 |
| `roof_thatch_ridge_end` | 168 | 0.67 x 1.55 x 1.11 |
| `roof_thatch_ridge_knot` | 60 | 1.32 x 1.32 x 0.99 |
| `roof_thatch_slope_2m` | 136 | 2.00 x 2.06 x 2.70 |
| `roof_thatch_smoke_gable` | 556 | 2.52 x 2.06 x 2.36 |
| `roof_thatch_valley` | 266 | 2.44 x 2.44 x 2.94 |
| `roof_thatch_verge_eave_l` | 34 | 0.45 x 0.89 x 1.12 |
| `roof_thatch_verge_eave_r` | 34 | 0.45 x 0.89 x 1.12 |
| `roof_thatch_verge_l` | 32 | 0.45 x 2.06 x 2.70 |
| `roof_thatch_verge_r` | 32 | 0.45 x 2.06 x 2.70 |

### Kit Stone and Steps (19)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `shrine_paving_2m` | 12 | 2.00 x 2.00 x 0.12 |
| `step_stone` | 50 | 0.91 x 0.49 x 0.19 |
| `stone_fence_2m` | 156 | 2.00 x 0.30 x 1.19 |
| `stone_landing_2m` | 12 | 2.00 x 2.00 x 0.12 |
| `stone_steps_2m` | 276 | 2.00 x 2.01 x 1.00 |
| `stone_steps_cheek_2m` | 24 | 0.32 x 2.00 x 1.22 |
| `terrace_wall_1m` | 106 | 1.00 x 0.46 x 1.05 |
| `terrace_wall_2m` | 202 | 2.00 x 0.46 x 1.06 |
| `terrace_wall_collapsed` | 764 | 2.00 x 1.54 x 1.06 |
| `terrace_wall_corner` | 220 | 0.50 x 0.50 x 1.06 |
| `terrace_wall_corner_b` | 136 | 0.56 x 0.54 x 1.07 |
| `terrace_wall_corner_inner` | 56 | 0.36 x 0.36 x 1.06 |
| `terrace_wall_drain_hole` | 368 | 2.00 x 0.61 x 1.05 |
| `tunnel_mouth` | 348 | 8.09 x 0.80 x 5.30 |
| `tunnel_rockfall` | 2108 | 4.00 x 2.24 x 4.21 |
| `tunnel_wall_2m` | 124 | 4.50 x 2.00 x 4.15 |
| `tunnel_wall_black_2m` | 136 | 4.50 x 2.00 x 4.27 |
| `tunnel_wall_dark_2m` | 136 | 4.50 x 2.00 x 4.27 |
| `tunnel_wall_dim_2m` | 136 | 4.50 x 2.00 x 4.27 |

### Kit Lane and Ground (41)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `bank_2m` | 320 | 2.00 x 2.00 x 1.12 |
| `bank_corner` | 320 | 2.00 x 2.00 x 1.12 |
| `bank_corner_inner` | 320 | 2.00 x 2.00 x 1.12 |
| `bridge_slab` | 88 | 0.93 x 0.88 x 0.09 |
| `drain_2m` | 260 | 2.00 x 2.00 x 0.14 |
| `drain_corner` | 148 | 2.00 x 2.00 x 0.15 |
| `fence_bamboo_2m` | 1170 | 2.04 x 0.10 x 1.26 |
| `fence_bamboo_end` | 210 | 0.09 x 0.10 x 1.26 |
| `fence_plank_2m` | 204 | 2.01 x 0.12 x 1.75 |
| `fence_plank_broken` | 196 | 2.15 x 0.68 x 1.75 |
| `fence_plank_end` | 24 | 0.12 x 0.12 x 1.75 |
| `forest_edge_grass_2m` | 404 | 2.00 x 2.00 x 0.15 |
| `forest_edge_grass_corner` | 208 | 2.00 x 2.00 x 0.14 |
| `forest_edge_grass_corner_inner` | 260 | 2.00 x 2.00 x 0.14 |
| `ground_forest_2m` | 12 | 2.00 x 2.00 x 0.12 |
| `ground_grass_2m` | 12 | 2.00 x 2.00 x 0.12 |
| `ground_grass_2m_b` | 12 | 2.00 x 2.00 x 0.12 |
| `ground_moss_2m` | 12 | 2.00 x 2.00 x 0.12 |
| `guard_rail_2m` | 228 | 2.00 x 0.18 x 0.96 |
| `lane_2m` | 12 | 2.00 x 2.00 x 0.12 |
| `lane_edge_grass_2m` | 404 | 2.00 x 2.00 x 0.15 |
| `lane_edge_grass_2m_b` | 404 | 2.00 x 2.00 x 0.15 |
| `lane_edge_grass_corner` | 208 | 2.00 x 2.00 x 0.14 |
| `lane_edge_grass_corner_inner` | 260 | 2.00 x 2.00 x 0.14 |
| `lane_ruts_2m` | 724 | 2.00 x 2.00 x 0.14 |
| `lane_ruts_end_2m` | 734 | 2.00 x 2.00 x 0.14 |
| `paddy_2m` | 12 | 2.00 x 2.00 x 0.12 |
| `paddy_edge_2m` | 140 | 2.00 x 0.60 x 0.35 |
| `paddy_edge_corner` | 96 | 0.78 x 0.74 x 0.35 |
| `rice_plants_2m` | 80 | 2.06 x 2.03 x 0.81 |
| `rice_stubble_2m` | 100 | 1.74 x 1.79 x 0.17 |
| `road_2m` | 12 | 2.00 x 2.00 x 0.12 |
| `road_cracked_2m` | 496 | 2.00 x 2.00 x 0.28 |
| `road_edge_grass_2m` | 404 | 2.00 x 2.00 x 0.15 |
| `road_edge_grass_corner` | 208 | 2.00 x 2.00 x 0.14 |
| `road_edge_grass_corner_inner` | 260 | 2.00 x 2.00 x 0.14 |
| `road_to_lane_2m` | 404 | 2.00 x 2.00 x 0.12 |
| `road_to_lane_left` | 428 | 2.00 x 2.00 x 0.14 |
| `road_to_lane_right` | 428 | 2.00 x 2.00 x 0.14 |
| `wall_foot_plants_2m` | 92 | 2.07 x 0.43 x 0.48 |
| `wire_span_8m` | 126 | 8.00 x 0.02 x 0.34 |

### Shrine and Graves (25)

| Model | Tris | Size W x D x H (m) | Moving parts |
| --- | ---: | --- | --- |
| `fox_left` | 804 | 0.46 x 0.70 x 1.20 | - |
| `fox_right` | 804 | 0.46 x 0.70 x 1.20 | - |
| `gate_red_large` | 504 | 6.10 x 0.60 x 5.32 | - |
| `gate_red_leaning` | 498 | 3.66 x 1.52 x 3.36 | - |
| `gate_red_small` | 384 | 3.64 x 0.23 x 3.39 | - |
| `grave_flower_vases` | 244 | 0.51 x 0.26 x 0.56 | - |
| `grave_row_old` | 268 | 1.96 x 0.37 x 0.71 | - |
| `grave_stone_a` | 310 | 0.92 x 0.85 x 1.38 | - |
| `grave_stone_b` | 216 | 0.72 x 0.66 x 0.98 | - |
| `grave_stone_small` | 216 | 0.39 x 0.40 x 0.50 | - |
| `incense_burner` | 508 | 0.45 x 0.36 x 0.44 | - |
| `offering_box` | 258 | 1.07 x 0.54 x 0.59 | - |
| `paper_streamers` | 164 | 0.27 x 0.16 x 0.66 | - |
| `prayer_plaque_rack` | 724 | 1.98 x 0.96 x 2.08 | - |
| `purification_basin` | 428 | 1.23 x 0.87 x 1.10 | - |
| `shrine_bell_rope` | 1022 | 0.27 x 0.27 x 1.90 | rope |
| `shrine_hall_front` | 1268 | 4.90 x 4.66 x 4.29 | - |
| `shrine_plaque` | 108 | 0.51 x 0.06 x 0.89 | - |
| `shrine_steps_wood` | 520 | 1.87 x 0.97 x 1.35 | - |
| `stone_lantern` | 624 | 0.80 x 0.69 x 1.64 | - |
| `stone_lantern_toppled` | 532 | 1.95 x 1.62 x 0.45 | - |
| `straw_rope_2m` | 918 | 2.03 x 0.16 x 0.63 | - |
| `water_bucket_ladle` | 508 | 0.31 x 0.36 x 0.35 | - |
| `wayside_hut` | 448 | 1.30 x 1.20 x 1.83 | - |
| `wayside_statue_bib` | 740 | 0.36 x 0.34 x 0.73 | - |

### House Furniture (22)

| Model | Tris | Size W x D x H (m) | Moving parts |
| --- | ---: | --- | --- |
| `calendar_wall` | 56 | 0.24 x 0.04 x 0.30 | - |
| `clock_wall_pendulum` | 532 | 0.33 x 0.12 x 0.67 | pendulum |
| `dressing_mirror_low` | 696 | 0.58 x 0.34 x 1.15 | drawer, mirror |
| `electric_fan` | 1624 | 0.38 x 0.26 x 0.56 | head |
| `floor_cushion` | 308 | 0.58 x 0.58 x 0.10 | - |
| `folding_screen` | 240 | 2.26 x 0.27 x 1.50 | - |
| `futon_folded` | 516 | 1.00 x 0.75 x 0.57 | - |
| `futon_hung` | 456 | 2.30 x 0.72 x 1.62 | - |
| `futon_laid` | 716 | 1.39 x 2.02 x 0.22 | - |
| `hanging_scroll` | 182 | 0.59 x 0.04 x 1.49 | - |
| `household_altar` | 2124 | 0.79 x 0.57 x 1.50 | 2 doors, drawer, 2 lows |
| `kotatsu` | 616 | 1.81 x 1.63 x 0.38 | - |
| `low_table` | 320 | 0.81 x 0.81 x 0.33 | - |
| `memorial_photo_frame_empty` | 152 | 0.35 x 0.03 x 0.42 | - |
| `school_bag_red` | 408 | 0.25 x 0.41 x 0.19 | - |
| `sewing_machine` | 1544 | 0.98 x 0.44 x 1.10 | treadle, wheel |
| `tansu_chest` | 1448 | 0.98 x 0.46 x 1.00 | door, 4 drawers |
| `tansu_wide_open` | 1208 | 1.11 x 0.52 x 1.58 | 2 doors, 2 drawers |
| `telephone_rotary` | 552 | 0.32 x 0.21 x 0.18 | handset |
| `television_legs` | 648 | 0.68 x 0.47 x 1.20 | - |
| `toy_top_and_ball` | 1094 | 0.33 x 0.24 x 0.12 | - |
| `wind_chime` | 248 | 0.09 x 0.09 x 0.33 | strip |

### Kitchen and Hearth (19)

| Model | Tris | Size W x D x H (m) | Moving parts |
| --- | ---: | --- | --- |
| `bowl_rice` | 328 | 0.12 x 0.22 x 0.07 | - |
| `bowl_soup` | 468 | 0.12 x 0.12 x 0.09 | lid |
| `dried_radish_string` | 1860 | 1.66 x 0.16 x 0.67 | - |
| `firewood_stack` | 1068 | 1.58 x 0.44 x 1.02 | - |
| `hearth_pot_hook` | 1180 | 0.38 x 0.33 x 2.09 | - |
| `kettle_iron` | 582 | 0.26 x 0.30 x 0.30 | handle |
| `pickle_tub` | 588 | 0.41 x 0.41 x 0.44 | - |
| `pot_iron_lid` | 534 | 0.34 x 0.33 x 0.35 | lid |
| `rice_barrel` | 520 | 0.36 x 0.35 x 0.28 | lid |
| `rice_cooker` | 878 | 0.32 x 0.41 x 0.24 | lid |
| `sake_bottle` | 680 | 0.19 x 0.16 x 0.40 | - |
| `shelf_kitchen` | 3142 | 1.24 x 0.35 x 1.72 | - |
| `sieve_basket` | 396 | 0.49 x 0.45 x 0.05 | - |
| `sink_stone` | 760 | 1.16 x 0.62 x 1.14 | - |
| `stove_clay_double` | 1784 | 1.72 x 1.09 x 1.51 | 2 pots |
| `tea_cup` | 200 | 0.07 x 0.07 x 0.08 | - |
| `teapot` | 388 | 0.21 x 0.17 x 0.11 | lid |
| `tray_tea_set` | 1044 | 0.37 x 0.37 x 0.12 | lid |
| `water_jar` | 544 | 0.52 x 0.52 x 0.68 | lid |

### School and Bath (18)

| Model | Tris | Size W x D x H (m) | Moving parts |
| --- | ---: | --- | --- |
| `abacus` | 1114 | 0.36 x 0.10 x 0.02 | - |
| `attendant_stand` | 428 | 0.97 x 1.30 x 1.28 | - |
| `basket_clothes` | 364 | 0.51 x 0.41 x 0.23 | - |
| `bath_boiler` | 2988 | 1.43 x 1.30 x 3.02 | fire door |
| `bath_tub_tiled` | 260 | 2.03 x 2.03 x 0.95 | - |
| `blackboard` | 168 | 2.00 x 0.12 x 1.05 | - |
| `letter_strip` | 36 | 1.96 x 0.02 x 0.27 | - |
| `locker_wood_bath` | 900 | 1.38 x 0.42 x 1.32 | 12 doors |
| `map_wall_village` | 84 | 1.16 x 0.04 x 1.14 | - |
| `milk_box` | 1398 | 0.62 x 0.56 x 0.92 | door |
| `mural_lake_4m` | 60 | 3.99 x 0.04 x 1.99 | - |
| `register_crossed_out` | 48 | 0.42 x 0.32 x 0.03 | - |
| `school_chair` | 196 | 0.36 x 0.39 x 0.76 | - |
| `school_desk` | 228 | 0.62 x 0.42 x 0.67 | - |
| `school_organ` | 924 | 1.02 x 0.47 x 1.11 | - |
| `teacher_desk` | 660 | 1.24 x 0.64 x 0.80 | 3 drawers |
| `wash_bucket` | 588 | 0.25 x 0.26 x 0.12 | - |
| `wash_stool` | 80 | 0.30 x 0.18 x 0.21 | - |

### Shop and Street (19)

| Model | Tris | Size W x D x H (m) | Moving parts |
| --- | ---: | --- | --- |
| `bicycle` | 2524 | 0.54 x 1.76 x 0.96 | 2 wheels |
| `bus_shelter` | 660 | 2.90 x 2.05 x 2.51 | - |
| `bus_stop_sign` | 280 | 0.60 x 0.47 x 2.51 | - |
| `cigarette_window` | 1144 | 1.08 x 0.44 x 1.15 | 2 panes |
| `drinks_machine` | 340 | 0.76 x 0.69 x 1.84 | - |
| `fire_bell_ladder` | 1164 | 1.58 x 2.18 x 7.74 | bell |
| `handcart` | 1616 | 0.99 x 2.35 x 0.83 | 2 wheels |
| `ice_chest` | 172 | 1.24 x 0.67 x 0.90 | 2 lids |
| `notice_board` | 340 | 2.10 x 0.84 x 2.06 | - |
| `pickup_small` | 3678 | 1.71 x 3.30 x 1.71 | 2 doors, tailgate, 4 wheels |
| `post_box_round` | 632 | 0.47 x 0.46 x 1.33 | door |
| `road_mirror` | 532 | 0.64 x 0.36 x 2.64 | - |
| `shop_counter` | 600 | 1.84 x 0.64 x 1.08 | - |
| `shop_shelf_full` | 1248 | 1.83 x 0.43 x 1.95 | - |
| `street_lamp_pole` | 454 | 0.42 x 1.00 x 4.33 | - |
| `sweets_jars` | 1540 | 0.74 x 0.42 x 0.40 | - |
| `utility_pole` | 942 | 0.49 x 1.40 x 7.00 | - |
| `utility_pole_transformer` | 1566 | 0.92 x 1.40 x 7.00 | - |
| `village_bus` | 6802 | 2.51 x 6.68 x 3.09 | door, 4 wheels |

### Festival and Dolls (15)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `banner_tall` | 650 | 0.91 x 0.43 x 4.69 |
| `doll_attendant` | 700 | 0.18 x 0.20 x 0.21 |
| `doll_emperor` | 680 | 0.23 x 0.20 x 0.29 |
| `doll_empress` | 768 | 0.23 x 0.20 x 0.25 |
| `doll_on_well` | 632 | 0.18 x 0.18 x 0.21 |
| `doll_stand_steps` | 1322 | 1.54 x 1.36 x 1.38 |
| `festival_drum_stand` | 1616 | 0.98 x 0.94 x 1.40 |
| `festival_shrine_portable` | 2880 | 1.54 x 2.64 x 2.22 |
| `lantern_box_standing` | 280 | 0.46 x 0.46 x 1.72 |
| `lantern_long_white` | 370 | 0.35 x 0.35 x 0.89 |
| `lantern_string_4m` | 1666 | 4.00 x 0.29 x 0.62 |
| `mask_fox` | 278 | 0.20 x 0.09 x 0.22 |
| `mask_old_man` | 278 | 0.18 x 0.07 x 0.22 |
| `mask_round_face` | 278 | 0.20 x 0.06 x 0.22 |
| `stall_festival` | 1800 | 2.40 x 1.73 x 2.44 |

### Yard and Field (21)

| Model | Tris | Size W x D x H (m) | Moving parts |
| --- | ---: | --- | --- |
| `basket_back` | 572 | 0.43 x 0.44 x 0.53 | - |
| `hoe` | 60 | 1.25 x 0.33 x 0.14 | - |
| `jizo_stick_windmill` | 212 | 0.15 x 0.08 x 0.52 | wheel |
| `mortar_and_mallet` | 296 | 0.55 x 0.88 x 0.69 | - |
| `pump_hut` | 1058 | 2.10 x 1.76 x 2.10 | door, handle |
| `rake_bamboo` | 434 | 1.47 x 0.53 x 0.07 | - |
| `rice_drying_rack_2m` | 1884 | 2.09 x 0.88 x 1.51 | - |
| `rice_sheaf` | 262 | 0.83 x 0.83 x 0.78 | - |
| `sack_rice_straw` | 664 | 0.73 x 0.43 x 0.44 | - |
| `sandals_twelve_row` | 1728 | 2.73 x 0.27 x 0.05 | - |
| `scarecrow_a` | 760 | 1.46 x 0.46 x 1.91 | - |
| `scarecrow_b` | 622 | 1.34 x 0.20 x 1.81 | - |
| `straw_hat` | 270 | 0.46 x 0.46 x 0.14 | - |
| `straw_raincoat` | 878 | 0.74 x 0.11 x 1.06 | - |
| `straw_sandals` | 328 | 0.22 x 0.28 x 0.05 | - |
| `straw_sandals_child` | 192 | 0.15 x 0.18 x 0.03 | - |
| `thresher_foot` | 1600 | 1.03 x 0.92 x 0.80 | drum, treadle |
| `umbrella_oiled` | 508 | 0.11 x 0.11 x 0.98 | - |
| `umbrella_oiled_open` | 498 | 1.09 x 0.75 x 0.97 | - |
| `well_hand_crank` | 1784 | 2.31 x 1.43 x 2.60 | windlass |
| `wooden_clogs` | 208 | 0.31 x 0.27 x 0.10 | - |

### Plants (11)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `bamboo_clump` | 4156 | 3.77 x 4.26 x 7.13 |
| `bamboo_tall` | 628 | 2.98 x 2.66 x 6.78 |
| `fern_clump` | 54 | 0.88 x 1.05 x 0.39 |
| `grass_tuft` | 10 | 0.51 x 0.49 x 0.55 |
| `moss_patch` | 256 | 0.88 x 0.68 x 0.05 |
| `moss_patch_b` | 256 | 0.59 x 1.14 x 0.04 |
| `spider_lilies` | 16 | 0.82 x 0.75 x 0.47 |
| `tree_cedar` | 594 | 5.52 x 6.55 x 10.98 |
| `tree_persimmon` | 672 | 5.06 x 4.76 x 4.59 |
| `tree_pine_garden` | 724 | 2.58 x 1.70 x 2.63 |
| `weeds_tall` | 12 | 0.71 x 0.53 x 0.52 |

### Lamps and Signs (15)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `decal_moss_streak` | 2 | 1.40 x 0.00 x 0.90 |
| `decal_soot` | 2 | 1.00 x 0.00 x 1.40 |
| `decal_water_stain` | 2 | 1.60 x 0.00 x 1.40 |
| `lamp_bulb_bare` | 210 | 0.10 x 0.10 x 0.59 |
| `lamp_ceiling_shade` | 370 | 0.36 x 0.36 x 0.60 |
| `lamp_paper_stand` | 380 | 0.32 x 0.32 x 0.83 |
| `lantern_paper` | 370 | 0.32 x 0.32 x 0.73 |
| `notice_paper_a` | 140 | 0.26 x 0.01 x 0.52 |
| `poster_festival` | 140 | 0.48 x 0.03 x 0.96 |
| `seal_strips` | 48 | 0.47 x 0.01 x 0.65 |
| `sign_bath` | 92 | 1.20 x 0.07 x 0.60 |
| `sign_bus_name` | 140 | 0.60 x 0.03 x 0.60 |
| `sign_fire_water` | 128 | 0.56 x 0.20 x 2.38 |
| `sign_school` | 92 | 0.36 x 0.05 x 1.44 |
| `sign_shop` | 92 | 2.06 x 0.21 x 0.54 |

### Far View (1)

| Model | Tris | Size W x D x H (m) |
| --- | ---: | --- |
| `sky_evening_ridges` | 288 | 220.00 x 220.00 x 188.00 |

## Licence

Commercial and personal use, no attribution needed. No resale or redistribution of the raw files. See `LICENSE.txt`.
