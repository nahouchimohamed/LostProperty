class_name LPDreamHospital
extends LPDreamLevel
## Dream "The tape": the explorer's last night in the abandoned hospital. Three shots for the video (the
## reception, Room 4, the ward); filming Room 4 wakes the thing in the doctor's coat; with the ward on tape
## the back door is the way out. The lines are story beats (StoryDirector); this script handles the steps.

@export var doctor_path: NodePath
## Played when the doctor first appears (a sting from somewhere down the corridor).
@export var wake_sound: AudioStream

var doctor: JHNoiseHunter
var cam: JHCamcorder


func _ready() -> void:
	super._ready()
	doctor = get_node_or_null(doctor_path) as JHNoiseHunter
	cam = player.get_node_or_null("Camcorder") as JHCamcorder
	if doctor != null and not Story.has(&"tape_filmed_room4"):
		doctor.visible = false
		doctor.active = false
	EventBus.event.connect(_on_event)


func dream_ready() -> void:
	hud.show_thought(&"hint_tape_camcorder", 6.0)


func _on_event(id: StringName, _d: Dictionary) -> void:
	match id:
		&"filmed:reception":
			hud.show_objective(&"obj_tape_room4")
		&"filmed:room4":
			_wake_doctor()
			hud.show_objective(&"obj_tape_ward")
		&"filmed:ward":
			hud.show_objective(&"obj_tape_exit")
		&"tape_battery":
			if cam != null:
				cam.add_spare(1)
			hud.show_thought(&"thought_battery", 3.0)
		&"zone_enter:tape_exit":
			if Story.has(&"tape_filmed_ward"):
				end_dream(&"dream_tape_outro")
			else:
				hud.show_thought(&"thought_tape_not_yet", 3.5)


func _wake_doctor() -> void:
	if doctor == null:
		return
	# somewhere down the corridor something gets up
	await get_tree().create_timer(1.2).timeout
	doctor.visible = true
	doctor.active = true
	doctor.hear(player.global_position)
	if wake_sound != null:
		var p := AudioStreamPlayer3D.new()
		p.stream = wake_sound
		p.bus = &"SFX"
		p.unit_size = 8.0
		add_child(p)
		p.global_position = doctor.global_position + Vector3(0, 1.8, 0)
		p.play()
		p.finished.connect(p.queue_free)
	if cam != null and cam.is_raised():
		cam.interference(0.9, 0.7)


func on_retry() -> void:
	# waking from a catch: the camera has a little battery whatever happened
	if cam != null and cam.battery < 0.35:
		cam.add_battery(0.35 - cam.battery)
	for c: Node in get_tree().get_nodes_in_group(&"hide_spot"):
		if c.has_method(&"force_out"):
			c.call(&"force_out")
