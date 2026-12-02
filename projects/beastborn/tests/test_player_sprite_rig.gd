extends SceneTree

## Sprite-frame rig + 4-technique combo. Run:
##   godot --headless --path <project> --script res://tests/test_player_sprite_rig.gd
## (Run without --headless to also save screenshots to reports/.)

const RigScript := preload("res://scripts/player_sprite_rig.gd")
const PlayerScript := preload("res://scripts/player.gd")

# Frame ranges that must contain each move's impact flash.
const IMPACT_FRAMES := {
	"slash_overhead": [7, 11],
	"slash_backhand": [9, 13],
	"thrust": [8, 12],
	"ground_slam": [14, 20],
	"ground_wave": [8, 14],
}

var failed := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failed += 1
		printerr("FAIL: ", label)


func _initialize() -> void:
	call_deferred("run")


func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await process_frame


func _make_dummy(pos: Vector2) -> Node2D:
	var s := GDScript.new()
	s.source_code = "extends Node2D\nvar is_dead := false\nvar is_flying := false\nvar hits := 0\nfunc take_damage(_a, _k = 0.0, _h = false):\n\thits += 1\n\treturn true\n"
	s.reload()
	var n: Node2D = s.new()
	n.position = pos
	n.add_to_group("enemies")
	return n


func run() -> void:
	# ---- frame data --------------------------------------------------------------------------
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/Beastborne/frames/frames.json"))
	var anims: Dictionary = meta["animations"]
	for move: String in ["idle", "walk", "slash_overhead", "slash_backhand", "thrust", "ground_slam", "ground_wave"]:
		check(anims.has(move), "frames.json has '%s'" % move)
		var n := int(anims[move]["frames"])
		var all_present := n > 0
		for i in range(n):
			if not FileAccess.file_exists("res://assets/art/Beastborne/frames/%s/%s_%03d.png" % [move, move, i]):
				all_present = false
		check(all_present, "'%s' has all %d PNG frames on disk" % [move, n])
	check(int(anims["ground_slam"]["frames"]) >= 30, "ground slam is a full multi-frame sequence")

	# ---- combo specs line up with the clips -----------------------------------------------------
	var specs: Array = PlayerScript.COMBO_SPECS
	check(specs.size() == 4, "combo has four techniques")
	check(RigScript.COMBO_MOVES.size() == specs.size(), "one clip per combo step")
	check(String(specs[3]["name"]) == "ground_slam" and int(specs[3]["damage"]) > int(specs[2]["damage"]), "finisher is the floor slam and hits hardest")
	var rig_probe: Node2D = RigScript.new()
	var pairs: Array = []
	for i in range(specs.size()):
		pairs.append([String(specs[i]["name"]), specs[i]])
	pairs.append([String(PlayerScript.HEAVY_SPEC["name"]), PlayerScript.HEAVY_SPEC])
	for pair in pairs:
		var move: String = pair[0]
		var spec: Dictionary = pair[1]
		var last_frame := int(anims[move]["frames"]) - 1
		check(float(spec["active_end"]) <= float(spec["duration"]) and float(spec["active_start"]) < float(spec["active_end"]), "%s hit window sits inside its duration" % move)
		var f: float = rig_probe._sample_timeline(move, float(spec["active_start"]) / float(spec["duration"]))
		var lo: int = IMPACT_FRAMES[move][0]
		var hi: int = IMPACT_FRAMES[move][1]
		check(f >= lo and f <= hi, "%s hit window opens on its impact frame (frame %.1f, want %d-%d)" % [move, f, lo, hi])
		check(rig_probe._sample_timeline(move, 1.0) <= last_frame, "%s timeline ends inside its frames" % move)
	rig_probe.free()

	# ---- real player in the arena --------------------------------------------------------------
	var arena: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	await _wait_frames(6)
	arena.begin_level()
	await _wait_frames(4)
	if arena.dialogue_box != null and arena.dialogue_box.is_open:
		arena.dialogue_box.advance()
	await _wait_frames(4)

	var player: CharacterBody2D = arena.get_node("Actors/Player")
	var rig: Node2D = player.get("rig") as Node2D
	check(rig != null and rig.get_script() == RigScript, "player uses the sprite-frame rig")
	check(rig.has_frames(), "rig loaded its frame textures")
	check(rig.get_node("Sprite").texture != null, "rig shows an idle frame")

	var host: Node2D = arena.get_node("Actors")
	player.global_position = Vector2(600.0, 540.0)
	player.facing = 1.0
	var front := _make_dummy(player.global_position + Vector2(90.0, 6.0))
	var behind := _make_dummy(player.global_position + Vector2(-30.0, 0.0))
	var far := _make_dummy(player.global_position + Vector2(400.0, 0.0))
	for d in [front, behind, far]:
		host.add_child(d)
	# Isolate the test from the arena's real enemies and from live mouse/keyboard input.
	for e in get_nodes_in_group("enemies"):
		if not [front, behind, far].has(e):
			e.queue_free()
	await _wait_frames(2)

	var impacts: Array = []
	player.attack_impact.connect(func(step: int, heavy: bool) -> void: impacts.append([step, heavy]))
	var seen_states: Array = []
	var hit_snapshots: Array = []

	for step in range(4):
		var hits_before: int = front.hits
		player.global_position = Vector2(600.0, 540.0)   # the lunge drifts the hero; reset between techniques
		player.facing = 1.0
		player._mouse_aim_active = false                 # a live mouse move would re-aim the hero
		player.attack_cooldown_timer = 0.0
		check(player.try_attack(), "combo step %d starts" % step)
		check(player.combo_step == step, "combo advances to step %d" % step)
		var guard := 0
		while player.is_attacking and guard < 400:
			if seen_states.is_empty() or seen_states.back() != rig.anim_state:
				seen_states.append(rig.anim_state)
			player._physics_process(1.0 / 60.0)
			guard += 1
		hit_snapshots.append(front.hits - hits_before)
	check(seen_states == ["slash_overhead", "slash_backhand", "thrust", "ground_slam"], "rig played the four techniques in order: %s" % str(seen_states))
	check(impacts.size() == 4 and impacts[3][0] == 3, "impact signal fired once per technique (%d)" % impacts.size())
	check(hit_snapshots == [1, 1, 1, 1], "each technique hits the enemy in front exactly once: %s" % str(hit_snapshots))
	check(behind.hits == 1, "floor slam also catches the enemy behind the hero (%d hit)" % behind.hits)
	check(far.hits == 0, "enemy out of range is never hit")

	# the slam is the 4th hit; the next light attack starts the combo over
	player.attack_cooldown_timer = 0.0
	player.try_attack()
	check(player.combo_step == 0, "combo wraps back to the overhead cleave after the slam")
	while player.is_attacking:
		player._physics_process(1.0 / 60.0)

	# heavy attack = ground wave
	player.heavy_cooldown_timer = 0.0
	var heavy_state: Array = []
	check(player.try_heavy_attack(), "power move starts")
	while player.is_attacking:
		if heavy_state.is_empty() or heavy_state.back() != rig.anim_state:
			heavy_state.append(rig.anim_state)
		player._physics_process(1.0 / 60.0)
	check(heavy_state == ["ground_wave"], "power move plays the ground wave: %s" % str(heavy_state))
	check(impacts.back()[1] == true, "power move reports a heavy impact")

	# idle / walk / hurt / dead use the same frames
	rig.sync_state(0.016, 1.0, 0.0, 0.0, 0.0, false, 0.0, 0.2, 0.0, 0.0, false, false)
	check(rig.anim_state == "idle", "rig idles")
	rig.sync_state(0.016, 1.0, 1.0, 0.0, 0.0, false, 0.0, 0.2, 0.0, 0.0, false, false)
	rig.sync_state(0.2, 1.0, 1.0, 0.0, 0.0, false, 0.0, 0.2, 0.0, 0.0, false, false)
	check(rig.anim_state == "walk", "rig walks when moving")
	rig.sync_state(0.016, -1.0, 0.0, 0.0, 0.0, false, 0.0, 0.2, 0.0, 0.0, true, false)
	check(rig.anim_state == "dead" and rig.scale.x < 0.0, "rig dies and mirrors for a left-facing hero")

	if DisplayServer.get_name() != "headless":
		await _capture_sheet(arena, player, rig)

	arena.queue_free()
	await _wait_frames(2)
	print("---- sprite rig test: ", "FAILED (%d)" % failed if failed > 0 else "PASSED")
	quit(1 if failed > 0 else 0)


