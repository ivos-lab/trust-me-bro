# Network

Swappable multiplayer transport layer for **Trust Me Bro**.

- **`NetworkManager`** (`network_manager.gd`, Autoload without `class_name`): Single entry point for UI and `Main`. Generates an in-memory `local_player_id` and mounts the active `NetworkTransport` as child `Transport` so RPC paths match across peers.
- **`NetworkTransport`** (`network_transport.gd`): Minimal typed interface (`create_lobby`, `join_lobby`, `leave_lobby`, `start_match` + lobby signals).
- **`LanTransport`** (`lan_transport.gd`): LAN P2P transport using `ENetMultiplayerPeer` (`42425`) + UDP broadcast discovery (`42424`) with an optional manual `host_ip` fallback.

## Adding Online Play (`SpacetimeDB`) Later
Implement `SpacetimeTransport extends NetworkTransport` and call `NetworkManager.set_transport(SpacetimeTransport.new())`. UI screens and `LobbyRules` do not need to change.
