# SwordStrike — Master Development Roadmap

## Phase 1 — Repository Audit & Baseline Instrumentation (Completed)
- Create git backup branch (`backup/pre-master-polish`) and working branch (`feat/master-polish`).
- Silence nested duplicate subproject scanner warnings via `.gdignore`.
- Verify zero broken `res://` paths across all `42` `.tscn` scenes and `50` `.gd` scripts.
- Establish performance, memory, and device thermal baselines (`PERFORMANCE_BASELINE.md`).

## Phase 2 — Core Reliability, Save Integrity & UI Touch Fixes (v5.6.1)
- Harden `SaveManager` with atomic `.tmp` staging, automatic `.bak` backup creation, corrupted-JSON auto-recovery fallback, `save_version = 2` tagging, and clamped stat/currency sanitization.
- Add double-tap touch lock (`_purchase_locked`) to `ShopDialog` (`scripts/ui/shop_dialog.gd`).
- Update `README.md` to accurately reflect `v5.6.1` architecture, controls, modes, and tests.

## Phase 3 — Combat AI & Boss Encounter Polish (v5.6.1)
- Guard all deferred attack/hurt timers in `BasicEnemy` against invalid/stunned/dead state transitions, add spawn patrol & neighbor separation steering.
- Differentiate enemy archetypes:
  - `StrongEnemy`: lateral duelist strafing + double-strike combo cadence.
  - `EliteEnemy`: staggered `0.36s` glowing wind-up telegraph + `2.6m` heavy AoE ground slam.
- Upgrade `FinalBoss`:
  - Guard all deferred wind-up/slam/hurt timers against defeat/cinematic interrupts.
  - Add `0.32s` crouching glow telegraph prior to `_perform_dash_charge()`.
  - Add Phase 2 Enrage (`<= 50% HP`): crimson burst visual, faster movement & cooldown cadence.

## Phase 4 — Automated End-to-End QA & Live Android Device Testing (v5.6.1)
- Build and execute 22-step `verify_full_game_flow.gd` covering Main Menu -> New Game -> Save Recovery -> Town & Shop -> Missions 1–3 -> Final Boss Phase 2 -> Ending -> Continue -> Zombie Mode -> Settings Persistence.
- Re-run all 6 existing regression test suites (`verify_performance_system.gd`, `verify_zombie_wasteland.gd`, `verify_hub_modes.gd`, `verify_ecosystem.gd`, `verify_combat_vfx.gd`, `verify_gameplay.gd`).
- Build & sign `SwordStrike_v5.6.1_debug.apk` (`versionCode 50601`), verify APK metadata, install via ADB on `CPH2717` (`6H99AIUG9DHYXGR8`), verify live UI touch navigation, screenshots, `logcat`, `meminfo`, and `thermalservice`.

## Phase 5 — Final Documentation & Clean Git Delivery
- Populate `TEST_REPORT.md`, `KNOWN_ISSUES.md`, `VERSION_TRACKER.md`, and `FINAL_COMPLETION_REPORT.md` strictly from executed test & live device metrics.
- Commit clean `v5.6.1` changes on `feat/master-polish`.
