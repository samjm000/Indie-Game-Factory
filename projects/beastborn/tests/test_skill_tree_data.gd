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
	var st: GDScript = load("res://scripts/data/skill_tree_data.gd")
	check(st != null, "skill_tree_data.gd loads cleanly")
	if st == null:
		quit(1)
		return

	var all_skills: Array[Dictionary] = st.get_all_skills()
	check(all_skills.size() == 6, "all 6 skills defined across Warrior/Beastborne/Arcane")

	var unlocked: Array[String] = []
	check(st.can_unlock("beast_awakening", unlocked, 1), "can unlock root skill beast_awakening with 1 SP")
	check(not st.can_unlock("feral_fury", unlocked, 1), "cannot unlock feral_fury before beast_awakening")
	check(not st.can_unlock("beast_awakening", unlocked, 0), "cannot unlock with 0 SP")

	unlocked.append("beast_awakening")
	check(st.can_unlock("feral_fury", unlocked, 1), "can unlock feral_fury once beast_awakening unlocked")
	check(not st.can_unlock("beast_awakening", unlocked, 2), "cannot re-unlock already owned skill")

	if failed == 0:
		print("SKILL TREE DATA TEST PASSED")
	quit(1 if failed > 0 else 0)
