# Writing in blood (the five dreams)

Made for this game by `tools/make_blood_writing.py` (procedural drawing in Python: the letters from a font,
thickened and wobbled like a fingertip, dry streaks, dark dried edges, drips with beads, smears, spatter).
The words come from `game/data/text/strings.csv` (both Japanese and English images; the dreams show the
Japanese, the guard booth's glass follows the game's language). Font: Yomogi, SIL Open Font License
(see `game/assets/googlefonts/yomogi/`). No third-party images, no image AI.
`*_data.png`: when each pixel appears as the writing runs (R), wetness (G), soft height (B), used by
`game/shaders/blood_writing.gdshader`. `blood_index.json`: image sizes and the middle of the words.
