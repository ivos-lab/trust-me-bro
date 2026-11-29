# Network

Swappable multiplayer transport layer for **Trust Me Bro**.

- **`NetworkManager`** (`network_manager.gd`, Autoload without `class_name`): Single entry point for `Main` and future gameplay systems. Generates an in-memory `local_player_id` and mounts the active `NetworkTransport` as child `Transport` so RPC paths match across peers.
- **`NetworkTransport`** (`network_transport.gd`): Minimal typed interface (`create_lobby`, `join_lobby`, `leave_lobby`, `start_match`, `get_host_addresses` + lobby signals).
- **`LanTransport`** (`lan_transport.gd`): LAN P2P transport over `ENetMultiplayerPeer` (`42425`) with host-authoritative lobby RPCs and an optional manual `host_ip` fallback.
- **`LanDiscovery`** (`lan_discovery.gd`): Plain `RefCounted` helper for UDP broadcast discovery (`42424`) so joiners can find a host by 5-character lobby code on LAN.

## Adding Online Play (`SpacetimeDB`) Later
Implement `SpacetimeTransport extends NetworkTransport` and call `NetworkManager.set_transport(SpacetimeTransport.new())`. UI screens and `LobbyRules` do not need to change.
