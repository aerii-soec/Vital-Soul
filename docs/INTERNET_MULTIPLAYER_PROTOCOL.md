# Vital Soul Room/Relay Protocol v1

One WebSocket per player. Public deployment uses WSS `/rooms`; local debug uses WS loopback. Each connection starts unassigned and must create/join before it may forward binary gameplay packets. A normal socket cannot switch rooms or promote itself to host.

## Control messages (JSON text)

| Direction | op | Fields / effect |
| --- | --- | --- |
| Player → service | create | protocol=1, game_version="vital-soul-arrival-1"; allocate new room/owner |
| Player → service | join | same version fields, code; reserve available place in existing room |
| Service → player | welcome | code, session_id, peer_id, peers |
| Service → host | peer_joined | peer_id |
| Service → host | peer_left | peer_id |
| Player → service | ping | refresh application liveness |
| Service → player | pong | heartbeat acknowledgement |
| Host → service | admission | open boolean; control future joins only |
| Host → service | kick | peer_id > 1; disconnect that connection |
| Service → player | error | bounded human-readable message, followed by closure |
| Service → clients | closed | owner left / room ended |

Five-character codes use `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`, crypto randomness and collision checking. Room/session ID is a separate random 128-bit hex string. Codes can be reused after expiry; session IDs separate their lifecycle/resume scope.

Host welcome has peer_id 1 and peers []. Client welcome has a monotonically allocated peer_id > 1 and peers [1]. Host receives membership events for all clients; clients have only the host as transport neighbor. Actual lobby roster is the host's existing RPC-published structured player model.

Create/join performs both session lookup and transport attachment. No HTTP lookup that exposes a private host IP or requires inbound ENet is involved.

## Binary envelope

All integers use little endian. Headers are exactly seven bytes, followed by an opaque Godot MultiplayerPeer packet.

| Offset | Bytes | Player → service | Service → recipient |
| --- | --- | --- | --- |
| 0 | 4, signed int32 | target_peer | sender_peer assigned to socket |
| 4 | 1, uint8 | requested Godot transfer mode | preserved mode |
| 5 | 2, uint16 | logical channel, 0–255 | preserved channel |
| 7 | Remaining | untouched Godot payload | untouched Godot payload |

Modes: 0 unreliable, 1 unreliable_ordered, 2 reliable. WebSocket delivery is reliable/ordered for all modes; the metadata is logical compatibility, not a promise of UDP semantics.

Host may address a client ID, broadcast target 0, or broadcast excluding one negative target. Client may only target 1 or 0 (both resolve solely to host). The relay replaces sender identity itself and never decodes gameplay variables/RPCs. No cross-room route exists. A departed ID is never assigned to a different connection in that same room.

Native SceneMultiplayer checks authority/sender and existing gameplay controllers perform their current validation. The seven-byte envelope is transport metadata, not a second gameplay RPC protocol.

## Default bounded behavior

| Limit | Default |
| --- | --- |
| Players per room | 4 including host |
| Rooms per process | 128 |
| Live + closing sockets | 640 |
| Non-loopback connections per source IP | 12 |
| Create/join attempts per minute | 20 per direct source IP; 600 aggregate for loopback proxy |
| Pending create/join deadline | 10 seconds after TCP acceptance |
| Idle deadline | 45 seconds since application packet |
| Room maximum lifetime | 6 hours |
| Application ping interval | 15 seconds |
| WebSocket heartbeat interval | 10 seconds |
| Control message | 4 KiB |
| Gameplay payload | 256 KiB plus seven-byte envelope |
| Incoming/outgoing WebSocket buffer | 1 MiB each |
| WebSocket / adapter receive queues | 256 packets each |
| Per-connection rate | 512 packets and 2 MiB per second |
| Unreliable congestion threshold | 64 KiB outbound backlog; stale updates may be discarded |
| Close-frame flushing window | Up to 3 seconds; membership released immediately |
| Pending client Internet request | 20 seconds configurable in game |
| In-game identity/world connection allowance | Existing 8 seconds |

Reliable queue overflow closes the connection; it does not silently discard campaign-affecting packets. Quotas are adjustable implementation bounds, not measured capacity guarantees. Tune with manual representative traffic checks before deployment.

Behind a loopback TLS proxy, the backend sees the proxy's source address. It deliberately does not pretend X-Forwarded-For is available/trusted through WebSocketPeer. The supplied Nginx example applies per-user-IP handshake/connection limits at the public edge; the backend uses an aggregate gateway limit. Additional CDN/proxy chains require correctly scoped trusted-address configuration at that edge.

Room state is in-memory only. Host death/removal or process restart ends the room. Players create a new room to resume their existing host campaign save; the backend does not restore stories or migrate host authority.
