extends SceneTree
## Captures 5 verification screenshots across Menu, Mode, 3D Dossier, and active Gameplay events.


func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	var main_node: Node3D = packed.instantiate()
	root.add_child(main_node)
	call_deferred("_run_capture", main_node)


func _run_capture(main_node: Node3D) -> void:
	await create_timer(0.35).timeout
	_save_shot("res://screenshots/01_menu_sniper.png")

	main_node.call("_on_play_clicked")
	await create_timer(0.20).timeout
	_save_shot("res://screenshots/02_mode_select.png")

	main_node.call("_on_mode_selected", 0)
	await create_timer(0.35).timeout
	_save_shot("res://screenshots/03_dossier_3d.png")

	main_node.call("_start_new_round")
	await create_timer(0.30).timeout
	var ev_dir: Node = main_node.get_node("EventDirector")
	var rig: Node3D = main_node.get_node("SniperRig")
	var hud: CanvasLayer = main_node.get_node("Hud")
	ev_dir.call("_start_event", "mosquito", rig)
	ev_dir.call("update_events", 2.2, rig)
	hud.call("show_toast", "НЕ ТОТ! ПАНИЧЕСКАЯ АТАКА! (Тряска усилилась!)")
	main_node.call("_process_playing", 0.02)
	await create_timer(0.15).timeout
	_save_shot("res://screenshots/04_gameplay_mosquito_toast.png")

	ev_dir.call("handle_action_key", rig)
	var gs: Node = root.get_node("GameState")
	gs.call("set_trait", "conjunctivitis", true)
	gs.call("set_trait", "dry_eyes", true)
	gs.set("panic", 0.28)
	ev_dir.call("_start_event", "dry_eyes", rig)
	ev_dir.call("update_events", 2.5, rig)
	main_node.call("_process_playing", 0.02)
	await create_timer(0.15).timeout
	_save_shot("res://screenshots/05_gameplay_conjunctivitis_panic.png")

	quit(0)


func _save_shot(path: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path: String = ProjectSettings.globalize_path(path)
		img.save_png(abs_path)
		print("Saved screenshot:", abs_path)
