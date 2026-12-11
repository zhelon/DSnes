# DSnes: project context for Claude

## What this is
DSnes is a Flutter app for dual-screen Android handhelds. The main target is the AYN Thor: a 1920×1080 120 Hz AMOLED on top, a 1080×1240 60 Hz AMOLED below, and Android 13. A SNES game runs in RetroArch on the top screen. DSnes reads the game's RAM live and draws game-specific widgets on the bottom screen: DKC1/2/3 and ISS Deluxe (profiles scaffolded, addresses TODO).

The app is free and open source under GPLv3. Author: Sebastian Orrego / Sebappz (github.com/zhelon, ko-fi.com/sebappz). Package: `com.sebappz.dsnes`.

## Architecture (phase 1 = "Option B": RetroArch companion)
- **Memory** (`lib/core/memory/`): code reaches memory only through the `MemorySource` interface. `RetroArchUdpSource` speaks RetroArch network commands over UDP 127.0.0.1:55355. A future in-app libretro core (NDK + FFI, "Option A") will implement the same interface, and profiles must not change.
  - The reply format was checked in RetroArch `command.c` at v1.22.2 and at master; see the comment in `retroarch_protocol.dart` and docs/PLAN.md. Master dropped `crc32=` from `GET_STATUS` and added multi-range reads. Send only one range per request (≤1024 bytes).
  - Addresses are SNES bus addresses (WRAM `$7E0000–$7FFFFF`). The `READ_CORE_RAM` fallback uses RetroAchievements space (WRAM at 0).
- **Two Flutter engines**:
  - Top: `main()` in `lib/main.dart`. Route `/` is the game library (`lib/library/`); `/settings` (`lib/settings/`) holds settings, the connection probe and the bottom-screen toggle. The top engine owns the persisted settings (get_storage) and loads `ProfileRegistry` to mark compatible games.
  - Bottom: `bottomScreenMain` (`@pragma('vm:entry-point')`, must stay in `lib/main.dart`) calls `lib/bottom/bottom_main.dart`. It runs in a separate isolate, so it initialises GetX and translations again. It receives `AppConfig` JSON as an entry-point arg, then later through `config` calls on `com.sebappz.dsnes/bottom`. The bottom engine does the RAM polling (`ProfileEngine`).
- **Native** (`android/app/src/main/kotlin/com/sebappz/dsnes/`), plain Kotlin with no third-party presentation package:
  - `BottomScreenController` picks the display (`DISPLAY_CATEGORY_PRESENTATION`, else any non-default display), owns the second engine and relays config.
  - `BottomScreenPresentation.kt` holds the two window hosts. Both use `FLAG_NOT_FOCUSABLE | FLAG_NOT_TOUCH_MODAL | FLAG_KEEP_SCREEN_ON`, so RetroArch keeps focus and the gamepad:
    - `BottomScreenPresentation` is a real `Presentation`, used in activity mode.
    - `BottomOverlayWindow` is a `TYPE_APPLICATION_OVERLAY` window added via `createWindowContext`, used in service mode. A Presentation can't change its window type ("Window type mismatch").
  - `BottomScreenService` is the foreground service that hosts the overlay window, so the bottom screen survives the activity stopping.
