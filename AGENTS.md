# Boss sprite and animation resources

The user requires a dedicated, editable SpriteFrames `.tres` file for every new boss, even before they provide sprites.

- Use `art/characters/monsters/<boss_id>/<boss_id>_sprite_frames.tres`. Reuse an existing resource when present.
- Include at least a looping `idle` animation. Leave its frames empty when the user intends to supply art later; retain the current visible placeholder until valid frames are added.
- Wire the resource into the world visual and the enemy definition's battle/friendly SpriteFrames properties. Set the matching animation name explicitly. A visual `.tscn` alone does not satisfy this requirement.
- Explain where to put PNGs and how to edit the SpriteFrames resource in that boss folder's README.
- Preserve user artwork and animation edits. Determine frame dimensions from supplied art rather than assuming a fixed sprite-sheet size.

# Chapter 4 and 5 boss difficulty

- Bosses from Chapters 4-5 must have hard, sustained combat pressure. Avoid long empty waits, one attack at a time, and permanent safe center/corner positions.
- Set each new boss's `campaign_chapter` to 4 or 5. The shared difficulty profiles under `data/battle/difficulty/` supply baseline defaults; explicit attack Parameters must retain precedence.
- Use boss-specific, warned overlapping attacks and meaningful movement pressure. Do not copy Lance's moves into every future boss or rely on higher HP/damage alone.
- Preserve arena resizing safety, host authority, deterministic target locks, mobile-readable escapes and bounded hazard counts. Only displaced Souls need morph grace; do not make every morph a global invulnerability window.
- Keep deliberate player debug-stat edits. Check/report them when assessing difficulty; do not balance around god-mode health or silently reset it.
