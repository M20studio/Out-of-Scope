extends SceneTree
## Captures verification screenshots across Menu, Settings, Mode, Sandbox, Dossier, Tutorial, and Gameplay at 720p & 1080p.


func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	var main_node: Node3D = packed.instantiate()
	root.add_child(main_node)
	call_deferred("_run_capture", main_node)


func _run_capture(main_node: Node3D) -> void:
	var hud: CanvasLayer = main_node.get_node("Hud")
	var gs: Node = root.get_node("GameState")

	# 1. Главное меню (1280x720)
	await create_timer(0.35).timeout
	_save_shot("res://screenshots/01_menu_sniper.png")

	# 7. Модалка Настройки
	hud.call("_open_settings")
	await create_timer(0.20).timeout
	_save_shot("res://screenshots/07_settings_modal.png")
	hud.call("_close_settings")

	# 2. Выбор режима
	main_node.call("_on_play_clicked")
	await create_timer(0.20).timeout
	_save_shot("res://screenshots/02_mode_select.png")

	# 8. Песочница: медкарта
	main_node.call("_on_mode_selected", 1)
	await create_timer(0.20).timeout
	_save_shot("res://screenshots/08_sandbox_medcard.png")

	# 3. Досье на цель (включаем принудительно sweet_blood + tremor + coffee + umbrella для проверки всех фич)
	gs.call("set_trait", "sweet_blood", true)
	gs.call("set_trait", "tremor", true)
	gs.call("set_trait", "coffee", true)
	main_node.call("_on_start_hunt_clicked")
	await create_timer(0.35).timeout
	# Эмулируем наведение на первую примету (hat) чтобы увидеть бегущий красный пунктир на портрете
	hud.set("_hovered_clue_key", "hat")
	hud.set("_portrait_look_norm", Vector2(0.65, -0.35))
	await create_timer(0.20).timeout
	_save_shot("res://screenshots/03_dossier_3d.png")

	# 9. Модалка Обучение (вкладка Сладкая кровь, активируем карточки)
	hud.call("_open_tutorial")
	await create_timer(0.10).timeout
	var tut_tabs: HBoxContainer = hud.get("_tut_tabs_hbox") as HBoxContainer
	if tut_tabs != null:
		for tb: Node in tut_tabs.get_children():
			if tb is Button and (tb as Button).text == "Сладкая кровь":
				(tb as Button).pressed.emit()
				break
	await create_timer(0.15).timeout
	var tut_grid: GridContainer = hud.get("_tut_grid") as GridContainer
	if tut_grid != null:
		for c: Node in tut_grid.get_children():
			c.set("_pinned_play", true)
			c.call("_sync_state")
	await create_timer(0.65).timeout
	_save_shot("res://screenshots/09_tutorial_sweet_blood.png")
	hud.call("_close_tutorial")

	# 10 & 11. Проверка в 1920x1080 (Досье и Меню)
	root.size = Vector2i(1920, 1080)
	await create_timer(0.20).timeout
	_save_shot("res://screenshots/11_dossier_1080p.png")
	main_node.call("_on_back_to_menu_clicked")
	await create_timer(0.25).timeout
	_save_shot("res://screenshots/10_menu_1080p.png")

	# Возвращаем 1280x720 и снимаем геймплей как раньше
	root.size = Vector2i(1280, 720)
	main_node.call("_on_mode_selected", 0)
	main_node.call("_start_new_round")
	await create_timer(0.30).timeout
	var ev_dir: Node = main_node.get_node("EventDirector")
	var rig: Node3D = main_node.get_node("SniperRig")
	ev_dir.call("_start_event", "mosquito", rig)
	ev_dir.call("update_events", 2.2, rig)
	hud.call("show_toast", "НЕ ТОТ! ПАНИЧЕСКАЯ АТАКА! (Тряска усилилась!)")
	main_node.call("_process_playing", 0.02)
	await create_timer(0.15).timeout
	_save_shot("res://screenshots/04_gameplay_mosquito_toast.png")

	ev_dir.call("handle_action_key", rig)
	gs.call("set_trait", "conjunctivitis", true)
	gs.call("set_trait", "dry_eyes", true)
	gs.set("panic", 0.28)
	ev_dir.call("_start_event", "dry_eyes", rig)
	ev_dir.call("update_events", 2.5, rig)
	main_node.call("_process_playing", 0.02)
	await create_timer(0.15).timeout
	_save_shot("res://screenshots/05_gameplay_conjunctivitis_panic.png")

	# 6. Обзор двора особняка (встроенные в mansion.tscn v2 модели)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 14.5, 21.0)
	cam.look_at_from_position(Vector3(0.0, 14.5, 21.0), Vector3(0.0, 1.5, -2.0), Vector3.UP)
	main_node.add_child(cam)
	cam.current = true
	hud.visible = false
	await create_timer(0.20).timeout
	_save_shot("res://screenshots/06_overview_models.png")

	quit(0)


func _save_shot(path: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path: String = ProjectSettings.globalize_path(path)
		img.save_png(abs_path)
		print("Saved screenshot:", abs_path)
