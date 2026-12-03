# AnimeWorld3D

An original 3D anime-inspired action RPG prototype for Godot 4, targeting Android.

## Prototype
- Four explorable regions: tropical Starter Island, snowy Frost Island, volcanic Volcano Island, and floating Sky Island, connected by glowing travel portals
- A controllable wooden sailboat waits off Starter Island; approach and press F or mobile TALK to board, steer with the movement controls, and press F/TALK again to disembark
- Ocean travel includes a roaming 420-HP Sea Beast that only hunts while the player is sailing; defeat it for 400 XP, 250 coins, and a Sea Scale
- Frost Island features a snow-covered plateau, ice-pine forest, crystal formations, a frozen shrine, four tougher Frost Raiders, and the 500-HP Frost Emperor boss
- Volcano Island is connected to Frost Island by glowing portals and features a basalt plateau, sloped volcanic mountain, glowing lava crater and flows, ember pillars, five tougher Ember Raiders, and the 650-HP Fire Emperor boss
- Sky Island is a floating cloud-stone plateau reached through a high-altitude portal; it features hanging rock shards, luminous sky crystals, a rune shrine, side platforms, five Cloud Raiders, and the 800-HP Sky Dragon boss
- Defeating the Sky Dragon awards 800 XP, 600 coins, and a Sky Core; consume the Sky Core in the inventory to permanently unlock Sky Nova (135 damage, 10m radius, 60 energy, 17-second cooldown)
- Defeating the Fire Emperor awards 650 XP, 450 coins, and a Flame Core; consume the Flame Core in the inventory to permanently unlock Fire Nova (115 damage, 9m radius, 50 energy, 15-second cooldown)
- Frost Emperor uses a telegraphed 9m ice slam that hits every player caught in its radius, stronger melee attacks with a longer visible windup and dodge window, a proximity boss HUD, and rewards 500 XP, 300 coins, and a Frost Crown
- Frost Crown unlocks Glacier Nova permanently: 95 damage in an 8m radius, 45 energy, and a 14-second cooldown; the ability is saved and has a dedicated touchscreen HUD button
- Glacier Nova unlocks a summonable Ice Dragon companion: it follows the player for 25 seconds, attacks the nearest enemy for 35 damage every 2.4 seconds within 13m, and has a 45-second summon cooldown
- Procedurally generated starter island, trees, lighting, and an Island Guide NPC
- First persistent quest: speak to the Island Guide, defeat three Raiders, then return for 100 XP and 75 coins
- Third-person player controller with camera-relative movement (WASD / arrow keys), orbit camera, and adjustable pitch
- Jump, two unlockable weapons, three-hit combo attacks, and an original elemental burst ability
- Three starter-island raiders with chase AI that retargets the nearest active co-op player, telegraphed melee attacks, and health
- Island Overlord boss with 300 HP, a boss health HUD, nearest-player co-op targeting, telegraphed ground slam that hits every player caught in its radius, and heavy melee attacks with a visible windup and dodge window
- Boss rewards: 250 XP, 150 coins, and one Overlord Core
- Defeating the boss unlocks the Overlord Core item; consume it from the inventory to unlock Overlord Nova (70 damage, 8m radius, 40 energy, 12s cooldown)
- Boss slam warning ring expands to the actual 7m damage radius, with a persistent victory reward screen after defeat
- Stylized raider models with overhead health bars, hit flashes, readable attack windups that give players a dodge window, strike/recovery animation, and defeat animation
- Procedural anime-inspired adventurer with hair, outfit, face details, and a basic run cycle
- Player health, enemy damage, and area-of-effect elemental attacks
- Player defeat flow: movement and combat pause on zero HP, then the player respawns at Starter Island after a 4-second delay with restored HP and energy
- Energy regenerates over time; sprinting is faster but drains energy, while Dash spends 18 energy and has a 1-second cooldown
- Character progression with XP, level-ups, and increasing maximum health/energy
- Raider defeat rewards: 25 XP and 5 coins per enemy
- Coin counter and inventory panel (press I), with usable Small Potions that restore 40 HP
- Heavy Blade shop unlock (100 coins), weapon switching, and distinct damage/cooldown profiles
- Raiders have a 35% chance to drop a Small Potion on defeat
- Local progression save: level, XP, coins, health/energy, inventory, weapon unlock/equip state, and Overlord, Glacier, Fire, and Sky Nova unlocks are saved every 10 seconds and when the app is paused or closed
- ENet multiplayer: in-game HOST/JOIN/LEAVE panel, up to 12 client slots, peer join/leave status, and smoothed remote-player position/facing/health labels
- LAN connection flow: host starts the session on UDP port 24560; other devices join using the host device's local IP address

