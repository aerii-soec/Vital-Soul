# Vital Soul Session Relay — Deployment Guide

This is a separate GDScript-only Godot project. It manages room membership and forwards opaque game packets; it never loads the game scenes, StoryManager or SaveManager. No Node.js, database, account service or native plugin is required.

The service has been parser-checked only. It has not been started, deployed, load-tested or exercised with clients in this task. Deployment examples are prepared for review, not installed system configuration.

## Local manual development

Use the matching Godot 4.7 console binary. From the repository root:

```powershell
& 'D:/godot/Godot_v4.7.2-stable_win64_console.exe' --headless --path backend/relay --script relay_server.gd
```

Default listener is `127.0.0.1:9080`. Set the game's `config/internet_multiplayer.cfg` relay_url to `ws://127.0.0.1:9080/rooms` for a debug build. Start game instances manually, choose Multiplayer → Host Game, and join from the other instances using the actual returned code. Use stable distinct `--profile-slot=N` development arguments if instances share the same local profile directory.

Do not ship that loopback setting. Release builds require a public WSS endpoint; unsecured public WS URLs are rejected by the client. Existing Local/IP Multiplayer remains independent of this service.

## Public deployment

1. Choose one public server/domain near the intended player group. No hosting account/domain was provisioned here.
2. Install a matching official Godot 4.7 console/server-capable binary and Nginx on that server. Use the exact checked game/server version; independently upgrade only after compatibility review.
3. Copy **contents of backend/relay/** to `/opt/vital-soul-relay/`. Do not copy the game's autoloads/scenes or campaign saves into this directory.
4. Create the unprivileged `vital-relay` service user/group and install/review the example systemd unit. Adjust binary/project paths as necessary. StateDirectory provides engine user-data/log storage; the project itself can remain read-only.
5. Obtain a valid certificate for the real domain using the operator's certificate workflow. Replace all example domain/certificate paths in `deploy/nginx.conf.example`.
6. Include the Nginx example at http{} scope, review its handshake/connection limits, and validate the installed config manually with `nginx -t` before reloading it.
7. Expose public TCP 443. Keep backend TCP 9080 bound to loopback; it should not be an Internet-facing cleartext listener.
8. Start the service and configure `relay_url="wss://YOUR_REAL_DOMAIN/rooms"` in the game config, then export the game. Confirm the cfg file is included; Android's existing Internet permission is already enabled.
9. Manually verify creation, room-code join, lifecycle, real WAN latency and every existing multiplayer subsystem before approving a release.

Environment overrides: `RELAY_BIND_ADDRESS` and `RELAY_PORT`. The default loopback binding is intentional for TLS termination. Capacity/protocol/version/lifetime limits live in relay_server.gd and are documented in the protocol; review/tune them for the server's actual resources.

The Nginx template passes WebSocket Upgrade/Connection headers explicitly, as required by [Nginx WebSocket proxying](https://nginx.org/en/docs/http/websocket.html). Its handshake throttle uses [Nginx's request limit module](https://nginx.org/en/docs/http/ngx_http_limit_req_module.html). Certificate management and any extra CDN/reverse-proxy real-IP trust settings belong to the deployment operator.

## Operational scope

- One in-memory relay instance; no horizontal balancing of independent room dictionaries.
- Room codes are invites, not registered user accounts. Host controls gameplay; relay binds transport sender IDs to sockets.
- Graceful/abrupt host loss ends the room. Service restart expires all codes. No host migration or persisted room registry is promised.
- Periodic pings detect dead sockets. Closing sockets are briefly retained only to flush rejection/close messages; they stop occupying room slots immediately.
- Error/rate/queue limits prevent unbounded packet queues, but defaults are not a measured capacity claim. Monitor process memory/CPU, bandwidth, connection/room counts, latency and rejected traffic before increasing limits.
- Do not log opaque game packets, resume credentials or profile IDs. The current script logs only its startup listener/protocol and errors from the engine.
- TLS is terminated at the trusted relay operator; this is not end-to-end secrecy from that operator.
- Android hosts should stay foreground during play. OS suspension/background restrictions can interrupt connectivity; this step does not add background networking or host migration.
- Keep campaign backups on the host's device. Room/session metadata and short codes are never inserted into the campaign save format.

See `docs/INTERNET_MULTIPLAYER.md` for the game architecture/change manifest and `docs/INTERNET_MULTIPLAYER_PROTOCOL.md` for the exact control/binary contract.