# Renders each move at five points of its animation, in place in the arena, into one contact sheet.
func _capture_sheet(arena: Node2D, player: CharacterBody2D, rig: Node2D) -> void:
	player.set_physics_process(false)   # otherwise the player's own tick overwrites the pose being captured
	player.global_position = Vector2(560.0, 560.0)
	player.facing = 1.0
	await create_timer(1.2).timeout     # let hit numbers from the assertions above fade
	var moves := RigScript.COMBO_MOVES.duplicate()
	moves.append(RigScript.HEAVY_MOVE)
	var norms := [0.15, 0.40, 0.55, 0.75, 0.95]
	var cell := Vector2i(520, 340)
	var sheet := Image.create(cell.x * norms.size(), cell.y * moves.size(), false, Image.FORMAT_RGBA8)
	var row := 0
	for move: String in moves:
		var step: int = RigScript.COMBO_MOVES.find(move)
		for col in range(norms.size()):
			rig.trigger_swing(maxi(step, 0), move == RigScript.HEAVY_MOVE)
			rig.sync_state(0.016, 1.0, 0.0, 0.0, 0.0, true, norms[col], 1.0, 0.0, 0.0, false, false)
			await _wait_frames(3)
			var img: Image = root.get_texture().get_image()
			var origin := Vector2i(int(player.global_position.x) - 200, int(player.global_position.y) - 270)
			var crop := Rect2i(origin, cell).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			sheet.blit_rect(img, crop, Vector2i(col * cell.x, row * cell.y) + (crop.position - origin))
		row += 1
	DirAccess.make_dir_recursive_absolute("res://reports")
	sheet.save_png("res://reports/combat-moves-sheet.png")
	print("SAVED SCREENSHOT: res://reports/combat-moves-sheet.png")
