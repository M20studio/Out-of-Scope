extends SceneTree
## Build-time SceneTree generator for res://main.tscn (follows godot-gdscript.md rules).


func _initialize() -> void:
	var root := Node3D.new()
	root.name = "Main"
	root.set_script(load("res://scripts/main.gd"))

	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnv"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.38, 0.62, 0.90)
	sky_mat.sky_horizon_color = Color(0.76, 0.85, 0.94)
	sky_mat.ground_bottom_color = Color(0.24, 0.36, 0.25)
	sky_mat.ground_horizon_color = Color(0.55, 0.66, 0.56)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env_node.environment = env
	root.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	root.add_child(sun)

	var menu_sniper := Node3D.new()
	menu_sniper.name = "MenuSniper"
	menu_sniper.set_script(load("res://scripts/menu_sniper.gd"))
	root.add_child(menu_sniper)

	var mansion := Node3D.new()
	mansion.name = "MansionWorld"
	mansion.set_script(load("res://scripts/mansion_builder.gd"))
	root.add_child(mansion)

	var crowd := Node3D.new()
	crowd.name = "Crowd"
	crowd.set_script(load("res://scripts/crowd.gd"))
	root.add_child(crowd)

	var sniper_rig := Node3D.new()
	sniper_rig.name = "SniperRig"
	sniper_rig.set_script(load("res://scripts/sniper_rig.gd"))
	root.add_child(sniper_rig)

	var event_dir := Node.new()
	event_dir.name = "EventDirector"
	event_dir.set_script(load("res://scripts/event_director.gd"))
	root.add_child(event_dir)

	var hud := CanvasLayer.new()
	hud.name = "Hud"
	hud.set_script(load("res://scripts/hud.gd"))
	root.add_child(hud)

	_set_owner_recursive(root, root)
	var expected: int = _count_nodes(root)
	var packed := PackedScene.new()
	if packed.pack(root) != OK:
		push_error("Failed to pack main.tscn")
		quit(1)
		return
	var test_inst: Node = packed.instantiate()
	var got: int = _count_nodes(test_inst)
	test_inst.free()
	if got < expected:
		push_error("Nodes dropped during pack: %d < %d" % [got, expected])
		quit(1)
		return
	var err: Error = ResourceSaver.save(packed, "res://main.tscn")
	if err != OK:
		push_error("Failed to save main.tscn: %d" % err)
		quit(1)
		return
	print("Built res://main.tscn with %d nodes." % got)
	root.free()
	quit(0)


func _set_owner_recursive(node: Node, owner_root: Node) -> void:
	for child in node.get_children():
		child.owner = owner_root
		if child.scene_file_path == "":
			_set_owner_recursive(child, owner_root)


func _count_nodes(node: Node) -> int:
	var c: int = 1
	for child in node.get_children():
		c += _count_nodes(child)
	return c
