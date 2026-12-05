extends SceneTree
## Captures verification screenshots of Menu, WANTED poster, and Mansion in-scope view.


func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	var main_node: Node3D = packed.instantiate()
	root.add_child(main_node)
	call_deferred("_run_capture", main_node)


func _run_capture(main_node: Node3D) -> void:
	await create_timer(0.3).timeout
	_save_shot("res://screenshots/01_menu_sniper.png")

	main_node.call("_on_mode_selected", 0)
	await create_timer(0.25).timeout
	_save_shot("res://screenshots/02_wanted_poster.png")

	main_node.call("_start_new_round")
	await create_timer(0.45).timeout
	_save_shot("res://screenshots/03_mansion_scope.png")

	quit(0)


func _save_shot(path: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path: String = ProjectSettings.globalize_path(path)
		img.save_png(abs_path)
		print("Saved screenshot:", abs_path)
