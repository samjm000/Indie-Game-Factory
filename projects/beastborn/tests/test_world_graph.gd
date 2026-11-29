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
	var world: GDScript = load("res://scripts/maps/world_campaign_data.gd")
	var walk_script: GDScript = load("res://scripts/world/walk_map.gd")
	var enemy_cat: GDScript = load("res://scripts/data/enemy_catalog.gd")
	check(world != null and walk_script != null and enemy_cat != null, "world_campaign_data, walk_map, and enemy_catalog load")
	if world == null or walk_script == null:
		quit(1)
		return

	var rooms: Dictionary = world.get_all_rooms()
	check(rooms.size() == 16, "all 16 rooms across 4 Acts defined (got %d)" % rooms.size())

	var seen_dirs: Dictionary = {}
	var bosses_found: Array[String] = []
	var shops_found: int = 0
	var all_doors_valid: bool = true
	var all_spawns_inside: bool = true
	var all_art_exists: bool = true
	var all_enemies_valid: bool = true

	for rid: Variant in rooms.keys():
		var room: Dictionary = rooms[rid]
		var wm: RefCounted = walk_script.new()
		wm.configure(room["walk_polygon"])
		var spawn: Vector2 = room["default_spawn"]
		if not wm.is_point_walkable(spawn):
			all_spawns_inside = false
			printerr("  default_spawn outside walk_polygon in ", rid)

		var art_path: String = String(room["art_path"])
		if not FileAccess.file_exists(art_path):
			all_art_exists = false
			printerr("  missing art file: ", art_path)

		var doors: Array = room["doors"]
		for d_var: Variant in doors:
			var d: Dictionary = d_var
			seen_dirs[String(d["direction"])] = true
			var target: String = String(d["target_room"])
			if not rooms.has(target):
				all_doors_valid = false
				printerr("  broken door target ", target, " in ", rid)

		var enemies: Array = room["enemies"]
		for e_var: Variant in enemies:
			var e: Dictionary = e_var
			if not enemy_cat.has_archetype(String(e["type"])):
				all_enemies_valid = false
				printerr("  unknown enemy type ", e["type"], " in ", rid)

		var boss: Dictionary = room["boss"]
		if not boss.is_empty():
			var bid: String = String(boss["id"])
			bosses_found.append(bid)
			if not enemy_cat.has_archetype(bid):
				all_enemies_valid = false

		var npcs: Array = room["npcs"]
		for n_var: Variant in npcs:
			var n: Dictionary = n_var
			var role: String = String(n["role"])
			if role == "blacksmith" or role == "alchemist":
				shops_found += 1

	check(all_doors_valid, "every door target room exists")
	check(all_spawns_inside, "every room default_spawn lies inside its WalkMap polygon")
	check(all_art_exists, "every room references an existing painted art file")
	check(all_enemies_valid, "every enemy and boss exists in EnemyCatalog")
	check(seen_dirs.has("up") and seen_dirs.has("down") and seen_dirs.has("left") and seen_dirs.has("right"), "all 4 door directions (up/down/left/right) exist in campaign")
	check(bosses_found.size() == 5, "all 5 campaign bosses placed across Acts 1-4")
	check(shops_found >= 2, "Blacksmith and Alchemist shops placed")

	# BFS reachability from START_ROOM_ID to act4_shakan_throne
	var visited: Dictionary = {}
	var queue: Array[String] = [world.START_ROOM_ID]
	visited[world.START_ROOM_ID] = true
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		var r: Dictionary = rooms[cur]
		for d_var: Variant in r["doors"]:
			var nxt: String = String(d_var["target_room"])
			if not visited.has(nxt):
				visited[nxt] = true
				queue.append(nxt)
	check(visited.size() == 16 and visited.has("act4_shakan_throne"), "all 16 rooms including Shakan's Throne are reachable from Act 1 start")

	if failed == 0:
		print("WORLD GRAPH TEST PASSED")
	quit(1 if failed > 0 else 0)
