class_name LPBloodWriting
extends MeshInstance3D
## Writing in blood: one of the tools/make_blood_writing.py images on a quad just off a wall or a pane of glass,
## lit by the scene (game/shaders/blood_writing.gdshader). The builders make these (blood_words in
## tools/build_dream_hospital.gd). `run()` makes it appear as if written now: the letters left to right, then
## the blood running down.

## How long the writing takes to run, letters and drips.
@export var run_seconds: float = 7.0
## Writing that follows the game's language (the booth's glass): the English version. Empty = always as built.
@export var en_mesh: Mesh
@export var en_material: Material

var _ja_mesh: Mesh
var _ja_material: Material
var _tween: Tween


func _ready() -> void:
	_ja_mesh = mesh
	_ja_material = material_override
	_apply_language()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _ja_mesh != null:
		_apply_language()


## Shows the writing and lets it run from nothing.
func run() -> void:
	visible = true
	_set_progress(0.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_progress, 0.0, 1.0, run_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Shows the writing as it is after it has run.
func show_done() -> void:
	visible = true
	if _tween != null:
		_tween.kill()
	_set_progress(1.0)


func _set_progress(p: float) -> void:
	for m: Material in [_ja_material, en_material]:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter(&"progress", p)


func _apply_language() -> void:
	if en_mesh == null:
		return
	var ja := TranslationServer.get_locale().begins_with("ja")
	mesh = _ja_mesh if ja else en_mesh
	material_override = _ja_material if ja else en_material
