extends Node

signal status_changed(message: String)

const DEFAULT_PORT := 24560
const MAX_CLIENTS := 12
const SEND_INTERVAL := 0.066

var send_timer := 0.0
var boat_sync_timer := 0.0
var remote_players: Dictionary = {}
var boss_contributors: Dictionary = {}
var boss_damage_contributions: Dictionary = {}
var enemy_hit_timestamps: Dictionary = {}
var player_damage_timestamps: Dictionary = {}
var peer_defeat_timestamps: Dictionary = {}
var server_player_health: Dictionary = {}
var server_player_max_health: Dictionary = {}
var server_session_coins: Dictionary = {}
var server_session_potions: Dictionary = {}
var server_session_items: Dictionary = {}
var server_session_unlocks: Dictionary = {}
var ability_unlock_request_timestamps: Dictionary = {}
var server_ability_cooldowns: Dictionary = {}
var server_session_energy: Dictionary = {}
var server_dash_cooldowns: Dictionary = {}
var server_energy_sync_timestamps: Dictionary = {}
var server_heavy_blade_unlocked: Dictionary = {}
var peer_state_sequences: Dictionary = {}
var peer_motion_samples: Dictionary = {}
var boat_motion_samples: Dictionary = {}
var boat_driver_peer_id := 0
var boat_driver_input := Vector3.ZERO
const MAX_WORLD_DISTANCE := 1000.0
const MAX_NETWORK_SPEED := 22.0
const MOTION_ALLOWANCE := 2.0
var local_state_sequence := 0
const NETWORK_RESPAWN_DELAY_MSEC := 4000
var status_label: Label
var address_input: LineEdit
var host_button: Button
var join_button: Button
var disconnect_button: Button

func _ready() -> void:
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    multiplayer.connected_to_server.connect(_on_connected_to_server)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)
    status_changed.connect(_update_status)
    _build_network_panel()

func _process(delta: float) -> void:
    for boat_node in get_tree().get_nodes_in_group("boats"):
        if is_instance_valid(boat_node) and boat_node.has_meta("network_target_position"):
            var boat_target: Vector3 = boat_node.get_meta("network_target_position")
            boat_node.global_position = boat_node.global_position.lerp(boat_target, minf(delta * 12.0, 1.0))
            var boat_heading := float(boat_node.get_meta("network_target_heading", boat_node.rotation.y))
            boat_node.rotation.y = lerp_angle(boat_node.rotation.y, boat_heading, minf(delta * 12.0, 1.0))
            boat_node.set("speed", float(boat_node.get_meta("network_target_speed", 0.0)))
    for peer_id in remote_players.keys():
        var avatar: Node3D = remote_players[peer_id] as Node3D
        if not is_instance_valid(avatar):
            continue
        if avatar.has_meta("target_position"):
            var target_position: Vector3 = avatar.get_meta("target_position")
            avatar.global_position = avatar.global_position.lerp(target_position, minf(delta * 14.0, 1.0))
        if avatar.has_meta("target_facing"):
            var target_facing: float = float(avatar.get_meta("target_facing"))
            avatar.rotation.y = lerp_angle(avatar.rotation.y, target_facing, minf(delta * 14.0, 1.0))
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        return
    send_timer -= delta
    if send_timer > 0.0:
        return
    send_timer = SEND_INTERVAL
    var players := get_tree().get_nodes_in_group("players")
    if players.is_empty():
        return
    var local_player := players[0] as Node3D
    if not is_instance_valid(local_player):
        return
    var player_health := int(local_player.get("health"))
    var player_is_boating := bool(local_player.get("is_boating"))
    var player_is_sprinting := bool(local_player.get("sprinting"))
    local_state_sequence += 1
    if multiplayer.is_server():
        _apply_remote_state(multiplayer.get_unique_id(), local_player.global_position, local_player.rotation.y, player_health, player_is_boating)
        rpc("receive_player_state", multiplayer.get_unique_id(), local_player.global_position, local_player.rotation.y, player_health, player_is_boating, player_is_sprinting, local_state_sequence)
    else:
        rpc_id(1, "relay_player_state", local_player.global_position, local_player.rotation.y, player_health, player_is_boating, player_is_sprinting, local_state_sequence)

func host_game(port: int = DEFAULT_PORT) -> Error:
    disconnect_game(false)
    var peer := ENetMultiplayerPeer.new()
    var result := peer.create_server(port, MAX_CLIENTS)
    if result != OK:
        status_changed.emit("Server error: %s" % error_string(result))
        return result
    multiplayer.multiplayer_peer = peer
    status_changed.emit("Hosting LAN game | Port %d | Share your local IP" % port)
    return OK

func join_game(address: String, port: int = DEFAULT_PORT) -> Error:
    var clean_address := address.strip_edges()
    if clean_address.is_empty():
        status_changed.emit("Enter the host IP address first.")
        return ERR_INVALID_PARAMETER
    disconnect_game(false)
    var peer := ENetMultiplayerPeer.new()
    var result := peer.create_client(clean_address, port)
    if result != OK:
        status_changed.emit("Connection error: %s" % error_string(result))
        return result
    multiplayer.multiplayer_peer = peer
    status_changed.emit("Connecting to %s:%d ..." % [clean_address, port])
    return OK