This is an original project inspired by the broad anime-adventure RPG genre. It does not use Blox Fruits branding, maps, models, artwork, or proprietary code.

## Run
1. Install Godot 4.3 or newer.
2. Import this repository as a project.
3. Press F5 to run.

## Multiplayer (LAN prototype)

1. Start the game on the host device and press **HOST**.
2. On another device on the same Wi-Fi network, enter the host device's local IPv4 address and press **JOIN**.
3. Use **LEAVE** to disconnect. The default ENet port is UDP 24560.

Player presence, movement, and HP are synchronized at the current state-update rate; remote avatars show a defeated state when their reported HP reaches zero and return to normal appearance after respawn. This is visual/state replication only: player HP is still reported by each client, not authoritatively simulated by the host. The host now enforces a minimum 4-second defeated interval for remote players before accepting a positive HP report, and clears this timer when a peer disconnects. This validates the respawn delay, but does not yet validate the damage source or make player combat fully server-authoritative. Standard Raider-family attacks are checked by the host, which applies enemy HP changes and broadcasts shared health/death. The player who lands the defeating hit receives that enemy's XP, coins, quest progress, and possible potion drop.

The Island Overlord, Frost Emperor, Fire Emperor, and Sky Dragon use host-validated damage, shared boss HP/death state, and proportional co-op rewards based on each player's share of total boss damage; the highest-damage contributor receives the unique boss item. The host also enforces a per-player, per-enemy hit interval and clears disconnected players from combat contribution tracking. Boss AI and incoming boss attacks are still simulated locally and are not yet fully authoritative or synchronized. Player defeat and respawn currently run locally on each device; synchronized server-authoritative player HP and PvP are future work. PvP, matchmaking, relay servers, internet NAT traversal, and full anti-cheat remain future work. Playing across the public internet may require router port forwarding or a dedicated server.

## Controls
- WASD / arrow keys: move
- Space: jump
- Left mouse / J: attack
- E: elemental burst
- R: Overlord Nova (after unlocking it with the Overlord Core)
- T: Glacier Nova (after unlocking it with the Frost Crown)
- Y: Fire Nova (after unlocking it with the Flame Core)
- U: Sky Nova (after unlocking it with the Sky Core)
- G: Summon Ice Dragon (after unlocking Glacier Nova)
- Boss fights: approach the Island Overlord on the far side of the starter island, Frost Emperor near the frozen shrine, Fire Emperor at the Volcano Island altar, or Sky Dragon at the Sky Island rune shrine
- Boss health bars appear when you approach the corresponding boss
- I: open/close inventory
- K: switch between unlocked weapons
- Shift: sprint
- Q: dash
- Hold right mouse button and move mouse: orbit camera
- F: interact with nearby NPCs and quest givers
- Walk into the glowing island portals to travel between Starter Island, Frost Island, Volcano Island, and Sky Island
- Approach the sailboat off Starter Island and press F to board; use WASD/arrow keys or the mobile directional pad to steer
- Press F again or mobile TALK to disembark; beware of the Sea Beast in open water
- Android: drag in the upper-right screen area to orbit the camera
- HUD buttons: purchase Heavy Blade for 100 coins and switch weapons
- Android touchscreen: SWAP button switches between unlocked weapons
- Android touchscreen: Glacier Nova button unlocks with the Frost Crown and then activates the ice ability
- Android touchscreen: Fire Nova button activates the fire ability after consuming the Flame Core
- Android touchscreen: Sky Nova button activates the wind ability after consuming the Sky Core
- Android touchscreen: SUMMON ICE DRAGON calls the companion after Glacier Nova is unlocked
- Android touchscreen: TALK boards or leaves the sailboat when close to it
- Android touchscreen: responsive directional pad, attack, power, jump, weapon swap, Overlord Nova, hold-to-sprint, Dash, and TALK buttons; controls resize on orientation or viewport changes
- Android camera: drag the upper-right play area to rotate the third-person camera; touch gestures over UI buttons are excluded from camera input
- Android touch safety: movement and sprint inputs are released automatically when the app is paused or loses window focus
- Android HUD: rounded, high-contrast touch buttons with distinct movement/action styling

