extends SceneTree
## Полный селфтест проекта:
##   godot --headless --path . --script res://scripts/test/selftest.gd
## Поднимает main.tscn и запускает встроенный набор проверок (включая тесты директора событий).


func _initialize() -> void:
	var scene: PackedScene = load("res://main.tscn") as PackedScene
	if scene == null:
		push_error("selftest: cannot load res://main.tscn")
		quit(1)
		return
	var main_node: Node = scene.instantiate()
	root.add_child(main_node)
	# Отложенно: quit() из селфтеста должен сработать уже после старта главного цикла.
	main_node.call_deferred("run_selftest")