func disconnect_game(show_status: bool = true) -> void:
    if multiplayer.multiplayer_peer != null:
        multiplayer.multiplayer_peer.close()
    multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
    for peer_id in remote_players.keys():
        var avatar: Node = remote_players[peer_id]
        if is_instance_valid(avatar):
            avatar.queue_free()
    remote_players.clear()
    send_timer = 0.0
    local_state_sequence = 0
    peer_state_sequences.clear()
    peer_motion_samples.clear()
    boat_motion_samples.clear()
    boat_driver_peer_id = 0
    boat_driver_input = Vector3.ZERO
    peer_defeat_timestamps.clear()
    server_player_health.clear()
    server_player_max_health.clear()
    server_session_coins.clear()
    server_session_potions.clear()
    server_session_items.clear()
    server_session_unlocks.clear()
    ability_unlock_request_timestamps.clear()
    server_ability_cooldowns.clear()
    server_session_energy.clear()
    server_dash_cooldowns.clear()
    server_energy_sync_timestamps.clear()
    server_heavy_blade_unlocked.clear()
    player_damage_timestamps.clear()
    enemy_hit_timestamps.clear()
    boss_contributors.clear()
    boss_damage_contributions.clear()
    if show_status:
        status_changed.emit("Disconnected")

@rpc("any_peer", "call_remote", "unreliable")
func relay_player_state(position: Vector3, facing: float, player_health: int, player_is_boating: bool, player_is_sprinting: bool, sequence: int) -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if sequence <= int(peer_state_sequences.get(sender_id, 0)):
        return
    if not _validate_remote_motion(sender_id, position, facing):
        return
    peer_state_sequences[sender_id] = sequence
    var safe_facing := wrapf(facing, -PI, PI)
    var safe_health := _validate_remote_health(sender_id, player_health)
    _update_remote_sprint_energy(sender_id, player_is_sprinting)
    _apply_remote_state(sender_id, position, safe_facing, safe_health, player_is_boating)
    if not player_is_boating:
        boat_motion_samples.erase(sender_id)
        if boat_driver_peer_id == sender_id:
            _release_boat_driver()
    rpc("receive_player_state", sender_id, position, safe_facing, safe_health, player_is_boating, player_is_sprinting, sequence)

@rpc("authority", "call_remote", "unreliable")
func receive_player_state(peer_id: int, position: Vector3, facing: float, player_health: int, player_is_boating: bool, player_is_sprinting: bool, sequence: int) -> void:
    if peer_id == multiplayer.get_unique_id():
        return
    if sequence <= int(peer_state_sequences.get(peer_id, 0)):
        return
    peer_state_sequences[peer_id] = sequence
    _apply_remote_state(peer_id, position, facing, player_health, player_is_boating)

func _validate_remote_motion(peer_id: int, position: Vector3, facing: float) -> bool:
    if peer_defeat_timestamps.has(peer_id):
        return false
    if not position.is_finite() or not is_finite(facing):
        return false
    if position.length() > MAX_WORLD_DISTANCE:
        return false
    var now_msec := Time.get_ticks_msec()
    if peer_motion_samples.has(peer_id):
        var sample: Dictionary = peer_motion_samples[peer_id]
        var previous_position: Vector3 = sample.get("position", position)
        var previous_time := int(sample.get("time", now_msec))
        var elapsed := clampf(float(now_msec - previous_time) / 1000.0, 0.0, 0.5)
        var allowed_distance := MAX_NETWORK_SPEED * elapsed + MOTION_ALLOWANCE
        if position.distance_to(previous_position) > allowed_distance:
            return false
    peer_motion_samples[peer_id] = {"position": position, "time": now_msec}
    return true

func _validate_remote_health(peer_id: int, reported_health: int) -> int:
    var safe_health := clampi(reported_health, 0, 20000)
    var now_msec := Time.get_ticks_msec()
    if not server_player_max_health.has(peer_id):
        var initial_max := maxi(100, safe_health)
        server_player_max_health[peer_id] = initial_max
        server_player_health[peer_id] = safe_health
    if peer_defeat_timestamps.has(peer_id):
        var defeated_at := int(peer_defeat_timestamps[peer_id])
        if now_msec - defeated_at < NETWORK_RESPAWN_DELAY_MSEC:
            server_player_health[peer_id] = 0
            return 0
        peer_defeat_timestamps.erase(peer_id)
        server_player_health[peer_id] = int(server_player_max_health[peer_id])
        return int(server_player_health[peer_id])
    var authoritative_health := int(server_player_health.get(peer_id, safe_health))
    if safe_health <= 0:
        peer_defeat_timestamps[peer_id] = now_msec
        server_player_health[peer_id] = 0
        return 0
    if safe_health < authoritative_health:
        authoritative_health = safe_health
    server_player_health[peer_id] = authoritative_health
    return authoritative_health

func _apply_remote_state(peer_id: int, position: Vector3, facing: float, player_health: int, player_is_boating: bool = false) -> void:
    if peer_id == multiplayer.get_unique_id():
        return
    var avatar: Node3D
    if remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id]):
        avatar = remote_players[peer_id] as Node3D
    else:
        avatar = _create_remote_avatar(peer_id)
        remote_players[peer_id] = avatar
    avatar.set_meta("target_position", position)
    avatar.set_meta("target_facing", facing)
    avatar.set_meta("replicated_is_boating", player_is_boating)
    _update_remote_avatar_health(avatar, peer_id, player_health)

func _update_remote_avatar_health(avatar: Node3D, peer_id: int, player_health: int) -> void:
    var defeated := player_health <= 0
    avatar.set_meta("replicated_health", player_health)
    avatar.set_meta("replicated_defeated", defeated)
    var name_tag := avatar.get_node_or_null("NameTag") as Label3D
    if is_instance_valid(name_tag):
        name_tag.text = "PLAYER %d  |  DEFEATED" % peer_id if defeated else "PLAYER %d  |  HP %d" % [peer_id, player_health]
    var body := avatar.get_node_or_null("Body") as MeshInstance3D
    var head := avatar.get_node_or_null("Head") as MeshInstance3D
    var tint := Color(0.28, 0.30, 0.36) if defeated else Color(0.18, 0.58, 0.92)
    if is_instance_valid(body) and body.material_override is StandardMaterial3D:
        (body.material_override as StandardMaterial3D).albedo_color = tint
    if is_instance_valid(head) and head.material_override is StandardMaterial3D:
        (head.material_override as StandardMaterial3D).albedo_color = tint