## Multiplayer status
The current LAN prototype synchronizes player presence and movement. Standard Raider-family enemy attacks are host-validated and their HP/death state is shared. Boss damage and HP/death are host-validated and synchronized; connected players who land at least one valid hit receive the full boss reward. Boss AI and incoming boss attacks are not yet authoritative, and PvP remains future work.

## Graphics quality
- In-game GRAPHICS menu provides Ultra, High, Balanced, and Performance presets.
- The selected preset is saved locally; presets scale 3D resolution, anti-aliasing, and directional shadows to balance image quality, frame rate, and device heat.

## Android
An Android debug-APK GitHub Actions workflow is available for manual runs and relevant project changes. If it succeeds, download the `AnimeWorld3D-Android-debug` artifact from that workflow run (retained for 7 days). This is a debug build, not a release-signed APK; install it on physical devices and complete the checks in [Build and Test](docs/BUILD_AND_TEST.md) before treating it as release-ready. No physical-device test report is claimed yet.


### Multiplayer packet validation

The host also rejects duplicate or out-of-order player-state packets using per-peer sequence numbers; sequence state is cleared on disconnect. This is replay/stale-packet protection, not full movement or health authority; clients still originate their own position and HP reports.


### Multiplayer movement validation

The host rejects remote movement reports containing non-finite coordinates/rotation, positions outside a 1,000-unit world radius, or movement exceeding a time-scaled 22-unit/second envelope plus a 2-unit network allowance. Accepted rotations are normalized before broadcast. Per-peer movement samples are cleared on disconnect. This is a basic sanity check rather than full authoritative physics: it does not prove collision validity or prevent every carefully timed teleport/speed exploit.


### Server-validated incoming player damage

Enemy, Island Overlord/Frost Emperor, Fire Emperor, and Sky Dragon attacks now request player damage through `NetworkManager`. In LAN multiplayer, the host checks the requesting peer's replicated avatar, resolves the named enemy/boss on the host, verifies attacker-to-player distance, caps damage/range, and applies a per-peer/per-attacker 500 ms rate limit. The host applies damage locally or sends a reliable damage event to the target client. Offline play continues to call the normal local damage path. This is an initial server-validated damage pipeline; enemy AI simulation and player health persistence are not yet fully server-authoritative. The host also derives incoming damage caps from the authoritative source group (8 damage for regular enemies, 42 for bosses), rejects attacks from defeated sources, applies a 1-second per-player/per-source cooldown, and uses a server-defined distance envelope (2.6 units for regular enemies; 12 units for bosses) rather than trusting the client's requested range.


Remote multiplayer player HP is now tracked by the host: accepted damage subtracts from the host-held value, client state updates cannot restore HP during play, defeated players remain at 0 HP for the server-enforced respawn delay, and the host restores the tracked respawn HP before accepting the revived state. This remains an early LAN implementation; the initial HP ceiling is seeded from the joining player's first reported health and still needs a fully trusted character-progression/stat initialization flow.


Multiplayer reward delivery is bounded on the host and again at the receiving client: XP and coin grants are capped at 1,000 per award, and item rewards are restricted to the game's known reward-item allowlist. This hardens reward payloads, but player progression is not yet fully persisted and recalculated by a dedicated authoritative account service.


The host also rejects remote movement updates while a peer is in the server-enforced 4-second defeated state, preventing a defeated avatar from continuing to move during its respawn lock.


The server-side reward item allowlist includes the Sea Beast's `Sea Scale` drop as well as the boss cores, Frost Crown, and Small Potion. The Sea Beast's current defeat/reward flow is still local to each game instance and is not yet a server-authoritative multiplayer encounter.


The Sea Beast now exposes network health and accepts the same host-validated enemy-damage flow as other enemy-group targets. In LAN sessions, its defeat reward (400 XP, 250 coins, one Sea Scale) is granted by the host to the peer credited with the defeating hit; health/defeat state is broadcast to clients. The Sea Beast's movement and target-selection AI are still locally simulated, so its full encounter is not yet server-authoritative.


