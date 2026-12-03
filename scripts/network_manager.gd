extends Node

signal status_changed(message: String)

const DEFAULT_PORT := 24560
const MAX_CLIENTS := 12

func host_game(port: int = DEFAULT_PORT) -> Error:
    var peer := ENetMultiplayerPeer.new()
    var result := peer.create_server(port, MAX_CLIENTS)
    if result != OK:
        status_changed.emit("Server error: %s" % error_string(result))
        return result
    multiplayer.multiplayer_peer = peer
    status_changed.emit("Hosting on port %d" % port)
    return OK

func join_game(address: String, port: int = DEFAULT_PORT) -> Error:
    var peer := ENetMultiplayerPeer.new()
    var result := peer.create_client(address, port)
    if result != OK:
        status_changed.emit("Connection error: %s" % error_string(result))
        return result
    multiplayer.multiplayer_peer = peer
    status_changed.emit("Connecting to %s:%d" % [address, port])
    return OK

func disconnect_game() -> void:
    multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
    status_changed.emit("Disconnected")
