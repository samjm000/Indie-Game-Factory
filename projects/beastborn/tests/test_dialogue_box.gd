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
	var DlgScript: GDScript = load("res://scripts/ui/dialogue_box.gd")
	check(DlgScript != null, "dialogue_box.gd loads cleanly")
	if DlgScript == null:
		quit(1)
		return

	var dlg: CanvasLayer = DlgScript.new()
	root.add_child(dlg)
	var finished_events: Array[bool] = []
	dlg.dialogue_finished.connect(func() -> void: finished_events.append(true))

	check(not dlg.is_open and not dlg.visible, "DialogueBox starts closed and hidden")
	dlg.open_dialogue([
		{"speaker": "Master Kaelen", "text": "Break the warden's chains!"},
		{"speaker": "Master Kaelen", "text": "Seek Aldric at the Moon Shrine."},
	])
	check(dlg.is_open and dlg.visible, "open_dialogue opens and shows box")
	check(dlg.get_current_text().contains("Break the warden"), "displays first dialogue line")
	dlg.advance()
	check(dlg.is_open and dlg.get_current_text().contains("Moon Shrine"), "advance moves to second line")
	dlg.advance()
	check(not dlg.is_open and not dlg.visible and finished_events.size() == 1, "final advance closes and emits dialogue_finished")

	dlg.queue_free()
	if failed == 0:
		print("DIALOGUE BOX TEST PASSED")
	quit(1 if failed > 0 else 0)
