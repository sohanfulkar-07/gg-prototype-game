# SwordStrike — Performance & Thermal Baseline (`v5.6.0` -> `v5.6.1`)

## 1. Profiling Methodology
- **Engine:** Godot `4.7.2.stable` (`GL Compatibility`, `Jolt Physics`).
- **Automated Scene Profiler:** `baseline_profiler.gd` (`1280x720`, 60-frame capture per scene across all 8 game scenes).
- **Physical Android Device:** `CPH2717` (MediaTek Dimensity `mt6897`, `1080x2392` 120 Hz capable panel, ThermalHAL AIDL 3 active) tested via USB ADB (`screencap`, `dumpsys meminfo`, `dumpsys thermalservice`, `logcat`).

---

## 2. Scene Rendering Metrics (Before vs. After `PerformanceManager` Optimization)

| Scene | Pre-Opt Draw Calls | Post-Opt Draw Calls | Draw Call Change | Pre-Opt Shadow Meshes | Post-Opt Shadow Meshes | Pre-Opt Mem | Post-Opt Mem |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `MainMenu` | 1,403 | 1,343 | -4.3% | 430 | 402 | 86.0 MB | 87.1 MB |
| `Town_OpenWorld` | **9,099** | **3,859** | **-57.6%** | **5,215** | **1,512** (-71.0%) | **152.9 MB** | **133.6 MB** (-19.3 MB) |
| `Mission1_Forest` | **4,335** | **1,998** | **-53.9%** | **1,528** | **443** (-71.0%) | 122.1 MB | 112.7 MB |
| `Mission2_Ruins` | 2,093 | 1,774 | -15.2% | 578 | 488 | 116.4 MB | 111.5 MB |
| `Mission3_Dungeon` | 1,815 | 1,669 | -8.0% | 506 | 464 | 116.1 MB | 111.3 MB |
| `BossArena` | 1,046 | 971 | -7.2% | 245 | 233 | 114.5 MB | 109.8 MB |
| `ZombieStaging` | 49 | 49 | — | 0 | 0 | 110.7 MB | 105.4 MB |
| `ZombieArena` | 907 | 842 | -7.2% | 204 | 160 | 115.8 MB | 111.4 MB |

- `Town_OpenWorld` primitives reduced from **1,551,647 -> 832,958 (-46.3%)**, rendered objects reduced from **8,829 -> 4,029 (-54.4%)**, and `FountainCoreLight` OmniLight cubemap shadow passes reduced from **1 -> 0 (-100%)**.

---

## 3. Connected Android Device (`CPH2717`) `v5.6.0` Live Baseline
- **Boot & Save Load:** `SaveManager: Game loaded successfully. Level: 2 Coins: 568`
- **ThermalHAL Status (`dumpsys thermalservice`):** Status `0` (normal; `SKIN=36.99°C`, `BATTERY=35.8°C`, `CPU/GPU=75.18°C` peak sensor envelope).
- **v5.6.1 Re-Verification Target:** Live `v5.6.1` APK install, touch navigation across Main Menu -> Adventure/Town -> Zombie Mode -> Settings, plus fresh `dumpsys meminfo` and `dumpsys thermalservice` capture.
