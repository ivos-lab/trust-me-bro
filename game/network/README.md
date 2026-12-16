# Network

Swappable multiplayer transport layer for **Trust Me Bro**.

- **`NetworkManager`** (`network_manager.gd`, Autoload without `class_name`): Single entry point for `Main` and future gameplay systems. Generates an in-memory `local_player_id` and mounts the active `NetworkTransport` as child `Transport` so RPC paths match across peers.
- **`NetworkTransport`** (`network_transport.gd`): `@abstract` typed contract (`create_lobby`, `join_lobby`, `leave_lobby`, `start_match`, `end_match`, `get_host_addresses` + lobby signals).
- **`LanTransport`** (`lan_transport.gd`): LAN P2P transport over `ENetMultiplayerPeer` (`42425`) with host-authoritative lobby RPCs and an optional manual `host_ip` fallback. During a match the host holds a Reconnecting seat for `LobbyRules.DROP_GRACE_SEC`; a phone that loses the host retries for the same time, and if the host is gone the next host in join order takes over (it keeps a private copy of the role table for that). A host that loses every client at once steps down and rejoins as a normal phone, so only one host answers the lobby code.
- **`MatchSync`** (`match_sync.gd`, child `MatchSync` of `NetworkManager`): Carries the match clock. The host's one `Timer` is the clock; it sends the whole seconds left to every phone when the shown second changes and when a meeting pauses or resumes it, and asks the transport to end the match at time-up. After a host handover, the transport's `became_host` signal makes the new host restart the clock from the last time it heard.
- **`LanDiscovery`** (`lan_discovery.gd`): Plain `RefCounted` helper for UDP broadcast discovery (`42424`) so joiners can find a host by 5-character lobby code on LAN.

## Android Export Permissions
Enable `INTERNET` and `CHANGE_WIFI_MULTICAST_STATE` in Android export presets so ENet and UDP broadcast discovery work on phones.

## Adding Online Play (`SpacetimeDB`) Later
Implement `SpacetimeTransport extends NetworkTransport` and call `NetworkManager.set_transport(SpacetimeTransport.new())`. UI screens and `LobbyRules` do not need to change.