Sea Beast AI simulation now runs on the host in LAN multiplayer. The host periodically broadcasts its position and facing; clients interpolate toward that state and do not independently run target selection or attack logic. This is movement replication, not a full authoritative boat/remote-player targeting system: the host currently selects targets from its locally available player nodes, and remote boat occupancy is not yet replicated.


Multiplayer player-state packets now include the boolean boat-occupancy state. The host can select a replicated remote avatar marked as boating as a Sea Beast target, and its attacks use the existing remote-avatar damage path. Boat transforms themselves are not yet replicated as independent entities; the remote avatar position is used as the encounter target.

Sea Beast attacks against remote boaters now pass through the existing host-side player-damage validation path, including range checks, damage caps, per-target cooldowns, and server-held health updates. This still uses the replicated avatar position as the boat encounter position; full boat entity replication and multi-rider boats remain future work.


LAN sailboat state now syncs position, heading, and speed at 10 Hz. Clients send state only while aboard; the host checks sender boat occupancy, finite values, world bounds, distance to the replicated player avatar, and speed limits before relaying. Clients interpolate toward host-approved boat state. This is still client-reported transform replication rather than fully server-simulated steering/input, and the prototype has one shared StarterSailboat per world.

The host now also checks each remote boat update against that peer's previous accepted boat position and heading, using elapsed server time, the boat's speed envelope, and a bounded turn-rate allowance. Stale updates, implausible displacement, and abrupt heading changes are rejected; the movement sample resets when the peer leaves the boat or disconnects. This is an additional sanity layer, not full server-authoritative steering: clients still submit boat transforms, and the shared boat/driver model remains a prototype limitation.

### Host-authoritative sailboat steering

LAN clients now send a bounded steering direction rather than submitting boat position, heading, or speed. The host validates that the sender is currently aboard, assigns a single active driver, simulates boat acceleration/turning/movement on its physics tick, and broadcasts the resulting transform for client interpolation. The driver is released when a remote player disembarks or disconnects. This is a meaningful authority improvement, but boarding approval is still initiated locally and the one-driver/one-shared-boat model needs in-game multiplayer testing before it can be considered complete.

### Multiplayer progression reward safeguards

Combat XP, coins, and item drops for multiplayer now flow through the host-issued reliable reward RPC and a single bounded reward-application method. Client-side calls to the ordinary XP, coin, and item-award helpers are gated while connected, while offline play and host-side progression retain their normal behavior. The one-time island quest completion reward is preserved locally for clients. Important limitation: this is not yet a fully server-owned player profile—saved starting stats, quest completion, inventory consumption, and persistence remain client-side and require a later authenticated profile/quest protocol.

### Save-data validation

Loading a local save now bounds the player level and XP, derives maximum health/energy from level instead of trusting edited save values, caps stored coins, and accepts only the game's known inventory item names with numeric counts capped at 9,999. This hardens malformed or manually edited local save files; it is not cryptographic anti-cheat and does not replace server-owned persistent profiles.

### Multiplayer transaction safety

Until a server-owned inventory and currency transaction protocol is available, clients cannot locally purchase the Heavy Blade or consume potions/cores/crowns to unlock abilities while connected to a remote host. Offline play and the host remain available. This deliberately fails closed rather than trusting client-side coin/item balances; full multiplayer shop and item use require authoritative server-side balance and inventory state.

### Inventory grant validation

The shared inventory grant method now accepts only the existing game-item allowlist, rejects non-positive or oversized grant amounts, and prevents stacks from exceeding 9,999. This protects local/offline inventory operations and the host reward-application path from accidental unknown-item or overflow grants. It does not make client inventory authoritative or provide persistent server accounts.

Ability unlock requests are additionally rate-limited per connected peer (350 ms between attempts) to reduce reliable-RPC spam; the limiter is cleared when that peer disconnects.

Remote multiplayer dash is host-approved: the host checks a per-peer 1-second cooldown, charges 18 energy from the same session ledger, derives dash direction from the replicated avatar facing, and only then confirms the dash to the client. Remote sprint drain and idle regeneration are now host-authoritative and share the session energy ledger used by Dash and elemental abilities.

Remote multiplayer ability energy is host-tracked in a per-session ledger: the server applies 16 energy/second regeneration up to 100, validates each Nova's fixed cost (40/45/50/60), rejects insufficient energy, and sends the confirmed balance to the client. Client-side energy regeneration is disabled while connected; offline/host energy behavior remains local. This session ledger resets on disconnect and is not yet linked to persistent level-based max-energy progression.

