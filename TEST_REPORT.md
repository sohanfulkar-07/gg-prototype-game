# SwordStrike — Comprehensive QA & Live Device Test Report (`v5.6.1`)

## 1. Automated Verification Suites (Godot `4.7.2.stable`, Post-Final Edits)
All suites ran against the final `v5.6.1` codebase on Windows (`Godot_v4.7.2-stable_win64.exe`, `NVIDIA GeForce RTX 4060 Laptop GPU` GL Compatibility / headless):

| Suite | Scope Verified | Exit Code | Result Output |
| --- | --- | ---: | --- |
| `verify_full_game_flow.gd` | Atomic `.tmp` save + `.bak` corruption recovery + value clamping, 4-mode Hub & New Game confirm, `ShopDialog` double-tap guard, Enemy archetype AI & stunned-hitbox cancellation, `FinalBoss` Phase 2 Enrage & reveal cleanup, Town/Missions 1–3/Boss/Ending/Zombie scene loading, `PerformanceManager` preset persistence | `0` | `FLOW PASS [21-22]: FULL_GAME_FLOW_PASS` |
| `verify_gameplay.gd` | Movement, floor grounding, enemy grounding, mission clear signals in `mission_1_forest.tscn`, `mission_2_ruins.tscn`, `mission_3_dungeon.tscn`, `final_boss_arena.tscn` | `0` | `GAMEPLAY PASS [final_boss_arena.tscn]: player_grounded=true, boss_grounded=true` |
| `verify_performance_system.gd` | `SettingsModal` Graphics tab, Battery Saver (`30 FPS`, `0.75` scale, no MSAA), Balanced (`45 FPS`), Performance (`60 FPS`), persistence | `0` | `PERF_SYSTEM_PASS` |
| `verify_zombie_wasteland.gd` | `ZombieModeLanding` rifle tier upgrade & coin deduction, `ZombieWastelandArena` overlook deployment, scope toggle (`2.8x`/`5.2x`), shooting & kills | `0` | `ZOMBIE_WASTELAND_PASS` |
| `verify_hub_modes.gd` | MainMenu 3D Hero showcase, 4 left-side mode cards (`adventure`, `zombie`, `future_01`, `future_02`), CTA & locked-mode panels | `0` | `HUB_MODES_VERIFICATION_PASS` |
| `verify_ecosystem.gd` | 20 wildlife species database, open-world spawning, Beastmaster crafting & hunt quests | `0` | `VERIFY_ECOSYSTEM: ALL CHECKS PASSED (0 failures)` |
| `verify_combat_vfx.gd` | Miss isolation, combo slash VFX, light/crit hit sparks, Power Strike AoE, `mission_2_ruins.tscn` combat damage (`30 -> 15 HP`) | `0` (re-run) | `ALL COMBAT VFX CHECKS PASSED` |

*(Note: During the initial sequential batch run, `verify_combat_vfx.gd` printed `ALL COMBAT VFX CHECKS PASSED` and then exited `-1073741819` during Windows shutdown cleanup; re-running `verify_combat_vfx.gd` exited cleanly with `0`.)*

---

## 2. Resource & Headless Import Verification
- **`res://` Reference Integrity:** `BROKEN RES PATHS: 0` across all `42` `.tscn` scenes and `50` `.gd` scripts.
- **Headless Import (`--headless --path . --import --quit`):** Exited `0` with zero missing-dependency or duplicate-`project.godot` scanner warnings (`Mobile_RPG/.gdignore` and nested `gg-prototype-game/.gdignore` active).

---

## 3. APK Packaging & Metadata Verification
- **Command:** `Godot_v4.7.2-stable_win64.exe --headless --path . --export-debug Android Builds/Android/SwordStrike_v5.6.1_debug.apk` -> `EXPORT EXIT=0`.
- **Artifacts:**
  - `Builds/Android/SwordStrike_v5.6.1_debug.apk`: `58,702,642` bytes
  - `build/android/SwordStrike_v5.6.1_debug.apk`: `58,702,642` bytes
- **`aapt2 dump badging` Verification:**
  - `package: name='com.sohanfulkar.swordstrike' versionCode='50601' versionName='5.6.1'`
  - `application-label:'SwordStrike'`
  - `minSdkVersion:'24'`, `targetSdkVersion:'36'`
  - `native-code: 'arm64-v8a' 'armeabi-v7a'`

---

## 4. Live Physical Android Device Testing (`CPH2717`, ADB `6H99AIUG9DHYXGR8`)
- **Device:** OPPO / OnePlus `CPH2717` (`CPH2717IN`, display `1080x2392`, GPU `ARM Mali-G615 MC6` running `OpenGL ES 3.2`).
- **Live Checks Executed & Visually Verified via ADB `screencap`:**
  1. **Install & Cold Launch (`install -r` -> `monkey`):** Exited `Success`; loaded existing device save cleanly (`SaveManager: Game loaded successfully. Level: 2 Coins: 568`); Main Hub displayed `v5.6.1 • SwordStrike • Godot 4.7.2`, 4 mode cards, Lv.2 Champion / 568G, and Valenor Hero (`phone_v561_hub.png`).
  2. **Settings Modal Navigation (`input tap 1670 60`):** Opened tabbed `SETTINGS` overlay (`AUDIO`, `GRAPHICS`, `GAMEPLAY`, `CONTROLS`) cleanly centered on landscape screen (`phone_v561_settings.png`).
  3. **Live Adventure Town 3D Session (`ENTER ADVENTURE` -> `res://scenes/town/town.tscn`):** Rendered full Town & HUD (`LV.2`, `Steel Sword`, `568`, `115/115 HP`, Objective banner, Bestiary button, Minimap, Virtual Joystick, Roll/Jump/Skills/Attack controls, NPCs, Town portal, stylized trees & lighting) (`phone_v561_town.png`).
  4. **Zombie Mode Selection & Staging Screen (`tap 280 440` -> `tap 2040 1005`):** Switched showcase to Zombie Mode (`phone_v561_zombie_staging.png`) and entered `LAST HOPE: WASTELAND OUTPOST` (`Best Wave Survived: Wave 6`, `Total Undead Eliminated: 79`, `High Score: 11350`, `Shared Gold Reserve: 568 G`) (`phone_v561_zombie_camp.png`).
- **Live Memory & Thermal Telemetry (`dumpsys meminfo` & `dumpsys thermalservice` during Town 3D load):**
  - `TOTAL PSS: 482,195 KB` (`~470.9 MB`), `TOTAL RSS: 478,664 KB`, `Native Heap: 102,384 KB`
  - `Thermal Status: 1` (`BATTERY=35.2°C` status 0, `shell_skin=36.0°C` status 0, `SKIN=37.897°C` primary / `52.027°C` secondary sensor, `CPU/GPU=72.1–77.8°C` status 0). Zero crashes or ANRs in `logcat`.