func _create_remote_avatar(peer_id: int) -> Node3D:
    var avatar := Node3D.new()
    avatar.name = "RemotePlayer_%d" % peer_id
    if multiplayer.is_server():
        avatar.add_to_group("players")
    var body := MeshInstance3D.new()
    body.name = "Body"
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.48
    capsule.height = 1.8
    body.mesh = capsule
    body.position.y = 0.95
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.18, 0.58, 0.92)
    material.metallic = 0.12
    material.roughness = 0.42
    body.material_override = material
    avatar.add_child(body)
    var head := MeshInstance3D.new()
    head.name = "Head"
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.34
    head_mesh.height = 0.68
    head.mesh = head_mesh
    head.position.y = 2.02
    head.material_override = material
    avatar.add_child(head)
    var name_tag := Label3D.new()
    name_tag.name = "NameTag"
    name_tag.text = "PLAYER %d" % peer_id
    name_tag.position.y = 2.8
    name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    name_tag.font_size = 36
    name_tag.outline_size = 6
    avatar.add_child(name_tag)
    get_tree().current_scene.add_child(avatar)
    return avatar


func request_player_damage(player: Node3D, attacker: Node3D, amount: int, max_distance: float) -> void:
    if not is_instance_valid(player) or not is_instance_valid(attacker) or amount <= 0:
        return
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        player.take_damage(amount)
        return
    if multiplayer.is_server():
        var target_peer_id := 1
        for remote_peer_id in remote_players:
            if remote_players[remote_peer_id] == player:
                target_peer_id = int(remote_peer_id)
                break
        _server_apply_player_damage(target_peer_id, player, String(attacker.name), amount, max_distance)
    else:
        rpc_id(1, "server_request_player_damage", String(attacker.name), amount, max_distance)

@rpc("any_peer", "call_remote", "reliable")
func server_request_player_damage(attacker_name: String, amount: int, max_distance: float) -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if not remote_players.has(sender_id):
        return
    var avatar := remote_players[sender_id] as Node3D
    if not is_instance_valid(avatar):
        return
    _server_apply_player_damage(sender_id, avatar, attacker_name, amount, max_distance)

func _server_apply_player_damage(peer_id: int, player_target: Node3D, attacker_name: String, amount: int, max_distance: float) -> void:
    if amount <= 0 or amount > 50 or max_distance <= 0.0 or max_distance > 12.0:
        return
    var source: Node3D
    for group_name in ["enemies", "bosses"]:
        for candidate in get_tree().get_nodes_in_group(group_name):
            if is_instance_valid(candidate) and String(candidate.name) == attacker_name:
                source = candidate as Node3D
                break
        if is_instance_valid(source):
            break
    if not is_instance_valid(source) or not is_instance_valid(player_target):
        return
    if bool(source.get("is_dying")):
        return
    var allowed_damage := 42 if source.is_in_group("bosses") else 8
    if amount > allowed_damage:
        return
    var authoritative_range := 12.0 if source.is_in_group("bosses") else 2.6
    if source.global_position.distance_to(player_target.global_position) > authoritative_range:
        return
    var hit_key := "%d:%s" % [peer_id, attacker_name]
    var now_msec := Time.get_ticks_msec()
    var previous_hit := int(player_damage_timestamps.get(hit_key, 0))
    if previous_hit > 0 and now_msec - previous_hit < 1000:
        return
    player_damage_timestamps[hit_key] = now_msec
    if peer_id == multiplayer.get_unique_id():
        if player_target.has_method("take_damage"):
            player_target.take_damage(amount)
    elif multiplayer.get_peers().has(peer_id):
        var current_health := maxi(0, int(server_player_health.get(peer_id, 100)) - amount)
        server_player_health[peer_id] = current_health
        if current_health <= 0 and not peer_defeat_timestamps.has(peer_id):
            peer_defeat_timestamps[peer_id] = now_msec
        rpc_id(peer_id, "receive_server_player_health", current_health)

@rpc("authority", "call_remote", "reliable")
func receive_server_player_health(current_health: int) -> void:
    var players := get_tree().get_nodes_in_group("players")
    if not players.is_empty() and players[0].has_method("apply_server_health"):
        players[0].call("apply_server_health", clampi(current_health, 0, 20000))

func request_enemy_damage(enemy: Node3D, amount: int, attack_radius: float, front_dot: float) -> void:
    if not is_instance_valid(enemy) or amount <= 0:
        return
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        enemy.take_damage(amount)
        return
    if multiplayer.is_server():
        var players := get_tree().get_nodes_in_group("players")
        if players.is_empty():
            return
        var attacker := players[0] as Node3D
        _server_apply_enemy_damage(1, String(enemy.name), amount, attack_radius, front_dot, attacker.global_position, attacker.rotation.y)
    else:
        rpc_id(1, "server_request_enemy_damage", String(enemy.name), amount, attack_radius, front_dot)

@rpc("any_peer", "call_remote", "reliable")
func server_request_enemy_damage(enemy_name: String, amount: int, attack_radius: float, front_dot: float) -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if not remote_players.has(sender_id):
        return
    var attacker := remote_players[sender_id] as Node3D
    if not is_instance_valid(attacker):
        return
    _server_apply_enemy_damage(sender_id, enemy_name, amount, attack_radius, front_dot, attacker.global_position, attacker.rotation.y)