- **Library** (`lib/library/`, native `LibraryBridge.kt` on `com.sebappz.dsnes/library`): SAF folder picker (persisted grant, doc id mapped to a filesystem path), scan of .sfc/.smc/.zip (zip inner ROM name read natively), RetroArch launch by explicit intent. `CoverMatcher` is pure, tested logic (No-Intro names, region scoring); `CoverService` caches covers under the app cache dir.
- **RetroAchievements** (`lib/core/retroachievements/`, `lib/bottom/achievements_*`): read-only Web API client (username plus web API key, never a password). RetroArch awards the achievements. The library hashes ROMs like rcheevos (`RomHash.kt`, JVM test `RomHashTest` with rcheevos vectors; run `cd android && ./gradlew :app:testDebugUnitTest`) and writes `rom_hashes.json` in the app support directory. The bottom engine looks up the hash by GET_STATUS name, else matches the running ROM name, to the SNES game list (cached in the get_storage container `dsnes_ra`) and shows an Achievements tab. Never log the key. It is stored encrypted by `SecretStore` (Kotlin, channel `com.sebappz.dsnes/secrets`, AES-GCM key in the Android Keystore) and never in get_storage: persist with `AppConfig.encodeForStorage()`. `encode()` (with the key) is only the in-memory relay to the bottom engine.
- **Per-game core / mods**: core overrides are stored in get_storage `coreOverrides`, keyed by content URI. The scan reports same-name `.ips/.bps/.ups` (soft patches) and `.msu` (MSU-1).
- **Controls** (`lib/controls/`, native `GamepadBridge.kt` on `com.sebappz.dsnes/input`): `ControlsMapping` (pure, tested) maps SNES buttons to Flutter logical key ids. `ControlsService` watches `HardwareKeyboard`, captures keys for reassignment and persists the mapping (get_storage `controls`). `ControlsShortcuts` (in `GetMaterialApp.builder`) turns the mapping into focus and navigation intents for the top app. It does not change RetroArch's buttons.
- **In-app emulator** (phase 5.0, experimental): bsnes is a git submodule at `third_party/bsnes`, built by `android/app/src/main/cpp/CMakeLists.txt` and linked statically with the JNI frontend `dsnes_emu.cpp` into `libdsnes_emu.so`. `EmulatorActivity.kt` runs it on the top display, started by `playInternal` on the library channel. All libretro calls happen on the emulation thread (libco). There is no audio yet. Do not edit the submodule; read WRAM via `SuperFamicom::cpu.wram` from the frontend.
- **DEV tools** (bottom screen, DEV mode): Hex / Search / Pinned tabs. `RamSearch` (`lib/core/memory/ram_search.dart`) is pure, tested logic. `RamToolsController` does the snapshots, live values and pins (get_storage container `dsnes_dev`). The bottom window has no keyboard, so use buttons, not text fields. Copying goes through the native `copyText` call on `com.sebappz.dsnes/bottom`.
- **Profiles**: addresses go in `assets/profiles/<game>.json` and the widget in `lib/profiles/<game>/`; they are registered in `ProfileRegistry`. Registry order matters (first match wins). DKC panels share widgets in `lib/profiles/common/dkc_widgets.dart`. `test/profiles_test.dart` checks detection by name, that no address is confirmed without a source, and that every panel renders without overflow in all 4 languages. Detection uses crc32 and/or file name. A watch can be an array (`count`, `stride`; values `<id>.<i>`), and a profile can have `constants` (e.g. pitch bounds) that follow the same TODO rule as addresses. Nearby addresses are merged into block reads (`BlockPlanner`). Polling runs at about 10 Hz.

## Rules
- **State management**: GetX only (`GetxController`, `.obs`/`Obx`, a binding per screen, `GetxService` for global services). No `setState` except in trivial widgets.
- **i18n**: every visible string goes through GetX translations in en/es/fr/pt (`lib/i18n/*.dart`, `.tr` / `.trParams`). That includes the bottom screen, profile widgets and native notification text (sent translated from Dart). Add every new key to all four files; `test/translations_test.dart` enforces key and placeholder parity. Game names and in-game terms (KONG, DK Coin, Kremkoins…) stay as in the original.
- **No ROMs** in the repo, assets or tests.
- **Naming**: never use "Nintendo" or "Super Nintendo" in the app's name.
- **Never invent RAM addresses.** Without a verifiable source (RetroAchievements code notes, Data Crystal, TCRF), write `"address": "TODO"` and put the proposed source in `source`. Addresses are confirmed with the DEV RAM viewer on a real game.
- **Emulator cores (phase 5)**: only GPL-compatible ones (bsnes, Mesen2). Never link Snes9x, whose non-commercial license conflicts with GPL.
- Small, descriptive commits.

## Commands
```sh
flutter analyze && flutter test
(cd android && ./gradlew :app:testDebugUnitTest)   # Kotlin unit tests (RomHash)
flutter build apk --debug
adb shell settings put global overlay_display_devices 1080x1240/320   # fake 2nd screen on emulator
```
