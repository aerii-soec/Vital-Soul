# Step 17 — Internet Multiplayer Foundation

Implementation is complete as a configurable foundation. A public relay has **not** been deployed or exercised. Internet buttons need a real WSS endpoint before they can create rooms. Local/IP ENet remains available independently. No automated tests or gameplay/network sessions were run.

## Current project inspected

- `autoload/network_manager.gd`: ENet server/client setup, host peer 1, four-player roster, readiness, game/world-loaded barriers, late arrivals, timeouts and clean disconnect.
- `scripts/menus/main_menu.gd`, `scenes/menus/main_menu.tscn`: current IP/port/name preferences and mobile-safe menu.
- `scripts/menus/lobby.gd`, `scenes/menus/lobby.tscn`, `scripts/data/lobby_player.gd`: structured peer/story IDs, slots, host and ready state.
- `scripts/network/network_world.gd`, `network_player_input.gd`, player scenes and transition/battle consumers: bodies/world stay host-owned, input nodes are peer-owned, senders/range/revisions are checked by the host.
- `autoload/save_manager.gd`: host story identity remapping, persistent local profile associations and version-1 campaign snapshots.
- Existing resume credentials: client keeps a host-issued secret in memory, host maps that secret to a campaign story ID, active duplicate identities are rejected. This is not automatic reconnect or host migration.
- Android export already enables Internet permission. Its include filter needed `.cfg` added so the relay configuration reaches exported builds.

## Architecture

```mermaid
flowchart LR
  H[Player host / Godot peer 1] <-->|Outbound WSS| R[Session directory + packet relay]
  R <-->|Outbound WSS| C1[Client]
  R <-->|Outbound WSS| C2[Client]
  R <-->|Outbound WSS| C3[Client]
  H --> G[Authoritative movement, world, story, battles, choices, transitions, saves]
```

Room-code lookup without a reachable transport would leave ordinary ENet hosts behind NAT. The selected first Internet transport routes existing Godot packets through outbound WebSockets. Game hosts open no inbound Internet listener and players need no router forwarding. The public service is reachable through TLS on port 443.