func _server_apply_enemy_damage(peer_id: int, enemy_name: String, amount: int, attack_radius: float, front_dot: float, attacker_position: Vector3, attacker_facing: float) -> void:
    if amount <= 0 or amount > 135 or attack_radius <= 0.0 or attack_radius > 12.0:
        return
    var hit_key := "%d:%s" % [peer_id, enemy_name]
    var now_msec := Time.get_ticks_msec()
    var previous_hit := int(enemy_hit_timestamps.get(hit_key, 0))
    if previous_hit > 0 and now_msec - previous_hit < 420:
        return
    var target: Node = null
    for candidate in get_tree().get_nodes_in_group("enemies"):
        if is_instance_valid(candidate) and String(candidate.name) == enemy_name:
            target = candidate
            break
    if not is_instance_valid(target) or not target.has_method("take_damage"):
        return
    var offset: Vector3 = target.global_position - attacker_position
    if offset.length() > attack_radius + 1.5:
        return
    if front_dot >= 0.0:
        var forward := Vector3(-sin(attacker_facing), 0.0, -cos(attacker_facing))
        var flat_offset := Vector3(offset.x, 0.0, offset.z)
        if flat_offset.length() > 0.01 and forward.dot(flat_offset.normalized()) < front_dot:
            return
    enemy_hit_timestamps[hit_key] = now_msec
    target.set_meta("last_hit_peer_id", peer_id)
    var health_before := int(target.call("get_network_health")) if target.has_method("get_network_health") else amount
    if target.is_in_group("bosses"):
        record_boss_contribution(String(target.name), peer_id, mini(amount, health_before))
    target.take_damage(amount)
    if target.has_method("get_network_health"):
        var target_defeated := bool(target.get("is_dying")) or bool(target.get("defeated"))
        rpc("sync_enemy_health", enemy_name, int(target.call("get_network_health")), target_defeated)
    elif target.has_method("get_health"):
        rpc("sync_enemy_health", enemy_name, int(target.call("get_health")), bool(target.get("is_dying")))

func submit_boat_input(direction: Vector3) -> void:
    if not direction.is_finite():
        return
    var safe_direction := direction
    if safe_direction.length() > 1.0:
        safe_direction = safe_direction.normalized()
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        return
    if multiplayer.is_server():
        _set_server_boat_input(1, safe_direction)
    else:
        rpc_id(1, "server_receive_boat_input", safe_direction)

@rpc("any_peer", "call_remote", "unreliable")
func server_receive_boat_input(direction: Vector3) -> void:
    if not multiplayer.is_server() or not direction.is_finite():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    _set_server_boat_input(sender_id, direction)

func _set_server_boat_input(peer_id: int, direction: Vector3) -> void:
    var avatar: Node3D
    if peer_id == 1:
        var players := get_tree().get_nodes_in_group("players")
        if players.is_empty() or not bool(players[0].get("is_boating")):
            return
        avatar = players[0] as Node3D
    else:
        if not remote_players.has(peer_id):
            return
        avatar = remote_players[peer_id] as Node3D
        if not is_instance_valid(avatar) or not bool(avatar.get_meta("replicated_is_boating", false)):
            return
    if boat_driver_peer_id != 0 and boat_driver_peer_id != peer_id:
        return
    boat_driver_peer_id = peer_id
    boat_driver_input = direction.limit_length(1.0)

func _release_boat_driver() -> void:
    boat_driver_peer_id = 0
    boat_driver_input = Vector3.ZERO
    for boat in get_tree().get_nodes_in_group("boats"):
        if is_instance_valid(boat) and String(boat.name) == "StarterSailboat":
            boat.set("rider", null)
            boat.set("speed", 0.0)
            boat.remove_meta("network_target_position")
            return

func _physics_process(delta: float) -> void:
    if not multiplayer.is_server() or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        return
    var boat: Node3D
    for candidate in get_tree().get_nodes_in_group("boats"):
        if is_instance_valid(candidate) and String(candidate.name) == "StarterSailboat":
            boat = candidate as Node3D
            break
    if not is_instance_valid(boat):
        return
    if boat_driver_peer_id != 0:
        var rider: Node3D
        if boat_driver_peer_id == 1:
            var local_players := get_tree().get_nodes_in_group("players")
            if not local_players.is_empty() and bool(local_players[0].get("is_boating")):
                rider = local_players[0] as Node3D
        elif remote_players.has(boat_driver_peer_id):
            var remote_rider: Node3D = remote_players[boat_driver_peer_id] as Node3D
            if is_instance_valid(remote_rider) and bool(remote_rider.get_meta("replicated_is_boating", false)):
                rider = remote_rider
        if not is_instance_valid(rider):
            _release_boat_driver()
        else:
            boat.set("rider", rider)
            boat.call("drive", boat_driver_input, delta)
    boat_sync_timer -= delta
    if boat_sync_timer <= 0.0:
        boat_sync_timer = 0.1
        rpc("receive_boat_state", boat.global_position, boat.rotation.y, float(boat.get("speed")))

@rpc("authority", "call_remote", "unreliable")
func receive_boat_state(boat_position: Vector3, boat_heading: float, boat_speed: float) -> void:
    if not boat_position.is_finite() or not is_finite(boat_heading) or not is_finite(boat_speed):
        return
    _apply_boat_network_state(boat_position, wrapf(boat_heading, -PI, PI), clampf(boat_speed, 0.0, 11.0))

