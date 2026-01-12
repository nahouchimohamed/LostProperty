class_name JHZoneTrigger
extends Area3D
## Emits EventBus events "zone_enter:<zone_id>" / "zone_exit:<zone_id>" when the player
## walks in or out, and keeps the flag "in_zone:<zone_id>" while inside.

@export var zone_id: StringName = &""


func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _on_enter(body: Node) -> void:
	if not body.is_in_group(&"player"):
		return
	Story.set_flag(StringName("in_zone:%s" % zone_id), true)
	Story.set_flag(&"current_zone", String(zone_id))
	EventBus.event.emit(StringName("zone_enter:%s" % zone_id), {})


func _on_exit(body: Node) -> void:
	if not body.is_in_group(&"player"):
		return
	Story.clear_flag(StringName("in_zone:%s" % zone_id))
	EventBus.event.emit(StringName("zone_exit:%s" % zone_id), {})