The custom transport implements Godot's GDScript packet hooks through [MultiplayerPeerExtension](https://docs.godotengine.org/en/stable/classes/class_multiplayerpeerextension.html). Existing SceneMultiplayer RPCs, MultiplayerSpawner and MultiplayerSynchronizer continue to use the same game scene paths and authority rules. Packet metadata is read before removal, matching [SceneMultiplayer's packet processing](https://github.com/godotengine/godot/blob/master/modules/multiplayer/scene_multiplayer.cpp).

There are two independent transport entry points:

| Route | Implementation | Connection |
| --- | --- | --- |
| Local / IP | Existing ENetMultiplayerPeer | Host IP + UDP port, existing CLI arguments retained |
| Internet | RelayMultiplayerPeer | Configured WSS service + short room code |

NetworkManager's stored peer now uses the MultiplayerPeer base type. Its one ENet-specific shutdown check is guarded by a type check. No movement, replication configuration, battle rules, hazard generation, ACT logic, story/choice manager or save format was changed.

## Responsibility and trust

The relay owns session membership only: room allocation, code lookup, host socket, assigned transport IDs, capacity, admission, kicks and expiry. It forwards opaque gameplay bytes rather than parsing story or battle models. It stores no campaign saves or accounts.

Host remains peer 1. Connected clients receive fresh IDs from 2 upward, never reused within a live room. Host-issued story IDs and local-profile save association remain separate from these transport IDs. The relay replaces packet sender headers from socket membership; clients cannot choose another player's sender ID, contact another client directly, or kick/change admission. Those controls require the room-owner socket.

The topology is a star. Host knows its connected clients; each client has only host peer 1 as a transport neighbor. The existing host-published roster still contains everyone. SceneMultiplayer.server_relay remains false; the external packet relay does not turn the backend into a Godot gameplay server.

TLS protects transport to the trusted relay operator. This is not end-to-end encryption against that operator. A shared room code is an invitation, not an account login. Existing host-side RPC checks remain the gameplay protection boundary.

## Player flow

1. Main Menu → Multiplayer.
2. Host Game opens an outbound connection and sends a create request.
3. The service allocates a collision-checked five-character code and unique session ID.
4. Only after the welcome response does NetworkManager adopt the peer and open the existing lobby.
5. Lobby displays `Room AB7KQ` and a Copy code button.
6. Another player enters that code and chooses Join Game.
7. The service resolves the active room, reserves one of four places and connects that client's transport to the host.
8. Existing name registration, roster, Ready and host-only Start Game follow.

Names, gamepad focus, safe-area layout and 44–48px mobile controls are retained. Local / IP Multiplayer opens the original development connection fields. Codes are trimmed/uppercased and reject ambiguous/unsupported characters. Pending requests can be cancelled; concurrent requests are prevented. Missing configuration, invalid/full/closed rooms, version mismatch, overload and timeouts produce status messages instead of pretend codes.

## Lifecycle and reconnect

- Four connections maximum, including the host, are enforced both by the relay and existing game roster.
- Unregistered game connections are disconnected after the existing eight-second connection allowance; a reserved slot cannot wait indefinitely for name registration.
- Normal host leave notifies clients through the existing RPC, then closes transport. Relay removes the room and all remaining membership.
- Client departure frees its slot and notifies the host through the normal peer-disconnected path.
- Heartbeats, pending-handshake timeout, idle timeout, hard session lifetime, packet/byte quotas and bounded buffers are implemented. Defaults are documented in the protocol.
- Relay loss closes the session. Host makes a normal campaign save if the existing SaveManager currently allows one; otherwise the last valid autosave remains. Live battles/conversations are not newly serializable.
- Client can manually rejoin the same code while the host remains connected. Its in-memory resume secret is now keyed by relay endpoint **and unique session ID**, so later reuse of a short code cannot accidentally select an old room credential.
- Existing profile-based campaign restoration still supports later sessions/app restarts after the host loads a save. No usernames/slot numbers are used as story identities.
- No automatic reconnect, host migration, persistent room resurrection or hidden continuation after a host disconnect was added.

## Transport limits

WebSocket is reliable/ordered TCP, including game packets originally labeled unreliable or unreliable_ordered. The adapter retains their Godot mode/channel metadata and may discard queued unreliable updates under congestion. Reliable overload terminates the connection rather than silently dropping story/choice/spawn state.

This preserves API compatibility, not UDP performance guarantees. TCP head-of-line blocking and relay distance can affect simultaneous movement and dodge input. Existing smoothing remains unchanged. Real mobile/WAN latency, packet loss and congestion must be evaluated before release. A future UDP/WebRTC/TURN adapter can use the same MultiplayerPeer boundary without replacing gameplay systems; it is not implemented here.

The service is a single in-memory process. Restarting it closes every room; host campaign files remain local. Do not load-balance independent replicas: a code created on one instance would not resolve on another. Add shared session routing only if measured capacity requires it. Default limits are bounds, not a tested capacity or SLA.

## Deployment/configuration

See `backend/README.md` and `backend/deploy/` examples. The backend is a separate GDScript-only Godot project, ignored by the game importer/exporter.

Configure `config/internet_multiplayer.cfg`:

```ini
[internet]
relay_url="wss://relay.your-domain.example/rooms"
protocol_version=1
game_version="vital-soul-arrival-1"
connect_timeout_seconds=20.0
```

The URL is deployment configuration, not a per-player IP field. Release builds require WSS with a trusted certificate. Debug builds allow `ws://127.0.0.1:9080/rooms` or `ws://localhost:9080/rooms` only for local service development. An empty default endpoint intentionally leaves Internet rooms unavailable while preserving local/IP play.

Protocol/game version must match the service. Bump game_version when scene/RPC compatibility changes, and deploy compatible clients/service together. No paid provider/account was assumed or provisioned.

## Files

Created:

- `scripts/network/relay_multiplayer_peer.gd` and Godot-generated `.gd.uid`.
- `config/internet_multiplayer.cfg`.
- `backend/.gdignore`, `backend/.gitignore`.
- `backend/relay/project.godot`, `backend/relay/relay_server.gd`.
- `backend/deploy/nginx.conf.example`, `backend/deploy/vital-soul-relay.service.example`.
- `backend/README.md`.
- `docs/INTERNET_MULTIPLAYER.md`, `docs/INTERNET_MULTIPLAYER_PROTOCOL.md`.

Modified:

- `autoload/network_manager.gd`: optional Internet session operations, transport abstraction, cancellable pending requests, session-scoped resume lookup, registration timeout and clean shared lifecycle.
- `scripts/menus/main_menu.gd`, `scenes/menus/main_menu.tscn`: Multiplayer/room-code page and retained Local/IP page.
- `scripts/menus/lobby.gd`, `scenes/menus/lobby.tscn`: displayed/shareable room code.
- `export_presets.cfg`: package cfg data; exclude backend files. Existing Android Internet permission was already enabled.

Godot editor import also refreshes existing generated `.godot/` caches; user changes were not reverted. No autoload, gameplay authority or save schema was added/replaced.

## Verification boundary and remaining work

Performed: Godot 4.7.2 game editor import/parser inspection and backend `--check-only` parsing; structural review of packet framing, state cleanup, authority, IDs, UI paths and export settings. No automated tests, server startup, game sessions, deployment or Internet connectivity validation were executed.

No manual scene wiring is required. A public domain/server, certificate and relay URL configuration are still required for Internet access. Nginx/systemd examples need operator-specific paths/users and have not been run on a Linux server here.

Before calling a deployed build release-ready, manually verify:

1. ENet localhost/LAN host/join, four-player limit, Ready/Start and clean return to menu.
2. Relay create/code/copy/join with 1–4 players; fifth-player rejection; invalid/full/closed rooms; cancellation and repeated attempts.
3. Same-room reconnect with a fresh transport ID and preserved host-issued story identity; code reuse/new session isolation.
4. World/spawn synchronization, private/shared dialogue, voting, all deterministic battle attacks, room transitions and host save/load.
5. Disconnect during lobby/world loading, battle, vote and transition; host exit, abrupt relay loss and service restart.
6. Two unrelated Internet networks, including cellular/CGNAT, without opening a host router port.
7. Android exported build includes configuration and validates the real TLS certificate; suspend/resume/background behavior is reviewed.
8. Latency/congestion/frame queues, CPU/memory/bandwidth, configured quotas, edge rate limiting and certificate renewal under representative traffic.

Step 18 is not implemented.
