# DSnes

**Second-screen companion for SNES games on dual-screen Android handhelds.**

While a game runs in RetroArch on the top screen, DSnes uses the bottom screen to show extra, game-specific information read live from the game's RAM: KONG letters, DK Coins, bonus rooms, level progress, and later a full minimap for football games.

Main target: **AYN Thor**, which has a 1920×1080 120 Hz AMOLED on top, a 1080×1240 60 Hz AMOLED below, and runs Android 13. Any Android device with a second display should work.

Inspired by [gba-ds](https://github.com/kyannon/gba-ds). DSnes does not capture the game's picture. It reads memory and draws its own Flutter widgets.

> Status: **phase 1 spike**. What works: connecting to RetroArch, detecting the game, a profile engine skeleton, and DEV tools on the bottom screen: a live hex viewer, a RAM search (changed / unchanged / increased / decreased / = value) and pinned addresses that copy as profile JSON. Game panels are not usable yet because their RAM addresses still have to be confirmed. See [docs/PLAN.md](docs/PLAN.md).

## Planned game profiles

| Game | Bottom screen |
|---|---|
| Donkey Kong Country 2 | KONG letters, DK Coin, Bonus / Kremkoins, level progress |
| Donkey Kong Country | KONG letters, animal tokens, bonus rooms (DKC1 has no DK Coin) |
| Donkey Kong Country 3 | KONG letters, DK Coin, Bonus / Bear Coins, level progress |
| International Superstar Soccer Deluxe | Pitch minimap with all 22 players, formation, stats |

DSnes does not include ROMs and never will. Use dumps of cartridges you own.

## How it works

```
┌──────────── top display ────────────┐
│ RetroArch (snes9x / bsnes core)     │◄── UDP 127.0.0.1:55355 ──┐
└─────────────────────────────────────┘    READ_CORE_MEMORY      │
┌─────────── bottom display ──────────┐    GET_STATUS            │
│ DSnes bottom screen                 │──────────────────────────┘
│ (Presentation + 2nd FlutterEngine)  │
└─────────────────────────────────────┘
```

* DSnes reads RAM through RetroArch's **network commands** over UDP.
* `GET_STATUS` reports the running game, which selects a **game profile**: a JSON list of RAM addresses plus a Flutter widget.
* The bottom screen is an Android `Presentation` that hosts a second FlutterEngine. Its window is non-focusable, so the gamepad stays with RetroArch.

## Game library

DSnes opens on a grid of the games in a folder you choose (`.sfc`, `.smc` and `.zip`, up to 3 subfolders deep). DSnes ships no games.

* A green check on a cover means DSnes has a bottom-screen profile for that game. For zips, DSnes also checks the name of the ROM inside the zip.
* Box art comes first from an image next to the ROM with the same name (`Game.sfc` + `Game.png`). Otherwise it is downloaded from [libretro-thumbnails](https://github.com/libretro-thumbnails/Nintendo_-_Super_Nintendo_Entertainment_System) and cached. Box-art downloads can be turned off in Settings; they send game names to GitHub/libretro.
* Search matches every word, in any order. A filter shows only compatible games.
* A long press on a game shows its details and lets you pick a **core for that game** (for example `bsnes_hd_beta` only for Mode 7 games).
* **Mods** next to the ROM are marked: `PATCH` for a same-name `.ips`/`.bps`/`.ups` (RetroArch soft-patches it at load time) and `MSU-1` for a same-name `.msu` pack. MSU-1 needs the ROM unzipped.
* Tapping a game shows the bottom screen (optional) and starts RetroArch with the chosen core (default `snes9x`). RetroArch needs a real file path, so choose a folder on internal storage or an SD card, not a cloud folder.

## RetroAchievements

RetroArch awards the achievements, so log in there: **Settings → Achievements**. DSnes cannot pass your password to RetroArch, and it never stores one. In DSnes **Settings → RetroAchievements**, enter your username and your **web API key** (retroachievements.org → Settings → Keys). DSnes finds each game's achievement set by the ROM's hash, computed the same way as RetroAchievements, and falls back to the name for games outside the library. The bottom screen then gets an **Achievements** tab with the running game's set and your progress, refreshed every minute. Without a DSnes profile for the game, achievements are the whole bottom screen. The key is stored only on the device, encrypted with a key that never leaves the Android Keystore (AES-256-GCM).

## Graphics and mods

RetroArch draws the game, so resolution is set there. SNES games run at 256×224 and have no HD texture packs. DSnes Settings has a short guide to:
* shaders (CRT, xBRZ, ScaleFX);
* integer scaling;
* `bsnes_hd_beta` (HD Mode 7 and widescreen);
* soft patches;
* MSU-1.

## Setup

### 1. Turn on RetroArch network commands

In RetroArch: **Settings → Network → Network Commands → ON**. The default port, **55355**, is the one DSnes expects. On some versions you have to restart RetroArch after turning it on.

The **snes9x** and **bsnes** cores both publish a memory map, which `READ_CORE_MEMORY` needs. If a core has none, DSnes falls back to `READ_CORE_RAM`. That fallback only works while RetroAchievements is active for the game.

### 2. Install on the AYN Thor (wireless adb)

1. On the Thor, open **Settings → About → tap Build number 7 times**, then **Developer options → Wireless debugging → ON**.
2. Pair once with `adb pair <ip>:<pairing-port>` and the code shown on the device.
3. Connect with `adb connect <ip>:<port>`.
4. From this repo, run:
   ```sh
   flutter pub get
   flutter run            # or: flutter build apk && adb install -r build/app/outputs/flutter-apk/app-release.apk
   ```
5. Open DSnes and grant **Display over other apps** when asked. The recommended "overlay service" mode needs it.
6. Choose your ROM folder and tap a game. You can also start the game in RetroArch yourself, then tap **Show bottom screen** in Settings.

### Testing without a second screen

On an emulator or phone, run `adb shell settings put global overlay_display_devices 1080x1240/320` to add a simulated secondary display.

## Languages

English, Español, Français, Português. The app starts in the system language when it is one of these, and in English otherwise. You can change the language in Settings; the change applies right away on both screens.

Game names and in-game terms (KONG, DK Coin, Kremkoins…) stay as in the original games.

## Development

```sh
git submodule update --init   # bsnes, for the in-app emulator
flutter analyze
flutter test        # includes a check that all 4 languages have the same keys
```

* State management, navigation and dependency injection use GetX.
* `lib/core/memory/` holds the `MemorySource` interface and the RetroArch UDP client.
* `lib/profiles/` holds the profile engine; each game's widget lives in `lib/profiles/<game>/`.
* `assets/profiles/<game>.json` holds the watched RAM addresses. No address is added without a verifiable source.
* `android/app/src/main/kotlin/` holds the Presentation, the second engine and the foreground service.

See [CLAUDE.md](CLAUDE.md) for the architecture decisions and project rules.

## License and authorship

DSnes is **free and open source**, under the **GNU GPL v3** (see [LICENSE](LICENSE)).

Made by **Sebastian Orrego / Sebappz**: [github.com/zhelon](https://github.com/zhelon). If you'd like to support it: [ko-fi.com/sebappz](https://ko-fi.com/sebappz).

The experimental in-app emulator uses [bsnes](https://github.com/libretro/bsnes) (GPLv3, by byuu and contributors), included as a git submodule in `third_party/bsnes` with its own license files.

DSnes is an independent project, not affiliated with any console maker or game publisher. Game names are used only to say which games a profile supports.

---

## En español

**DSnes** es una app gratis y de código abierto (GPLv3) para consolas Android de doble pantalla, como la AYN Thor. Mientras juegas un juego de SNES en RetroArch en la pantalla de arriba, la de abajo muestra información del juego leída en vivo desde la RAM: letras KONG, DK Coin, Kremkoins y progreso del nivel.

1. En RetroArch activa **Ajustes → Red → Comandos de red** (puerto 55355).
2. Instala con `flutter run` por adb inalámbrico (pasos arriba).
3. Abre DSnes, da el permiso **Mostrar sobre otras apps**, elige tu carpeta de ROMs (.sfc, .smc, .zip) y toca un juego. Los juegos con un check verde tienen pantalla de abajo. Las portadas se descargan de libretro-thumbnails; puedes desactivarlo en Ajustes. Con una pulsación larga eliges el núcleo de cada juego; la biblioteca marca los parches (PATCH) y los packs MSU-1.
4. Logros: inicia sesión en RetroArch (Ajustes → Logros). En DSnes → Ajustes → RetroAchievements pon tu usuario y tu Web API key, y la pantalla de abajo mostrará tus logros del juego.

Idiomas: inglés, español, francés y portugués. No incluye ROMs. Hecho por Sebastian Orrego / Sebappz ([github.com/zhelon](https://github.com/zhelon), [ko-fi.com/sebappz](https://ko-fi.com/sebappz)).