Elemental Nova activation requests are also checked by the host: only session-unlocked abilities are accepted, damage/radius/cooldown values come from a fixed server allowlist, and each peer has an independent server cooldown. Remote clients request one ability activation instead of submitting per-enemy damage values. Energy costs and regeneration are now charged by the host's shared per-session energy ledger; player movement physics and persistent level-based energy remain future work.

### Host-authoritative ability unlocks

Remote LAN clients now request Overlord Nova, Glacier Nova, Fire Nova, and Sky Nova unlocks through a reliable host RPC. The host checks the exact core/crown required for each ability against that player's session item ledger, which is populated only by host-issued combat drops. The host consumes the item and records a one-time unlock before notifying the client. Client-side ability and inventory state changes only after a response from the host. Session item and unlock ledgers are cleared on disconnect; locally saved pre-session cores/crowns are not trusted for remote multiplayer unlocks. Offline play and the host retain local unlock behavior. Persistent server-owned profiles remain future work.

### Host-authoritative Small Potion use

Remote LAN clients now request Small Potion use through a reliable host RPC. The host accepts only potions earned as combat drops during the current session, checks the server-held player HP and maximum HP, consumes one session potion, and applies a capped 40-HP heal before replying. The client changes its health and local inventory only after a response from the host. Session potion counts start at zero and are cleared on disconnect; locally saved pre-session potions are intentionally not trusted by the remote multiplayer transaction flow. Offline play and the host retain local potion use. This is session-scoped validation, not a persistent server-owned inventory.

### Host-authoritative Heavy Blade purchase

In LAN multiplayer, remote clients now request Heavy Blade purchases through a reliable host RPC. The host maintains a per-session coin ledger from combat rewards, checks the 100-coin price and one-time unlock state, deducts the balance, and returns an authoritative purchase result. The client updates its local weapon unlock and displayed balance only after host approval. The session ledger starts at zero for each connection and is cleared on disconnect; locally saved pre-session coins are intentionally not trusted by this prototype's remote-shop flow. Other inventory transactions and persistent server profiles remain future work.


## Latest multiplayer hardening

The host now approves remote Dash requests before applying them. Each approved Dash consumes 18 points from the host's per-session energy ledger and is limited by a server-side 1-second cooldown; the dash direction is derived from the host's replicated avatar facing. The ledger is cleared when the peer disconnects. Remote sprint drain (7 energy/second), idle regeneration (16 energy/second), Dash, and elemental ability costs now share the host-held 0–100 session energy ledger. Energy corrections are sent to clients at a limited rate. Player movement physics is still not fully server-authoritative, and the session ledger is not a persistent player profile.

## Validation and release status

A GitHub Actions workflow now imports the project and performs a short headless main-scene smoke test with Godot 4.4.1 on pushes and pull requests. See [Build and Test](docs/BUILD_AND_TEST.md) for local, multiplayer, and Android release gates. The Godot 4.4.1 import and headless main-scene smoke test passed in GitHub Actions for code commit `3ebf64bb9bcc51fbf355acab4236991956cf9a9d`. This validates import/startup for that code snapshot, not full gameplay, multiplayer behavior, Android export, or device performance. No APK has been built or device-tested yet.


Remote sprint drain is now advanced by the host from the sprint flag in each accepted sequenced player-state update. The host applies the same 7 energy/second sprint drain and 16 energy/second idle regeneration used by the local controller, caps session energy at 100, and sends rate-limited energy corrections to the client. Dash and elemental abilities debit this same energy ledger, so the costs and sprint drain no longer use separate competing calculations. This remains session-only energy and does not yet make movement physics authoritative.


## Android export setup

An Android export preset named `Android` is now included in `export_presets.cfg` for landscape debug APK preparation (arm64-v8a, min API 24, target API 34). The project is capped at 60 FPS and uses a 60 Hz physics tick. The preset contains no release signing secrets. Matching Godot 4.4.1 Android export templates and configured Android SDK/JDK are still required before an APK can be exported.


- Co-op combat: the authoritative host targets connected remote players as well as the host player, and routes enemy/boss damage to the correct peer.

- Combat feedback: raiders and bosses flash briefly on confirmed hits, including health changes received through multiplayer state replication, so co-op damage is visually readable on each client.
