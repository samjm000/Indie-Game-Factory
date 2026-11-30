extends SceneTree

var failed := 0

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failed += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var PauseScript: GDScript = load("res://scripts/ui/pause_menu.gd")
	check(PauseScript != null, "pause_menu.gd loads cleanly")
	if PauseScript == null:
		quit(1)
		return

	var pm: CanvasLayer = PauseScript.new()
	root.add_child(pm)
	var events: Array[String] = []
	pm.resume_requested.connect(func() -> void: events.append("resume"))
	pm.save_requested.connect(func() -> void: events.append("save"))
	pm.sound_toggled.connect(func(m: bool) -> void: events.append("sound:" + str(m)))

	check(not pm.is_open and not pm.visible, "PauseMenu starts closed")
	pm.open(false)
	check(pm.is_open and pm.visible, "PauseMenu opens cleanly")
	pm.trigger_save()
	check(events.has("save"), "trigger_save emits save_requested")
	pm.toggle_sound()
	check(pm.sound_muted and events.has("sound:true"), "toggle_sound flips sound_muted and emits sound_toggled")
	pm.close()
	check(not pm.is_open and not pm.visible, "PauseMenu closes cleanly")

	pm.queue_free()
	if failed == 0:
		print("PAUSE MENU TEST PASSED")
	quit(1 if failed > 0 else 0)