func _apply_boat_network_state(boat_position: Vector3, boat_heading: float, boat_speed: float) -> void:
    for boat in get_tree().get_nodes_in_group("boats"):
        if is_instance_valid(boat) and String(boat.name) == "StarterSailboat":
            boat.set_meta("network_target_position", boat_position)
            boat.set_meta("network_target_heading", boat_heading)
            boat.set_meta("network_target_speed", clampf(boat_speed, 0.0, 11.0))
            if multiplayer.is_server():
                boat.global_position = boat_position
                boat.rotation.y = boat_heading
                boat.set("speed", clampf(boat_speed, 0.0, 11.0))
            return


func broadcast_sea_beast_motion(world_position: Vector3, facing: float) -> void:
    if not multiplayer.is_server() or not world_position.is_finite() or not is_finite(facing):
        return
    rpc("receive_sea_beast_motion", world_position, facing)

@rpc("authority", "call_remote", "unreliable")
func receive_sea_beast_motion(world_position: Vector3, facing: float) -> void:
    if not world_position.is_finite() or not is_finite(facing):
        return
    for candidate in get_tree().get_nodes_in_group("enemies"):
        if is_instance_valid(candidate) and candidate.has_method("apply_network_motion") and String(candidate.name).to_lower().contains("sea"):
            candidate.call("apply_network_motion", world_position, facing)
            return

@rpc("authority", "call_remote", "reliable")
func sync_enemy_health(enemy_name: String, current_health: int, defeated: bool) -> void:
    for candidate in get_tree().get_nodes_in_group("enemies"):
        if is_instance_valid(candidate) and String(candidate.name) == enemy_name and candidate.has_method("apply_network_state"):
            candidate.call("apply_network_state", current_health, defeated)
            return

const MAX_REWARD_XP := 1000
const MAX_REWARD_COINS := 1000
const ALLOWED_REWARD_ITEMS := ["", "Small Potion", "Sea Scale", "Frost Crown", "Overlord Core", "Flame Core", "Sky Core"]

func _sanitize_reward_item(item: String) -> String:
    return item if ALLOWED_REWARD_ITEMS.has(item) else ""

func award_combat_reward(peer_id: int, xp: int, coins: int, item: String = "", counts_as_raider: bool = true) -> void:
    if not multiplayer.is_server():
        return
    if peer_id != 1 and not multiplayer.get_peers().has(peer_id):
        return
    var safe_xp := clampi(xp, 0, MAX_REWARD_XP)
    var safe_coins := clampi(coins, 0, MAX_REWARD_COINS)
    var safe_item := _sanitize_reward_item(item)
    if safe_xp == 0 and safe_coins == 0 and safe_item.is_empty():
        return
    if peer_id != 1:
        server_session_coins[peer_id] = mini(int(server_session_coins.get(peer_id, 0)) + safe_coins, 100000000)
        if safe_item == "Small Potion":
            server_session_potions[peer_id] = mini(int(server_session_potions.get(peer_id, 0)) + 1, 9999)
        if not safe_item.is_empty():
            var peer_items: Dictionary = server_session_items.get(peer_id, {})
            peer_items[safe_item] = mini(int(peer_items.get(safe_item, 0)) + 1, 9999)
            server_session_items[peer_id] = peer_items
    if peer_id == 1:
        _grant_local_combat_reward(safe_xp, safe_coins, safe_item, counts_as_raider)
    elif multiplayer.get_peers().has(peer_id):
        rpc_id(peer_id, "receive_combat_reward", safe_xp, safe_coins, safe_item, counts_as_raider)

@rpc("authority", "call_remote", "reliable")
func receive_combat_reward(xp: int, coins: int, item: String, counts_as_raider: bool = true) -> void:
    _grant_local_combat_reward(clampi(xp, 0, MAX_REWARD_XP), clampi(coins, 0, MAX_REWARD_COINS), _sanitize_reward_item(item), counts_as_raider)

func record_boss_contribution(boss_name: String, peer_id: int, damage: int) -> void:
    if not multiplayer.is_server() or boss_name.is_empty() or peer_id <= 0 or damage <= 0:
        return
    var contributors: Array = boss_contributors.get(boss_name, [])
    if not contributors.has(peer_id):
        contributors.append(peer_id)
    boss_contributors[boss_name] = contributors
    var damage_by_peer: Dictionary = boss_damage_contributions.get(boss_name, {})
    damage_by_peer[peer_id] = int(damage_by_peer.get(peer_id, 0)) + damage
    boss_damage_contributions[boss_name] = damage_by_peer

func award_boss_party_reward(boss_name: String, fallback_peer_id: int, xp: int, coins: int, item: String = "") -> void:
    if not multiplayer.is_server():
        return
    var damage_by_peer: Dictionary = boss_damage_contributions.get(boss_name, {})
    boss_damage_contributions.erase(boss_name)
    boss_contributors.erase(boss_name)
    if damage_by_peer.is_empty():
        award_combat_reward(fallback_peer_id, xp, coins, item)
        return
    var total_damage := 0
    var top_peer_id := fallback_peer_id
    var top_damage := -1
    for peer_id_value in damage_by_peer.keys():
        var peer_id := int(peer_id_value)
        var damage := int(damage_by_peer[peer_id_value])
        total_damage += damage
        if damage > top_damage:
            top_damage = damage
            top_peer_id = peer_id
    if total_damage <= 0:
        award_combat_reward(fallback_peer_id, xp, coins, item)
        return
    var distributed_xp := 0
    var distributed_coins := 0
    for peer_id_value in damage_by_peer.keys():
        var peer_id := int(peer_id_value)
        var share := float(damage_by_peer[peer_id_value]) / float(total_damage)
        var player_xp := int(floor(float(xp) * share))
        var player_coins := int(floor(float(coins) * share))
        distributed_xp += player_xp
        distributed_coins += player_coins
        award_combat_reward(peer_id, player_xp, player_coins, item if peer_id == top_peer_id else "")
    var xp_remainder := xp - distributed_xp
    var coin_remainder := coins - distributed_coins
    if xp_remainder > 0 or coin_remainder > 0:
        award_combat_reward(top_peer_id, xp_remainder, coin_remainder)

