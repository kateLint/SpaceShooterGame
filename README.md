# SpaceShooterGame (iOS)

An arcade vertical shoot 'em up built with Swift + SpriteKit. Drag the ship to move, long‑press to fire, dodge enemies, and climb the score. Minimal MVP structure so you can iterate fast with code or drop‑in assets.

## Requirements
- Xcode 16.4+
- iOS 15+ target
- Swift 5.9+

## Run
1. Open `SpaceShooterGame.xcodeproj` in Xcode.
2. Select the `SpaceShooterGame iOS` scheme.
3. Build & run (Cmd+R) on Simulator or device.

## Controls
- Drag: move the ship.
- Long‑press on the ship: start auto‑fire. Release to stop.
- Lives: 3 per run. Colliding with an enemy removes 1 life.
- Game Over: tap “Play Again” to restart the run.

## Current Gameplay
- Parallax starfield background with subtle nebulas.
- Player ship with banking tilt and thruster glow tied to movement speed.
- Enemies (ships/rockets/asteroids) spawn from the top and move downward.
- Score +1 per enemy destroyed.
- Level increases with score and slightly speeds up spawn rate.
- At the start of each new level, an Aid pickup (life supply) drops.
- Weapon power‑ups: X2/X3/X4 patterns (10s each), Bomb clears enemies.
- X4 now fires 4 bullets from the ship (two per side).
- Game over appears as a modal popup with final score and a “Play Again” button.

## Assets
Image sets live in `SpaceShooterGame Shared/Assets.xcassets`.

Precreated groups:
- `Spaceship/` — player ship artwork
- `Enemies/` — enemy ships/rockets (e.g., `enemy1`, `enemy2`)
- `Asteroids/` — asteroid images (optional)

Naming used by code:
- Player ship: prefers `Spaceship` image set; falls back to a procedural ship if missing.
- Enemies: spawner randomly picks `enemy1` or `enemy2`; falls back to procedural if missing.

Add your images:
1. In Xcode, open `Assets.xcassets`.
2. Drag PNGs into the right group to create Image Sets.
3. Name sets exactly as referenced (e.g., `Spaceship`, `enemy1`, `enemy2`).
4. Run.

## Key Files
- `SpaceShooterGame iOS/GameViewController.swift` — boots the SpriteKit scene.
- `SpaceShooterGame Shared/GameScene.swift` — loop, input, HUD, spawning.
- `SpaceShooterGame Shared/Core/PlayerShip/PlayerShipNode.swift` — player visuals & firing.
- `SpaceShooterGame Shared/Core/Enemies/EnemyNode.swift` — enemy node (assets/procedural).
- `SpaceShooterGame Shared/Core/Systems/CollisionSystem.swift` — bullet/enemy & enemy/player contacts.
- `SpaceShooterGame Shared/Core/Background/StarfieldNode.swift` — starfield + nebulas.

## Customize Quickly
- Enemy sizes: `GameScene.spawnRandomEnemy()` scale range.
- HUD offsets: safe‑area positions in `GameScene.didMove(to:)`.
- Scoring: `addScore(_:)`.
- Lives/game over: `playerHit()` and `gameOver()` (popup via `showGameOverPopup()`).
- Restart: “Play Again” button handled in `touchesBegan` → `restartGame()`.

## Roadmap Ideas
- More formations and elite behaviors; turret telegraphs.
- Additional power‑ups (shield, missiles), re‑introduce combo/ultimate if needed.
- Boss with multi‑phase behavior.
- Audio + haptics; persistent best score/settings.

## Today’s Changes
- Implemented a polished game‑over popup (dim background, panel, final score, “Play Again”).
- Renamed restart UI to “Play Again”.
- X4 weapon pattern now emits 4 bullets from the ship (two each side).
- Aid pickup now drops at the start of every new level.
- Cleaned up legacy/unused code: removed `ComboSystem`, `LevelSystem`, `UltimateSystem`, `DashSystem` and deprecated restart UI.

## Troubleshooting
- Red “X” instead of textures: ensure Image Set names match code exactly (no folder prefixes). Use `enemy1`, `enemy2`, `Spaceship`.
- Simulator can differ from device performance; verify on hardware.

## License
For personal/project use. Replace with your preferred license if publishing.
