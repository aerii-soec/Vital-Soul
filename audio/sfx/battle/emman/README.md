# Emman attack effects

Original synthesized electronic sound effects, authored for Vital Soul. These contain no sampled songs or external recordings. Each file is a short, non-looping, 22,050 Hz mono PCM WAV with faded edges. All eight source files total approximately 120 KB.

| File | Cue |
| --- | --- |
| `emman_bass_drop.wav` | Kick/sub-bass impact when a Bass Drop activates |
| `emman_waveform.wav` | Synth sweep when a Waveform starts moving; includes the delayed second wave |
| `emman_spotlight.wav` | Metallic hi-hat when a targeted Spotlight activates |
| `emman_tentacle_mix.wav` | Vinyl-style scratch for moving tentacles and targeted slams |
| `emman_eight_track_grid.wav` | Snare/clap when a grid beat activates |
| `emman_warning.wav` | Soft rising cue at the start of an attack component |
| `emman_finale_start.wav` | Scratch buildup and kick for the finale opening |
| `emman_finale_finish.wav` | Turntable brake when the finale finishes with surviving players |

Assignments are in `res://audio/audio_library.tres`, under **Emman / DJ Attack Effects**. Replace those streams with custom effects there; no filename lookup is used. Battle music assignments remain on the enemy definition.

`res://scripts/audio/emman_attack_audio.gd` reads the existing replicated attack parameters and elapsed clock. Reliable state refreshes do not repeat cues; late joining or returning from background skips old beats. Overlapping final components share a bounded four-voice SFX pool, separate from UI/dialogue effects. Volume follows the existing SFX setting, with quiet per-cue gains to leave room for music.

This is local audio presentation only. It sends no network messages and changes no attack timing, damage, or gameplay state. Leaving a battle or backgrounding the app stops attack voices. No audio is synthesized during gameplay.

## Beat screen shake

The same timed impact cues drive `BattleScreenShake` in `scenes/battle/battle.tscn`. Bass Drop and Eight Track Grid give the strongest kicks, Tentacle Mix a medium shake, and Waveform/Spotlight subtle pulses. Finale impacts are slightly stronger. Warnings and finale buildup do not shake.

Offsets move the enemy, arena drawing, and Souls together while keeping command buttons, the touch joystick, and all logical gameplay coordinates fixed. Shakes fade within 0.10–0.18 seconds and use whole internal pixels. Overlapping beats refresh one envelope capped at four pixels per axis rather than adding strength without limit. Phase changes, pause, focus loss, and scene teardown reset the offset.

Tune the **Strength Multiplier** and **Max Offset Pixels** on the Battle scene's **BattleScreenShake** node; set either to zero to disable it. Per-pattern strengths/durations are in `BEAT_SHAKES` in `scripts/audio/emman_attack_audio.gd`. Beat shakes continue when SFX volume is muted.