@rpc("any_peer", "call_remote", "reliable")
func server_request_small_potion_use() -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if sender_id <= 1 or not multiplayer.get_peers().has(sender_id):
        return
    if not server_player_health.has(sender_id) or not server_player_max_health.has(sender_id):
        return
    var potion_count := int(server_session_potions.get(sender_id, 0))
    var current_health := int(server_player_health.get(sender_id, 0))
    var maximum_health := int(server_player_max_health.get(sender_id, 0))
    if potion_count <= 0 or maximum_health <= 0 or current_health <= 0 or current_health >= maximum_health:
        return
    potion_count -= 1
    var healed_health := mini(maximum_health, current_health + 40)
    server_session_potions[sender_id] = potion_count
    server_player_health[sender_id] = healed_health
    rpc_id(sender_id, "receive_server_potion_use", potion_count, healed_health)

@rpc("any_peer", "call_remote", "reliable")
func receive_server_potion_use(new_count: int, new_health: int) -> void:
    if multiplayer.is_server() or multiplayer.get_remote_sender_id() != 1:
        return
    var players := get_tree().get_nodes_in_group("players")
    if players.is_empty() or not is_instance_valid(players[0]):
        return
    if players[0].has_method("apply_server_potion_use"):
        players[0].call("apply_server_potion_use", clampi(new_count, 0, 9999), clampi(new_health, 0, 20000))

func request_small_potion_use() -> void:
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer or multiplayer.is_server():
        return
    rpc_id(1, "server_request_small_potion_use")

@rpc("any_peer", "call_remote", "reliable")
func server_request_ability_unlock(ability_name: String, item_name: String) -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if sender_id <= 1 or not multiplayer.get_peers().has(sender_id):
        return
    var now_msec := Time.get_ticks_msec()
    var previous_request := int(ability_unlock_request_timestamps.get(sender_id, 0))
    if previous_request > 0 and now_msec - previous_request < 350:
        return
    ability_unlock_request_timestamps[sender_id] = now_msec
    var required_item := ""
    match ability_name:
        "overlord_nova_unlocked":
            required_item = "Overlord Core"
        "frost_nova_unlocked":
            required_item = "Frost Crown"
        "fire_nova_unlocked":
            required_item = "Flame Core"
        "sky_nova_unlocked":
            required_item = "Sky Core"
        _:
            return
    if item_name != required_item:
        return
    var peer_unlocks: Dictionary = server_session_unlocks.get(sender_id, {})
    if bool(peer_unlocks.get(ability_name, false)):
        return
    var peer_items: Dictionary = server_session_items.get(sender_id, {})
    var item_count := int(peer_items.get(required_item, 0))
    if item_count <= 0:
        return
    item_count -= 1
    if item_count <= 0:
        peer_items.erase(required_item)
    else:
        peer_items[required_item] = item_count
    server_session_items[sender_id] = peer_items
    peer_unlocks[ability_name] = true
    server_session_unlocks[sender_id] = peer_unlocks
    rpc_id(sender_id, "receive_server_ability_unlock", ability_name, required_item)

@rpc("any_peer", "call_remote", "reliable")
func receive_server_ability_unlock(ability_name: String, item_name: String) -> void:
    if multiplayer.is_server() or multiplayer.get_remote_sender_id() != 1:
        return
    var players := get_tree().get_nodes_in_group("players")
    if players.is_empty() or not is_instance_valid(players[0]):
        return
    if players[0].has_method("apply_server_ability_unlock"):
        players[0].call("apply_server_ability_unlock", ability_name, item_name)

func request_ability_unlock(ability_name: String, item_name: String) -> void:
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer or multiplayer.is_server():
        return
    rpc_id(1, "server_request_ability_unlock", ability_name, item_name)

func request_elemental_ability(ability_name: String) -> void:
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer or multiplayer.is_server():
        return
    rpc_id(1, "server_request_elemental_ability", ability_name)

