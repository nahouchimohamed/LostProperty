class_name JHEdgeThought
extends Area3D
## Where the level ends without a wall you can see (a road running on into the fog), the player
## character says why they turn back. Repeats, but not more often than `cooldown`.

@export var thought_key: StringName = &""
@export var duration: float = 2.6
@export var cooldown: float = 10.0

var _last: float = -1000.0


func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_enter)


func _on_enter(body: Node) -> void:
	if not body.is_in_group(&"player") or thought_key == &"":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last < cooldown:
		return
	_last = now
	EventBus.thought_requested.emit(thought_key, duration)
