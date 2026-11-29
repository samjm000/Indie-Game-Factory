class_name Level1Data
extends RefCounted

## Data-driven configuration for Level 1: Escape from the Entrapment Castle.
## Keeps level geometry, encounters, objectives, and future-expansion hooks
## cleanly separated from arena runtime logic.

const LEVEL_ID := "level_1_entrapment_castle"
const LEVEL_TITLE := "Level 1: Escape from the Entrapment Castle"
const CORRIDOR_WIDTH := 2200.0
const CAMERA_HEIGHT := 360.0
const WALKABLE_BOUNDS := Rect2(36.0, 420.0, CORRIDOR_WIDTH - 72.0, 200.0)
const PLAYER_SPAWN := Vector2(160.0, 530.0)

const KEY_POSITION := Vector2(1460.0, 468.0)
const EXIT_GATE_X := 2040.0
const EXIT_GATE_TRIGGER_X := 1965.0

const ENEMY_SPAWNS := [
	{"variant": "undead_guard", "pos": Vector2(880.0, 525.0)},
	{"variant": "bat", "pos": Vector2(1260.0, 480.0)},
	{"variant": "undead_guard", "pos": Vector2(1610.0, 550.0)},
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