@rpc("any_peer", "call_remote", "reliable")
func server_request_elemental_ability(ability_name: String) -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if sender_id <= 1 or not multiplayer.get_peers().has(sender_id):
        return
    var damage := 0
    var radius := 0.0
    var cooldown := 0.0
    var energy_cost := 0
    match ability_name:
        "overlord_nova_unlocked":
            damage = 70
            radius = 8.0
            cooldown = 12.0
            energy_cost = 40
        "frost_nova_unlocked":
            damage = 95
            radius = 8.0
            cooldown = 14.0
            energy_cost = 45
        "fire_nova_unlocked":
            damage = 115
            radius = 9.0
            cooldown = 15.0
            energy_cost = 50
        "sky_nova_unlocked":
            damage = 135
            radius = 10.0
            cooldown = 17.0
            energy_cost = 60
        _:
            return
    var peer_unlocks: Dictionary = server_session_unlocks.get(sender_id, {})
    if not bool(peer_unlocks.get(ability_name, false)):
        return
    var cooldown_key := "%d:%s" % [sender_id, ability_name]
    var now_msec := Time.get_ticks_msec()
    var ready_at := int(server_ability_cooldowns.get(cooldown_key, 0))
    if now_msec < ready_at:
        return
    var attacker := remote_players.get(sender_id) as Node3D
    if not is_instance_valid(attacker):
        return
    var current_energy := _advance_session_energy(sender_id, now_msec)
    if current_energy < float(energy_cost):
        var energy_state: Dictionary = server_session_energy[sender_id]
        energy_state["energy"] = current_energy
        energy_state["updated_at"] = now_msec
        server_session_energy[sender_id] = energy_state
        rpc_id(sender_id, "receive_server_energy", int(floor(current_energy)))
        return
    current_energy -= float(energy_cost)
    var energy_state: Dictionary = server_session_energy[sender_id]
    energy_state["energy"] = current_energy
    energy_state["updated_at"] = now_msec
    server_session_energy[sender_id] = energy_state
    server_ability_cooldowns[cooldown_key] = now_msec + int(cooldown * 1000.0)
    rpc_id(sender_id, "receive_server_energy", int(floor(current_energy)))
    for enemy in get_tree().get_nodes_in_group("enemies"):
        if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
            continue
        if enemy.global_position.distance_to(attacker.global_position) > radius:
            continue
        _server_apply_enemy_damage(sender_id, String(enemy.name), damage, radius, -1.0, attacker.global_position, attacker.rotation.y)

func _advance_session_energy(peer_id: int, now_msec: int) -> float:
    var state: Dictionary = server_session_energy.get(peer_id, {"energy": 100.0, "updated_at": now_msec, "sprinting": false})
    var previous_time := int(state.get("updated_at", now_msec))
    var elapsed := clampf(float(now_msec - previous_time) / 1000.0, 0.0, 1.0)
    var rate := -7.0 if bool(state.get("sprinting", false)) else 16.0
    var current_energy := clampf(float(state.get("energy", 100.0)) + elapsed * rate, 0.0, 100.0)
    if current_energy <= 0.0:
        state["sprinting"] = false
    state["energy"] = current_energy
    state["updated_at"] = now_msec
    server_session_energy[peer_id] = state
    return current_energy

func _update_remote_sprint_energy(peer_id: int, is_sprinting: bool) -> void:
    var now_msec := Time.get_ticks_msec()
    var current_energy := _advance_session_energy(peer_id, now_msec)
    var state: Dictionary = server_session_energy[peer_id]
    var accepted_sprint := is_sprinting and current_energy > 0.0
    state["sprinting"] = accepted_sprint
    server_session_energy[peer_id] = state
    var last_sync := int(server_energy_sync_timestamps.get(peer_id, 0))
    if now_msec - last_sync >= 250:
        server_energy_sync_timestamps[peer_id] = now_msec
        rpc_id(peer_id, "receive_server_energy", int(floor(current_energy)))

func request_server_dash() -> void:
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer or multiplayer.is_server():
        return
    rpc_id(1, "server_request_dash")

@rpc("any_peer", "call_remote", "reliable")
func server_request_dash() -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if sender_id <= 1 or not multiplayer.get_peers().has(sender_id):
        return
    var now_msec := Time.get_ticks_msec()
    if now_msec < int(server_dash_cooldowns.get(sender_id, 0)):
        return
    var attacker := remote_players.get(sender_id) as Node3D
    if not is_instance_valid(attacker):
        return
    var current_energy := _advance_session_energy(sender_id, now_msec)
    if current_energy < 18.0:
        server_session_energy[sender_id] = {"energy": current_energy, "updated_at": now_msec}
        rpc_id(sender_id, "receive_server_energy", int(floor(current_energy)))
        return
    current_energy -= 18.0
    var energy_state: Dictionary = server_session_energy[sender_id]
    energy_state["energy"] = current_energy
    energy_state["updated_at"] = now_msec
    server_session_energy[sender_id] = energy_state
    server_dash_cooldowns[sender_id] = now_msec + 1000
    var dash_direction := -attacker.global_transform.basis.z
    dash_direction.y = 0.0
    if dash_direction.length() < 0.01:
        dash_direction = Vector3.FORWARD
    rpc_id(sender_id, "receive_server_dash", dash_direction.normalized(), int(floor(current_energy)))

@rpc("authority", "call_remote", "reliable")
func receive_server_dash(direction: Vector3, current_energy: int) -> void:
    if multiplayer.is_server() or multiplayer.get_remote_sender_id() != 1:
        return
    if not direction.is_finite() or direction.length() < 0.01:
        return
    var players := get_tree().get_nodes_in_group("players")
    if players.is_empty() or not is_instance_valid(players[0]):
        return
    if players[0].has_method("apply_server_dash"):
        players[0].call("apply_server_dash", direction.normalized(), clampi(current_energy, 0, 100))

@rpc("authority", "call_remote", "reliable")
func receive_server_energy(current_energy: int) -> void:
    if multiplayer.is_server() or multiplayer.get_remote_sender_id() != 1:
        return
    var players := get_tree().get_nodes_in_group("players")
    if players.is_empty() or not is_instance_valid(players[0]):
        return
    if players[0].has_method("apply_server_energy"):
        players[0].call("apply_server_energy", clampi(current_energy, 0, 100))

@rpc("any_peer", "call_remote", "reliable")
func server_request_heavy_blade_purchase() -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if sender_id <= 1 or not multiplayer.get_peers().has(sender_id):
        return
    if bool(server_heavy_blade_unlocked.get(sender_id, false)):
        rpc_id(sender_id, "receive_heavy_blade_purchase", false, int(server_session_coins.get(sender_id, 0)))
        return
    var balance := int(server_session_coins.get(sender_id, 0))
    if balance < 100:
        rpc_id(sender_id, "receive_heavy_blade_purchase", false, balance)
        return
    balance -= 100
    server_session_coins[sender_id] = balance
    server_heavy_blade_unlocked[sender_id] = true
    rpc_id(sender_id, "receive_heavy_blade_purchase", true, balance)

