extends SceneTree

var failed := 0

class DummyEnemy extends Node2D:
	var hp: int = 100
	var is_dead: bool = false
	func take_damage(amount: int, _kb: float = 0.0) -> bool:
		hp -= amount
		if hp <= 0:
			is_dead = true
		return true

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failed += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func tick(n: int = 4) -> void:
	for _i in n:
		await physics_frame
		await process_frame

func run() -> void:
	var dummy_enemy := DummyEnemy.new()
	dummy_enemy.position = Vector2(560.0, 520.0)
	dummy_enemy.add_to_group("enemies")
	root.add_child(dummy_enemy)

	var proj_path := "res://scripts/combat/projectile.gd"
	if FileAccess.file_exists(proj_path) and FileAccess.get_file_as_string(proj_path).length() > 30:
		var proj_script: GDScript = load(proj_path)
		check(proj_script != null, "projectile.gd loads")
		if proj_script != null:
			var proj: Node2D = proj_script.new()
			root.add_child(proj)
			proj.setup(Vector2(500.0, 488.0), Vector2.RIGHT, "arcane_wave", "player", 28, 600.0)
			var hits: Array = []
			proj.hit_target.connect(func(_t: Node2D, dmg: int, kind: String) -> void: hits.append([dmg, kind]))
			await tick(8)
			check(hits.size() == 1 and dummy_enemy.hp == 72, "player arcane_wave hits enemy for 28 damage")
			if is_instance_valid(proj):
				proj.queue_free()

	var ally_path := "res://scripts/allies/ally_companion.gd"
	if FileAccess.file_exists(ally_path) and FileAccess.get_file_as_string(ally_path).length() > 30:
		var ally_script: GDScript = load(ally_path)
		check(ally_script != null, "ally_companion.gd loads")
		if ally_script != null:
			var p := Node2D.new()
			p.position = Vector2(360.0, 520.0)
			root.add_child(p)
			var ally: Node2D = ally_script.new()
			root.add_child(ally)
			ally.setup(null, p, Vector2(300.0, 510.0))
			var bolts: Array = []
			ally.cast_bolt.connect(func(orig: Vector2, dir: Vector2, dmg: int) -> void: bolts.append([orig, dir, dmg]))
			# Wait enough physics ticks for initial 0.4s cast cooldown (~30 frames at 60Hz)
			await tick(36)
			check(bolts.size() >= 1 and int(bolts[0][2]) > 0, "Mage ally targets living enemy and emits cast_bolt")
			ally.queue_free()
			p.queue_free()

	dummy_enemy.queue_free()
	if failed == 0:
		print("PROJECTILES AND ALLY TEST PASSED")
	quit(1 if failed > 0 else 0)
