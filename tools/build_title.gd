extends SceneTree
## Builds game/levels/title/title.tscn: background still, slow music, the menus in title mode.
## Run: tools\godot.cmd --headless --path . -s res://tools/build_title.gd

const OUT := "res://game/levels/title/title.tscn"


func _initialize() -> void:
	var root := Node.new()
	root.name = "Title"
	root.set_script(load("res://game/scripts/title_screen.gd"))
	var bg_layer := CanvasLayer.new()
	bg_layer.name = "Background"
	bg_layer.layer = -1
	_own(root, bg_layer)
	var black := ColorRect.new()
	black.name = "Black"
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_own(bg_layer, black)
	var bg := TextureRect.new()
	bg.name = "Still"
	bg.texture = load("res://game/levels/title/title_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.62, 0.62, 0.66)
	_own(bg_layer, bg)
	var music := AudioStreamPlayer.new()
	music.name = "Music"
	var st := (load("res://game/assets/itch/psx_horror_pack/Soundtracks/Ambience/AMBIENCE WHITE NOISE.wav") as AudioStream)
	music.stream = st
	music.volume_db = -26.0
	music.autoplay = true
	_own(root, music)
	var menus := CanvasLayer.new()
	menus.name = "Menus"
	menus.set_script(load("res://addons/jhorror_core/ui/menus.gd"))
	menus.set("ui_font", load("res://game/assets/googlefonts/noto_sans_jp/NotoSansJP-wght.ttf"))
	menus.set("title_font", load("res://game/assets/googlefonts/klee_one/KleeOne-SemiBold.ttf"))
	menus.set("title_key", &"title_game")
	menus.set("extras_title_key", &"menu_dreams")
	var lk: Array[StringName] = [&"menu_characters", &"menu_places"]
	menus.set("title_link_keys", lk)
	menus.set("title_link_scenes", PackedStringArray(["res://game/levels/characters/characters.tscn", "res://game/levels/characters/places.tscn"]))
	_own(root, menus)
	root.set("menus_path", NodePath("Menus"))
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK:
		err = ResourceSaver.save(ps, OUT)
	print("saved ", OUT, " err=", err)
	root.free()
	# reopen to prove it saved
	var again := load(OUT) as PackedScene
	var inst := again.instantiate() if again != null else null
	print("reopened: ", inst != null)
	if inst != null:
		inst.free()
	quit()


func _own(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = parent if parent.owner == null else parent.owner
