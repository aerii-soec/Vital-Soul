# Campaign player stats

| Current chapter | Max HP per player | FIGHT damage per player |
| --- | --- | --- |
| 1 ? First Beat | 25 | 2 |
| 2 ? Connections | 28 | 3 |
| 3 ? Masks | 30 | 4 |
| 4 ? Fractures | 32 | 5 |
| 5 ? Vital | 40 | 8 |

Chapter 1 starts at 25/2. Finishing Chapter 1 unlocks Chapter 2's 28/3, finishing Chapter 2 unlocks 30/4, finishing Chapter 3 unlocks 32/5, and finishing Chapter 4 unlocks 40/8. Chapter 5 stays capped at the final tier. The highest saved chapter-completion flag determines the tier, so revisiting earlier rooms does not reduce stats.

The host derives this from its StoryManager snapshot when a battle starts. `campaign_stats.gd` is the single editable table. Each BattleParticipant gets max_health, fight_damage and stat_chapter, which travel in existing authoritative snapshots. Client local campaign history cannot overwrite them. Save/load and reconnect reuse the existing saved/synchronized completion flags; there is no second XP/level counter or save migration. Stats do not change midway through a battle. Existing battles still start at full health, now at the unlocked maximum; this change does not introduce persistent overworld HP.

FIGHT uses the acting participant's damage, including existing guard mechanics. Bandages heal up to that participant's maximum. Genocide Jherome's temporary final cap still clamps current HP and healing to 8 without changing permanent chapter stats. Pacifist Jherome still blocks FIGHT as designed.

The previous debug values (2500 HP / 222 damage) are retained as optional Controller exports. Open `scenes/battle/battle.tscn`, select Controller, and enable Debug Override Player Stats to use Debug Player Max Health and Debug Player Fight Damage. The override is off by default so the chapter table applies in normal play. The host controls these overrides too; they are not campaign/player-profile stats. Battle movement speed is unchanged.

Static parser/resource validation only. No gameplay tests, multiplayer suites or exports were run.
