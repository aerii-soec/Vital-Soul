# Boss escape-opening policy

Only mandatory authored escape corridors receive a Soul-clearance safeguard. A narrow space between bullets is not automatically an escape route: players may dodge around the group instead. Attack speed, cadence, counts, ordinary projectile spacing, damage and player debug stats are unchanged.

The shared timeline clips corridor-boundary rectangles after authored width/height overrides and difficulty geometry scaling. This keeps the authored opening from being consumed by enlarged walls. Its minimum clear width is the current Soul diameter plus four pixels (currently 16 pixels); larger authored openings remain larger. Warning and damaging geometry use the same clipped records on host and clients.

Covered mandatory corridors:

- Wilson and any other user of scanline: both scan orientations.
- Emman: waveform's split wall and eight-track grid's authored safe lane.
- Janella: unsimplified Still Point's full-height refuge.
- Jhanell: Gather/Separate central corridor and each peer's Separate Paths lane.
- James: Memory Maze already clamps its full-height passage against the Soul hurtbox; that safeguard is retained.
- Yhuan: existing 28-pixel minimum string-grid/ending corridor already exceeds Soul diameter and string thickness; retained.

Leynard's ordinary projectiles, Rjay's phase barriers and resonance behavior, Stanly's sparse sweeps/fans, Renz's rushes, Lance's thrusts/spirals, Yael's dream/portal patterns, and Jherome's tight volleys are not blanket-widened. Gapped rings retain authored angular openings; there is no global widening of rings or every bullet pair. Existing designated safe routes remain in their data.

This is an authored-corridor safeguard, not a search for a safe path through every simultaneous hazard combination. Independent aimed attacks can still threaten a corridor; players must react. Static script/resource validation cannot establish all combined-wave or mobile escape paths. No automated gameplay tests, multiplayer sessions, builds or benchmarks were run.

James final overlap correction: False Memory receives the exact finalized route speed, seed and clock offset of overlapping Memory Maze segments. A False Memory zone touching a 14-pixel-radius refuge at the corridor center (y56) is erased for that sample and fades to a harmless decoy visually. This only affects False Memory while a maze segment is present, including the all-five climax. Other False Memory attacks, maze speed, final duration and other overlapping hazards are unchanged. Host and renderer share the same route sampler; no global immunity or per-frame RPC was added. Static validation only.

James final attack: False Memory is now fully suppressed (warnings and damage) for every overlapping Memory Maze segment. This replaces the earlier corridor-only erasure; ordinary False Memory remains unchanged.

James final tuning: Fox Pack and Vanishing Act retain their harmless decoys after anchor breaks, including the formerly all-real ending. Each False Memory component has three waves at 1.35-second intervals with an adjacent-lane-and-back zigzag refuge. Maze suppression remains active. Normal attacks are unchanged.
