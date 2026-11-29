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
	var DoorScript: GDScript = load("res://scripts/castle_door.gd")
	var PropScript: GDScript = load("res://scripts/world/destructible_prop.gd")
	var LootScript: GDScript = load("res://scripts/world/loot_pickup.gd")
	var ChestScript: GDScript = load("res://scripts/world/treasure_chest.gd")
	var NpcScript: GDScript = load("res://scripts/world/world_npc.gd")
	check(DoorScript != null and PropScript != null and LootScript != null and ChestScript != null and NpcScript != null, "all 5 Milestone B scripts load cleanly")
	if DoorScript == null or PropScript == null or LootScript == null or ChestScript == null or NpcScript == null:
		quit(1)
		return

	var host := Node2D.new()
	var fake_player := Node2D.new()
	fake_player.position = Vector2(300.0, 500.0)
	host.add_child(fake_player)
	root.add_child(host)

	# 1. Test CastleDoor directions + key lock + boss lock
	var entered_rooms: Array[String] = []
	var lock_msgs: Array[String] = []

	var up_door: Node2D = DoorScript.new()
	host.add_child(up_door)
	up_door.setup(host, fake_player, "door_up", Vector2(300.0, 480.0), "Enter Shop", "act2_blacksmith", Vector2(300.0, 520.0), "up", "", true)
	up_door.entered.connect(func(_id: String, room: String, _sp: Vector2) -> void: entered_rooms.append(room))
	up_door.trigger_open()
	check(entered_rooms.size() == 1 and entered_rooms[0] == "act2_blacksmith", "UP shop door opens and emits entered signal")
	check(up_door.z_index == -3, "UP door has z_index -3")

	var down_door: Node2D = DoorScript.new()
	host.add_child(down_door)
	down_door.setup(host, fake_player, "door_down", Vector2(300.0, 620.0), "Descend Cellar", "act1_dungeon_pit", Vector2(300.0, 480.0), "down", "warden_key", false)
	down_door.locked_attempted.connect(func(msg: String) -> void: lock_msgs.append(msg))
	down_door.entered.connect(func(_id: String, room: String, _sp: Vector2) -> void: entered_rooms.append(room))
	check(down_door.z_index == 4, "DOWN door renders in foreground (z_index 4)")
	check(down_door.is_locked(), "DOWN door with required_key starts locked")
	down_door.trigger_open()
	check(lock_msgs.size() == 1 and lock_msgs[0].contains("WARDEN KEY"), "locked door emits reason message instead of opening")
	check(entered_rooms.size() == 1, "locked door did not emit entered")

	var right_door: Node2D = DoorScript.new()
	host.add_child(right_door)
	right_door.setup(host, fake_player, "door_right", Vector2(1180.0, 520.0), "To Bridge", "act2_viaduct_bridge", Vector2(120.0, 520.0), "right", "", false)
	right_door.entered.connect(func(_id: String, room: String, _sp: Vector2) -> void: entered_rooms.append(room))
	right_door.is_boss_locked = true
	check(right_door.is_locked(), "boss-locked RIGHT door reports locked")
	right_door.is_boss_locked = false
	right_door.trigger_open()
	check(entered_rooms.size() == 2 and entered_rooms[1] == "act2_viaduct_bridge", "boss-unlocked RIGHT door opens cleanly")

	# 2. Test DestructibleProp barrel breaking & loot signal
	var prop: Node2D = PropScript.new()
	host.add_child(prop)
	var drop_events: Array[Dictionary] = []
	prop.setup("barrel_1", "barrel", Vector2(400.0, 520.0), "apple", 35)
	prop.broken.connect(func(p: Vector2, k: String, v: int) -> void: drop_events.append({"pos": p, "kind": k, "val": v}))
	check(prop.is_in_group("breakables"), "barrel starts in breakables group")
	prop.take_damage(10)
	check(not prop.is_broken and drop_events.is_empty(), "partial damage wobbles barrel without breaking")
	prop.take_damage(20)
	check(prop.is_broken and not prop.is_in_group("breakables"), "lethal damage breaks barrel and removes from breakables")
	check(drop_events.size() == 1 and String(drop_events[0]["kind"]) == "apple" and int(drop_events[0]["val"]) == 35, "broken barrel emits loot kind and value")

	# 3. Test LootPickup collection
	var collected_events: Array[Dictionary] = []
	var loot: Node2D = LootScript.new()
	host.add_child(loot)
	loot.setup(host, fake_player, Vector2(308.0, 500.0), "magic_orb", 1, "", false)
	loot.collected.connect(func(k: String, v: int, i: String) -> void: collected_events.append({"kind": k, "val": v, "id": i}))
	loot._physics_process(0.016)
	check(collected_events.size() == 1 and String(collected_events[0]["kind"]) == "magic_orb", "nearby loot pickup collects and emits signal")

	# 4. Test TreasureChest setup & already_opened
	var chest: Node2D = ChestScript.new()
	host.add_child(chest)
	chest.setup(host, fake_player, "chest_1", Vector2(310.0, 500.0), {"gold": 75, "key": "crypt_key"}, false)
	check(not chest.is_opened, "fresh chest starts closed")
	chest._physics_process(0.016)
	check(chest.is_player_near, "chest detects nearby player")

	# 5. Test WorldNpc setup & proximity
	var npc: Node2D = NpcScript.new()
	host.add_child(npc)
	npc.setup(host, fake_player, {"id": "blacksmith_borin", "name": "Borin", "role": "shop", "prompt": "Blacksmith Forge", "pos": Vector2(315.0, 500.0)})
	npc._physics_process(0.016)
	check(npc.is_player_near and npc.npc_role == "shop", "WorldNpc initializes shop role and detects nearby player")

	host.queue_free()
	if failed == 0:
		print("WORLD INTERACTABLES TEST PASSED")
	quit(1 if failed > 0 else 0)
