class_name JHLoreStyleSet
extends Resource
## How the lore reader (JHLoreReader) shows each note and recording: the paper it is written on, the hand
## and ink, stains, what is written on the back, and which model a recording plays on. A game keeps one of
## these as data and gives it to its readers. Everything is optional: an entry with no style gets the
## defaults, and a missing paper image just shows plain paper.
##
## papers[kind]: {"size": Vector2 (metres), "rect": Rect2 (writing area, fractions of the page),
##   "rules": Color (ruled lines drawn under the writing, alpha 0 = none), "margin": float (x of a margin line,
##   fraction, 0 = none), "margin_color": Color, "lift": float (how much the page curls, 0..1)}
## fonts[name]: res:// path of a font.
## models[name]: {"scene": res:// path, "size": float (longest side, metres), "rot": Vector3 (degrees),
##   "hide": [names of parts not shown], "move": {part name: Vector3 position},
##   "spin": String (a node in the model turned while it plays), "axis": Vector3, "speed": float (rad/s),
##   "shake": float (metres of buzz while playing)}
## styles[body key]: {"paper", "font", "size" (largest font px), "ink": Color, "tilt" (degrees of the writing),
##   "turn" (degrees the page lies turned), "gap" (extra px between lines), "head" (first line bigger),
##   "grain" (0..1 how unevenly the ink took), "stains": [[name, Vector2 centre, scale, degrees, alpha], ...],
##   "from"/"to" (the page holds only the text from/to these words), "cut": [words not written on the page],
##   "strike": [words crossed out], "aside_from" (from these words on, written in "aside_ink"), "back_from" (text from these words on goes on the back),
##   "back" (text key written on the back), "back_font", "back_ink", "back_size", "back_tilt",
##   "back_at": Vector2 (centre of the back writing, fractions), "secret" (true: the side panel never repeats
##   the back, e.g. a code), "model" (a recording: name in models)}

@export var paper_dir: String = ""
@export var papers: Dictionary = {}
@export var fonts: Dictionary = {}
@export var models: Dictionary = {}
@export var styles: Dictionary = {}
## Used for any note with no style of its own, and for any recording.
@export var default_note: Dictionary = {}
@export var default_tape: Dictionary = {}

var _font_cache: Dictionary = {}


## The full style of one entry: its own fields over the defaults.
func style_for(body_key: StringName, recording: bool) -> Dictionary:
	var s: Dictionary = (default_tape if recording else default_note).duplicate()
	var own: Variant = styles.get(String(body_key), styles.get(body_key, null))
	if own is Dictionary:
		s.merge(own as Dictionary, true)
	return s


func paper(kind: String) -> Dictionary:
	var p: Variant = papers.get(kind, null)
	return p as Dictionary if p is Dictionary else {}


func paper_texture(kind: String, suffix: String = "") -> Texture2D:
	var path := paper_dir.path_join(kind + suffix + ".png")
	return load(path) as Texture2D if paper_dir != "" and ResourceLoader.exists(path) else null


## fonts[name] is a path, or {"path": path, "weight": OpenType wght (variable fonts), "embolden": float}.
func font(name: String) -> Font:
	if _font_cache.has(name):
		return _font_cache[name] as Font
	var v: Variant = fonts.get(name, "")
	var info: Dictionary = v as Dictionary if v is Dictionary else {"path": str(v)}
	var path := str(info.get("path", ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var f := load(path) as Font
	if info.has("weight") or info.has("embolden"):
		var fv := FontVariation.new()
		fv.base_font = f
		if info.has("weight"):
			# keys must be OpenType tags (ints): the name "wght" is silently ignored
			fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): int(info["weight"])}
		fv.variation_embolden = float(info.get("embolden", 0.0))
		f = fv
	_font_cache[name] = f
	return f


func model(name: String) -> Dictionary:
	var m: Variant = models.get(name, null)
	return m as Dictionary if m is Dictionary else {}
