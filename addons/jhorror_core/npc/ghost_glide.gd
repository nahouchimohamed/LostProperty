class_name JHGhostGlide
extends SkeletonModifier3D
## Makes a rigged figure that has no clips move like a ghost: it glides (no steps), leans into its travel,
## sways and floats a little, holds its head tilted, and now and then its head (and body) jerk in a
## sudden twitch. Watches how `facing_node` moves, like JHWalkCycle; standing still it only sways and twitches.
## Put it under the Skeleton3D after any pose modifier (JHBonePose). Angles in degrees, in the figure's own
## space (+X right, +Y up, +Z forward). Bone keys are names or the start of one.
##
## `time_scale` 0 freezes it where it is (a figure that only moves while unseen holds its pose when looked at).

@export var facing_node: NodePath
@export var time_scale: float = 1.0
## Body: how far it leans forward at full speed, the sideways sway, the float (metres, downwards).
@export var lean: float = 9.0
@export var sway: float = 2.5
@export var sway_rate: float = 0.7
@export var bob: float = 0.018
@export var bob_rate: float = 1.1
## The speed (m/s) counted as full speed for the lean.
@export var full_speed: float = 1.2
## Head: its resting tilt (x down, z roll to one side) and a slow drift around it.
@export var head_tilt: Vector3 = Vector3(8.0, 0.0, 13.0)
@export var head_drift: float = 4.0
## Twitch: a jerk every `twitch_every` seconds (random in that range), the head turned by up to
## `twitch_head`, the body by up to `twitch_body`, in for `twitch_in`, held, back over `twitch_out`.
@export var twitch_every: Vector2 = Vector2(2.5, 7.0)
@export var twitch_head: Vector3 = Vector3(18.0, 28.0, 30.0)
@export var twitch_body: float = 4.0
@export var twitch_in: float = 0.05
@export var twitch_hold: Vector2 = Vector2(0.1, 0.35)
@export var twitch_out: float = 0.3
## Arms hang limp and drift a little against the sway (degrees).
@export var arm_drift: float = 3.0
@export var hips: String = "hips"
@export var neck: String = "neck"
@export var head: String = "head"
@export var arm_l: String = "upper_arm.L"
@export var arm_r: String = "upper_arm.R"

var _ids: Dictionary = {}
var _last: Vector3
var _have_last: bool = false
var _amount: float = 0.0  # 0 standing .. 1 full speed
var _t: float = 0.0
var _seed: float = 0.0
var _tw_wait: float = 0.0
var _tw_age: float = -1.0
var _tw_hold: float = 0.2
var _tw_head: Vector3 = Vector3.ZERO
var _tw_body: float = 0.0


func _ready() -> void:
	_seed = randf() * 100.0
	_tw_wait = randf_range(twitch_every.x, twitch_every.y)


func _find(sk: Skeleton3D, key: String) -> int:
	if _ids.has(key):
		return _ids[key]
	var b := sk.find_bone(key)
	if b < 0:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).begins_with(key):
				b = i
				break
	_ids[key] = b
	return b


## Starts a twitch now (scripts can call it on a beat).
func twitch(strength: float = 1.0) -> void:
	_tw_age = 0.0
	_tw_hold = randf_range(twitch_hold.x, twitch_hold.y)
	_tw_head = Vector3(randf_range(-1.0, 1.0) * twitch_head.x, randf_range(-1.0, 1.0) * twitch_head.y,
		randf_range(-1.0, 1.0) * twitch_head.z) * strength
	_tw_body = randf_range(-1.0, 1.0) * twitch_body * strength


func _twitch_amount() -> float:
	if _tw_age < 0.0:
		return 0.0
	if _tw_age < twitch_in:
		return _tw_age / maxf(twitch_in, 0.001)
	if _tw_age < twitch_in + _tw_hold:
		return 1.0
	var o := (_tw_age - twitch_in - _tw_hold) / maxf(twitch_out, 0.001)
	if o >= 1.0:
		_tw_age = -1.0
		return 0.0
	return 1.0 - o * o * (3.0 - 2.0 * o)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var face := get_node_or_null(facing_node) as Node3D
	var fb := face.global_basis.orthonormalized() if face != null else sk.global_basis.orthonormalized()
	var at := face.global_position if face != null else sk.global_position
	var dt := delta * maxf(time_scale, 0.0)
	var moved := 0.0
	if _have_last:
		moved = Vector2(at.x - _last.x, at.z - _last.z).length()
		if moved > 1.0:  # placed somewhere new, not a glide
			moved = 0.0
	_last = at
	_have_last = true
	if dt > 0.0:
		var speed := moved / maxf(delta, 0.0001)
		_amount = move_toward(_amount, clampf(speed / maxf(full_speed, 0.01), 0.0, 1.0), dt * 2.5)
		_t += dt
		if _tw_age >= 0.0:
			_tw_age += dt
		else:
			_tw_wait -= dt
			if _tw_wait <= 0.0:
				_tw_wait = randf_range(twitch_every.x, twitch_every.y)
				twitch()
	var tw := _twitch_amount()
	var to_sk := sk.global_basis.orthonormalized().inverse()
	var t := _t + _seed
	# the whole body, turned about the point on the ground under its hips
	var hb := _find(sk, hips)
	if hb >= 0:
		var roll := sin(t * TAU * sway_rate * 0.5) * sway * (0.6 + 0.6 * _amount) + _tw_body * tw
		var pitch := lean * _amount + sin(t * TAU * bob_rate * 0.5 + 1.3) * 1.2
		var r_sk := to_sk * fb * Basis.from_euler(Vector3(deg_to_rad(pitch), 0.0, deg_to_rad(roll))) * fb.inverse() * to_sk.inverse()
		var hp := sk.get_bone_global_pose(hb)
		var scale_y := maxf(sk.global_basis.get_scale().y, 0.0001)
		var up := (to_sk * fb * Vector3.UP).normalized()
		var height := hp.origin.dot(up)
		var pivot := hp.origin - up * height
		var origin := pivot + r_sk * (hp.origin - pivot)
		origin -= up * (0.5 + 0.5 * sin(t * TAU * bob_rate)) * bob / scale_y
		sk.set_bone_global_pose(hb, Transform3D(r_sk * hp.basis, origin))
	# limp arms, drifting against the sway
	var drift := sin(t * TAU * sway_rate * 0.5 + 0.8) * arm_drift
	_turn(sk, fb, to_sk, arm_l, Vector3(drift - 4.0 * _amount, 0.0, -drift * 0.5))
	_turn(sk, fb, to_sk, arm_r, Vector3(-drift - 4.0 * _amount, 0.0, drift * 0.5))
	# the head: tilted, drifting, and the twitch
	var hd := Vector3(head_tilt.x + sin(t * 0.9) * head_drift * 0.5, sin(t * 0.37 + 2.0) * head_drift,
		head_tilt.z + sin(t * 0.53 + 0.4) * head_drift) + _tw_head * tw
	_turn(sk, fb, to_sk, neck, hd * 0.4)
	_turn(sk, fb, to_sk, head, hd * 0.6)


## Turns a bone by Euler angles (degrees) in the figure's space, around its own joint.
func _turn(sk: Skeleton3D, fb: Basis, to_sk: Basis, key: String, e: Vector3) -> void:
	var b := _find(sk, key)
	if b < 0 or e.is_zero_approx():
		return
	var rot := Basis.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z)))
	var r_sk := to_sk * fb * rot * fb.inverse() * to_sk.inverse()
	var pose := sk.get_bone_global_pose(b)
	sk.set_bone_global_pose(b, Transform3D(r_sk * pose.basis, pose.origin))
