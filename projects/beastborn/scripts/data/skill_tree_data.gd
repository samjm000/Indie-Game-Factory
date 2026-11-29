class_name SkillTreeData
extends RefCounted

const SKILLS: Array[Dictionary] = [
	{
		"id": "brutal_might",
		"name": "Brutal Might",
		"branch": "Warrior",
		"cost": 1,
		"requires": "",
		"description": "+8 melee attack damage."
	},
	{
		"id": "iron_vitality",
		"name": "Iron Vitality",
		"branch": "Warrior",
		"cost": 1,
		"requires": "",
		"description": "+35 Max HP."
	},
	{
		"id": "stone_skin",
		"name": "Stone Skin",
		"branch": "Warrior",
		"cost": 1,
		"requires": "iron_vitality",
		"description": "+4 armor defense."
	},
	{
		"id": "beast_awakening",
		"name": "Beast Awakening",
		"branch": "Beastborne",
		"cost": 1,
		"requires": "",
		"description": "Unlocks Altered Beast Transformation [L] using 3 Magic Orbs."
	},
	{
		"id": "feral_fury",
		"name": "Feral Fury",
		"branch": "Beastborne",
		"cost": 1,
		"requires": "beast_awakening",
		"description": "Extends Beast Form duration and boosts claw lunge."
	},
	{
		"id": "arcane_wave",
		"name": "Arcane Wave",
		"branch": "Arcane",
		"cost": 1,
		"requires": "",
		"description": "Unlocks Arcane Blade Wave [Q] costing 1 Magic Orb."
	}
]

static func get_skill(skill_id: String) -> Dictionary:
	for skill in SKILLS:
		if skill["id"] == skill_id:
			return skill
	return {}

static func can_unlock(skill_id: String, unlocked: Array[String], skill_points: int) -> bool:
	var skill: Dictionary = get_skill(skill_id)
	
	if skill.is_empty():
		return false
	
	if skill["id"] in unlocked:
		return false
	
	if skill_points < skill["cost"]:
		return false
	
	var requirement: String = skill["requires"]
	if requirement != "" and not requirement in unlocked:
		return false
		
	return true

static func get_all_skills() -> Array[Dictionary]:
	return SKILLS
