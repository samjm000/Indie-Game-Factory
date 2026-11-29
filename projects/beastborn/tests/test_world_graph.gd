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
	var WorldData: GDScript = load("res://scripts/maps/world_campaign_data.gd")
	var WalkMapScript: GDScript = load("res://scripts/world/walk_map.gd")
	var EnemyCat: GDScript = load("res://scripts/data/enemy_catalog.gd")
	var BackdropScript: GDScript = load("res://scripts/castle_backdrop.gd")
	check(WorldData != null and WalkMapScript != null and EnemyCat != null and BackdropScript != null, "WorldCampaignData, WalkMap, EnemyCatalog, and CastleBackdrop load cleanly")
	if WorldData == null or WalkMapScript == null or EnemyCat == null or BackdropScript == null:
		quit(1)
		return

	var rooms: Dictionary = WorldData.get_all_rooms()
	check(rooms.size() >= 14, "full multi-act campaign rooms registered (%d rooms)" % rooms.size())

	var all_doors_valid := true
	var all_spawns_valid := true
	var all_walkmaps_valid := true
	var all_art_exists := true
	var dirs_seen: Dictionary = {}
	var acts_seen: Dictionary = {}
	var bosses_seen: Dictionary = {}

	for rid: Variant in rooms.keys():
		var r: Dictionary = rooms[rid]
		acts_seen[int(r["act"])] = true
		var art_path: String = String(r.get("art_path", ""))
		if art_path.is_empty() or not ResourceLoader.exists(art_path):
			printerr("Missing art in ", rid, ": ", art_path)
			all_art_exists = false

		var wm: RefCounted = WalkMapScript.new()
		var obs: Array[Rect2] = []
		for o: Variant in r.get("obstacles", []):
			if o is Rect2:
				obs.append(o as Rect2)
		wm.configure(r["walk_polygon"], obs)
		var def_spawn: Vector2 = r["default_spawn"]
		if not wm.is_point_walkable(def_spawn):
			printerr("Default spawn outside WalkMap in ", rid, ": ", def_spawn)
			all_walkmaps_valid = false

		var doors: Array = r.get("doors", [])
		for d: Variant in doors:
			var dd: Dictionary = d
			dirs_seen[String(dd["direction"])] = true
			var target: String = String(dd["target_room"])
			if not rooms.has(target):
				printerr("Broken door target in ", rid, " -> ", target)
				all_doors_valid = false

		for s: Variant in r.get("enemies", []):
			var sd: Dictionary = s
			if not EnemyCat.has_archetype(String(sd["type"])):
				printerr("Invalid enemy archetype in ", rid, ": ", sd["type"])
				all_spawns_valid = false

		var boss: Dictionary = r.get("boss", {})
		if not boss.is_empty():
			var bid: String = String(boss["id"])
			bosses_seen[bid] = true
			if not EnemyCat.has_archetype(bid):
				printerr("Invalid boss archetype in ", rid, ": ", bid)
				all_spawns_valid = false

	check(all_art_exists, "every room references an existing imported painted background")
	check(all_doors_valid, "every single door points to a valid target room")
	check(all_spawns_valid, "every enemy and boss spawn references a valid EnemyCatalog archetype")
	check(all_walkmaps_valid, "every room default_spawn lies inside its WalkMap polygon")
	check(dirs_seen.has("up") and dirs_seen.has("down") and dirs_seen.has("left") and dirs_seen.has("right"), "all 4 door directions (up/down/left/right) used across campaign")
	check(acts_seen.size() == 4, "all 4 campaign Acts are present")
	check(bosses_seen.size() == 5, "all 5 campaign bosses placed across Acts 1-4")

	# BFS reachability from START_ROOM_ID to all rooms including act4_shakan_throne
	var start_id: String = WorldData.START_ROOM_ID
	var visited: Dictionary = {start_id: true}
	var queue: Array[String] = [start_id]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		var r: Dictionary = rooms[cur]
		for d: Variant in r.get("doors", []):
			var nxt: String = String((d as Dictionary)["target_room"])
			if not visited.has(nxt):
				visited[nxt] = true
				queue.append(nxt)

	check(visited.size() == rooms.size(), "BFS reaches all %d rooms from %s" % [rooms.size(), start_id])
	check(visited.has("act4_shakan_throne"), "playable path reaches The Shakan's Throne")

	# Quick CastleBackdrop smoke across 4 Acts
	var bd: Node2D = BackdropScript.new()
	root.add_child(bd)
	for test_rid: String in ["act1_corridor", "act2_village_square", "act3_sunken_crypt", "act4_shakan_throne"]:
		bd.set_room(test_rid)
	check(bd._room_id == "act4_shakan_throne", "CastleBackdrop switches across Acts 1-4 cleanly")
	bd.queue_free()

	if failed == 0:
		print("WORLD GRAPH TEST PASSED")
	quit(1 if failed > 0 else 0)
