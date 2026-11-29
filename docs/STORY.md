# Beastborne — Story & Vision

## Tone & Influences
- **Dark-fantasy retro action** atmosphere: *Conan the Barbarian* meets *HeroQuest*, *Gauntlet*, *Altered Beast*, and *Werewolves of London* (ZX Spectrum).
- Gritty nocturnal mood: torchlit stone corridors, eternal night, stark silhouettes, punchy arcade combat, and brisk pacing.
- Visuals for now use **100% original procedural placeholders** (no external or copyrighted assets), keeping actor `Shadow` and `Silhouette` nodes cleanly separated so custom art can slot in later.
- **Target Art Direction (Reference Mood):** High-res painted sword-and-sorcery arcade beat-'em-up (Conan meets Capcom D&D / Dragon's Crown / Magicraft):
  - **Lighting & Palette:** Deep twilight violet-magenta night sky with a huge luminous full moon casting cool cobalt-blue stone highlights, contrasted sharply against blazing warm amber-gold torch & brazier firelight and wet cobblestone reflections.
  - **Depth & Framing:** Multi-layer gothic castle spires & viaduct arches in the distance, weathered masonry with crimson wolf/skull banners, arched oak-and-iron dungeon doors, and dark foreground barrels/crates/skulls framing the bottom corners.
  - **Characters & FX:** Bold dark ink outlines, heroic barbarian warrior silhouette (flowing crimson headband/cape, fur-trimmed boots, studded leather belt, gleaming steel broadsword), crisp white-gold slash motion arcs, and spiky comic-style golden-white impact starbursts.
  - **UI:** Ornate gold-framed portrait medallion + crimson health bar, beveled metallic-crimson `BEASTBORNE` title styling, and gold-etched dark crimson menu banners.

## Core Backstory
- The protagonist is a **warrior child** whose family — the magical **Beastbornes** — were destroyed by **the Shakan**.
- **The Shakan** is a vampire-like sorcerer who fights with dark spells, sleight of hand, and small, fast swords. His conquest plunged the land into **eternal night**, overrun with bats and the undead.
- Captured and enslaved, the young warrior is forced to labor by day and fight by night inside the **Entrapment Castle** — until a **drunken master** unlocks his chance at freedom and urges him to flee into the night.

## Current Vertical Slice — Level 1: Escape from the Entrapment Castle
- **Setting:** Dark entrapment castle at night. A crisp start screen leads into a brief narrative beat of being freed by the drunken master, then straight into gameplay.
- **Core Loop:**
  - Move in belt-scrolling depth, jump, attack, and take damage.
  - Defeat or evade 1–2 basic castle enemies (**Undead Castle Guard** and **Night Bat**).
  - Claim the **Gate Key** and reach the **Exit Gate** to break free.
- **Complete Playable Loop:**
  - Start Screen (`TITLE`) -> Drunken Master Intro (`INTRO`) -> Playable Level 1 (`PLAYING`) -> Win (*Escaped the Castle!*) or Lose (*HP hits 0*) -> Instant Restart.

## Future Scope (Deferred — Do Not Build Yet)
Keep code modular and data-driven so these fit cleanly later without premature complexity:
- Recruiting mage/wizard allies (*Gauntlet*-style party hooks).
- Branching paths, multiple castle/overworld stages, and side quests.
- Progression skill tree including **Beast transformation** (*Altered Beast*-style, kept cleanly dormant behind an ability unlock flag during Level 1).
- Returning to confront and defeat **the Shakan**.
