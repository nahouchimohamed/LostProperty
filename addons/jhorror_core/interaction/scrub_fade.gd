class_name JHScrubFade
extends Node
## Makes dirt, stains or smudges fade away bit by bit while the player scrubs, sweeps or wipes them,
## with a puff of dust on every stroke. Put it next to a SCRUB interactable (set keep_progress on it
## so half-done work stays half done). Targets can be Decals or meshes.

@export var interactable: NodePath
@export var targets: Array[NodePath] = []
## Puff colour; alpha 0 means no dust.
@export var dust_color: Color = Color(0.55, 0.5, 0.42, 0.5)
## Each target also shrinks a little towards this scale as it fades (swept dirt gathers up).
@export var shrink_to: float = 0.55

var _nodes: Array[Node3D] = []
var _base_scale: Array[Vector3] = []
var _done: float = 0.0
var _dust: CPUParticles3D


func _ready() -> void:
	var it := get_node_or_null(interactable) as JHInteractable
	if it == null:
		push_warning("JHScrubFade %s: interactable missing" % get_path())
		return
	for p: NodePath in targets:
		var n := get_node_or_null(p) as Node3D
		if n != null:
			_nodes.append(n)
			_base_scale.append(n.scale)
	it.hold_progress.connect(_on_progress)
	it.pulsed.connect(_puff)
	if dust_color.a > 0.0 and not _nodes.is_empty():
		_dust = CPUParticles3D.new()
		_dust.emitting = false
		_dust.one_shot = true
		_dust.amount = 14
		_dust.lifetime = 0.9
		_dust.explosiveness = 0.9
		_dust.direction = Vector3.UP
		_dust.spread = 70.0
		_dust.initial_velocity_min = 0.25
		_dust.initial_velocity_max = 0.6
		_dust.gravity = Vector3(0, -0.35, 0)
		_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_dust.emission_sphere_radius = 0.25
		_dust.scale_amount_min = 0.5
		_dust.scale_amount_max = 1.2
		var q := QuadMesh.new()
		q.size = Vector2(0.09, 0.09)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		# soft round puffs, not squares
		var soft := GradientTexture2D.new()
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		soft.width = 64
		soft.height = 64
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		soft.gradient = g
		m.albedo_texture = soft
		q.material = m
		_dust.mesh = q
		var fade := Gradient.new()
		fade.set_color(0, dust_color)
		fade.set_color(1, Color(dust_color, 0.0))
		_dust.color_ramp = fade
		_nodes[0].get_parent().add_child.call_deferred(_dust)
		_dust.set_deferred(&"position", _nodes[0].position + Vector3(0, 0.05, 0))


func _on_progress(p: float) -> void:
	_done = maxf(_done, clampf(p, 0.0, 1.0))
	for i in _nodes.size():
		var n := _nodes[i]
		var a := 1.0 - _done
		if n is Decal:
			(n as Decal).modulate.a = a
		elif n is GeometryInstance3D:
			(n as GeometryInstance3D).transparency = 1.0 - a
		n.scale = _base_scale[i] * lerpf(1.0, shrink_to, _done)


func _puff() -> void:
	if _dust != null and _dust.is_inside_tree():
		_dust.restart()