@rpc("any_peer", "call_remote", "reliable")
func receive_heavy_blade_purchase(success: bool, new_coin_balance: int) -> void:
    if multiplayer.is_server():
        return
    if multiplayer.get_remote_sender_id() != 1:
        return
    if not success:
        status_changed.emit("Heavy Blade purchase rejected | Session coins: %d" % clampi(new_coin_balance, 0, 100000000))
        return
    var players := get_tree().get_nodes_in_group("players")
    if players.is_empty() or not is_instance_valid(players[0]):
        return
    var player := players[0]
    if player.has_method("apply_server_heavy_blade_purchase"):
        player.call("apply_server_heavy_blade_purchase", clampi(new_coin_balance, 0, 100000000))

func request_heavy_blade_purchase() -> void:
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer or multiplayer.is_server():
        return
    rpc_id(1, "server_request_heavy_blade_purchase")

func _grant_local_combat_reward(xp: int, coins: int, item: String, counts_as_raider: bool = true) -> void:
    var players := get_tree().get_nodes_in_group("players")
    if players.is_empty():
        return
    var player := players[0]
    if player.has_method("apply_authoritative_combat_reward"):
        player.call("apply_authoritative_combat_reward", xp, coins, item, counts_as_raider)

func _on_peer_connected(peer_id: int) -> void:
    status_changed.emit("Player %d joined | %d/%d slots" % [peer_id, remote_players.size() + 1, MAX_CLIENTS])

func _on_peer_disconnected(peer_id: int) -> void:
    peer_defeat_timestamps.erase(peer_id)
    server_player_health.erase(peer_id)
    server_player_max_health.erase(peer_id)
    server_session_coins.erase(peer_id)
    server_session_potions.erase(peer_id)
    server_session_items.erase(peer_id)
    server_session_unlocks.erase(peer_id)
    ability_unlock_request_timestamps.erase(peer_id)
    server_ability_cooldowns.erase(peer_id)
    server_session_energy.erase(peer_id)
    server_dash_cooldowns.erase(peer_id)
    server_energy_sync_timestamps.erase(peer_id)
    server_heavy_blade_unlocked.erase(peer_id)
    peer_state_sequences.erase(peer_id)
    peer_motion_samples.erase(peer_id)
    boat_motion_samples.erase(peer_id)
    if boat_driver_peer_id == peer_id:
        _release_boat_driver()
    for damage_key in player_damage_timestamps.keys():
        if String(damage_key).begins_with("%d:" % peer_id):
            player_damage_timestamps.erase(damage_key)
    var peer_prefix := "%d:" % peer_id
    for hit_key in enemy_hit_timestamps.keys():
        if String(hit_key).begins_with(peer_prefix):
            enemy_hit_timestamps.erase(hit_key)
    for boss_name in boss_contributors.keys():
        var contributors: Array = boss_contributors[boss_name]
        contributors.erase(peer_id)
        if contributors.is_empty():
            boss_contributors.erase(boss_name)
        else:
            boss_contributors[boss_name] = contributors
    for boss_name in boss_damage_contributions.keys():
        var damage_by_peer: Dictionary = boss_damage_contributions[boss_name]
        damage_by_peer.erase(peer_id)
        if damage_by_peer.is_empty():
            boss_damage_contributions.erase(boss_name)
        else:
            boss_damage_contributions[boss_name] = damage_by_peer
    if remote_players.has(peer_id):
        var avatar: Node = remote_players[peer_id]
        if is_instance_valid(avatar):
            avatar.queue_free()
        remote_players.erase(peer_id)
    status_changed.emit("Player %d left the game" % peer_id)

func _on_connected_to_server() -> void:
    status_changed.emit("Connected to host | Multiplayer active")

func _on_connection_failed() -> void:
    disconnect_game(false)
    status_changed.emit("Connection failed. Check host IP, port and network.")

func _on_server_disconnected() -> void:
    disconnect_game(false)
    status_changed.emit("Host disconnected.")

func _build_network_panel() -> void:
    var layer := CanvasLayer.new()
    layer.name = "MultiplayerPanel"
    layer.layer = 20
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(14, 14)
    panel.custom_minimum_size = Vector2(286, 0)
    layer.add_child(panel)
    var stack := VBoxContainer.new()
    panel.add_child(stack)
    var title := Label.new()
    title.text = "ANIMEWORLD  |  MULTIPLAYER"
    stack.add_child(title)
    address_input = LineEdit.new()
    address_input.placeholder_text = "Host IP (e.g. 192.168.1.10)"
    address_input.text = "127.0.0.1"
    stack.add_child(address_input)
    var actions := HBoxContainer.new()
    stack.add_child(actions)
    host_button = Button.new()
    host_button.text = "HOST"
    host_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    host_button.pressed.connect(func(): host_game())
    actions.add_child(host_button)
    join_button = Button.new()
    join_button.text = "JOIN"
    join_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    join_button.pressed.connect(func(): join_game(address_input.text))
    actions.add_child(join_button)
    disconnect_button = Button.new()
    disconnect_button.text = "LEAVE"
    disconnect_button.pressed.connect(disconnect_game)
    actions.add_child(disconnect_button)
    status_label = Label.new()
    status_label.text = "Offline | Host or join a LAN game"
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(status_label)

func _update_status(message: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = message
