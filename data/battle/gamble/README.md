# Three-slot Gamble data

Edit default.tres in Godot. Weights are six positive integer entries, in stable
HEART / SHIELD / BLADE / SPARK / STAR / SKULL order. Defaults sum to 100:
20 / 18 / 17 / 17 / 10 / 18. No route-dependent odds exist.

symbols contains each base, pair and named triple effect definition. Keep
all six IDs. Optional icons can map these same IDs to Texture2D resources;
missing icons deliberately use readable uppercase text, not emoji. No images
or sound assets are required for startup.

Gamble sound slots are optional null AudioStreams in audio/audio_library.tres.
Assign gamble_spin, gamble_reel_stop, gamble_positive, gamble_negative,
gamble_pair, gamble_triple, gamble_jackpot or gamble_bust as art/audio becomes
available. No forced outcome control exists in release or debug builds.

The host resolves outcomes; spin visuals do not influence RNG. Status caps
are validated. Do not store Gamble state in campaign saves or add currency,
shops, inventory, purchases or consumable slots.
