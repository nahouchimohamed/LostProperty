extends SceneTree
## Creates res://default_bus_layout.tres with the buses the core expects:
## Master, SFX, Ambience, Voice, UI. Run once: godot --headless --path . -s res://tools/make_bus_layout.gd

func _initialize() -> void:
	for bus_name: String in ["SFX", "Ambience", "Voice", "UI"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, &"Master")
	var err := ResourceSaver.save(AudioServer.generate_bus_layout(), "res://default_bus_layout.tres")
	print("bus layout saved: ", error_string(err))
	quit()
