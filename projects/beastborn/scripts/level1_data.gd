class_name Level1Data
extends RefCounted

## Data-driven configuration for Level 1: Escape from the Entrapment Castle.
## Supports multi-room dungeon navigation (Main Corridor <-> Warden's Chamber)
## so future branching paths, side chambers, and allies plug in cleanly.

const LEVEL_ID := "level_1_entrapment_castle"
const LEVEL_TITLE := "Level 1: Escape from the Entrapment Castle"
const CORRIDOR_WIDTH := 2200.0
const CHAMBER_WIDTH := 1280.0
const CAMERA_HEIGHT := 360.0
const WALKABLE_BOUNDS := Rect2(36.0, 468.0, CORRIDOR_WIDTH - 72.0, 172.0)
const CHAMBER_WALKABLE_BOUNDS := Rect2(56.0, 468.0, CHAMBER_WIDTH - 112.0, 172.0)
const PLAYER_SPAWN := Vector2(160.0, 545.0)

const START_ROOM_ID := "corridor"
const KEY_ROOM_ID := "warden_chamber"
const KEY_POSITION := Vector2(1026.0, 494.0)
const EXIT_GATE_X := 2040.0
const EXIT_GATE_TRIGGER_X := 1965.0

const ROOMS := {
	"corridor": {
		"title": "ENTRAPMENT CASTLE CORRIDOR",
		"width": CORRIDOR_WIDTH,
		"walkable_bounds": WALKABLE_BOUNDS,
		"has_exit_gate": true,
		"doors": [
			{
				"id": "to_warden_chamber",
				"pos": Vector2(1460.0, 474.0),
				"label": "Enter Warden's Chamber",
				"target_room": "warden_chamber",
				"target_spawn": Vector2(220.0, 505.0),
			},
		],
		"spawns": [
			{"id": "corridor_guard_1", "variant": "undead_guard", "pos": Vector2(880.0, 545.0)},
			{"id": "corridor_bat_1", "variant": "bat", "pos": Vector2(1260.0, 515.0)},
		],
	},
	"warden_chamber": {
		"title": "THE WARDEN'S CHAMBER",
		"width": CHAMBER_WIDTH,
		"walkable_bounds": CHAMBER_WALKABLE_BOUNDS,
		"has_exit_gate": false,
		"doors": [
			{
				"id": "to_corridor",
				"pos": Vector2(220.0, 474.0),
				"label": "Return to Corridor",
				"target_room": "corridor",
				"target_spawn": Vector2(1460.0, 505.0),
			},
		],
		"spawns": [
			{"id": "chamber_warden_1", "variant": "undead_guard", "pos": Vector2(760.0, 550.0)},
			{"id": "chamber_bat_1", "variant": "bat", "pos": Vector2(930.0, 510.0)},
		],
	},
}

# Total enemy count across all Level 1 rooms (used for HUD & victory stats).
const ENEMY_SPAWNS := [
	{"variant": "undead_guard", "pos": Vector2(880.0, 525.0)},
	{"variant": "bat", "pos": Vector2(1260.0, 480.0)},
	{"variant": "undead_guard", "pos": Vector2(760.0, 530.0)},
	{"variant": "bat", "pos": Vector2(930.0, 475.0)},
]

const INTRO_TITLE := "THE ENTRAPMENT CASTLE"
const INTRO_LINES := [
	"The Shakan slew the Beastbornes and plunged the land into eternal night.",
	"Enslaved to toil by day and bleed by night, you await the end—",
	"until a drunken master slips your cell latch and whispers: \"Run, child.\"",
]

# Clean capability & expansion hooks for deferred features (do not activate in Level 1).
const CAPABILITIES := {
	"beast_form_unlocked": false,
	"allies_enabled": false,
	"next_level_id": "",
}
