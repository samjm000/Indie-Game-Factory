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

func tick(n: int = 2) -> void:
	for _i in n:
		await physics_frame
		await process_frame

func run() -> void:
	var player := Node2D.new()
	player.position = Vector2(400.0, 520.0)
	root.add_child(player)

	var chest_path := "res://scripts/world/treasure_chest.gd"
	if FileAccess.file_exists(chest_path) and FileAccess.get_file_as_string(chest_path).length() > 30:
		var chest_script: GDScript = load(chest_path)
		check(chest_script != null, "treasure_chest.gd loads")
		if chest_script != null:
			var chest: Node2D = chest_script.new()
			root.add_child(chest)
			chest.setup(null, player, Vector2(420.0, 520.0), "c1", "weapon", "steel_broadsword", 1, false)
			var got: Array = []
			chest.opened.connect(func(cid: String, rt: String, rv: String, amt: int) -> void: got.append([cid, rt, rv, amt]))
			await tick(2)
			check(chest.is_player_near, "chest detects nearby player")
			check(chest.try_open() and chest.is_opened and got.size() == 1, "chest opens once and emits reward")
			check(not chest.try_open(), "chest cannot be opened twice")
			chest.queue_free()

	var shrine_path := "res://scripts/world/shrine_checkpoint.gd"
	if FileAccess.file_exists(shrine_path) and FileAccess.get_file_as_string(shrine_path).length() > 30:
		var shrine_script: GDScript = load(shrine_path)
		check(shrine_script != null, "shrine_checkpoint.gd loads")
		if shrine_script != null:
			var shrine: Node2D = shrine_script.new()
			root.add_child(shrine)
			shrine.setup(null, player, Vector2(430.0, 520.0), "s1", "moon_shrine", "Moon Shrine")
			var acts: Array = []
			shrine.activated.connect(func(sid: String, sk: String) -> void: acts.append([sid, sk]))
			await tick(2)
			check(shrine.is_player_near, "shrine detects nearby player")
			shrine.activate()
			check(acts.size() == 1 and String(acts[0][1]) == "moon_shrine", "shrine emits activated signal")
			shrine.queue_free()

	var npc_path := "res://scripts/world/shop_npc.gd"
	if FileAccess.file_exists(npc_path) and FileAccess.get_file_as_string(npc_path).length() > 30:
		var npc_script: GDScript = load(npc_path)
		check(npc_script != null, "shop_npc.gd loads")
		if npc_script != null:
			var npc: Node2D = npc_script.new()
			root.add_child(npc)
			npc.setup(null, player, Vector2(440.0, 520.0), "bram", "blacksmith", "Bram", "Forge")
			var hits: Array = []
			npc.interacted.connect(func(nid: String, role: String, nm: String) -> void: hits.append([nid, role, nm]))
			await tick(2)
			check(npc.is_player_near, "shop NPC detects nearby player")
			npc.trigger_interact()
			check(hits.size() == 1 and String(hits[0][1]) == "blacksmith", "shop NPC emits interacted signal")
			npc.queue_free()

	player.queue_free()
	if failed == 0:
		print("NPCS AND SHRINES TEST PASSED")
	quit(1 if failed > 0 else 0)
