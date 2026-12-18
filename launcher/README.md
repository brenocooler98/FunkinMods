# FunkinMods Launcher

A standalone HaxeFlixel app that browses Friday Night Funkin' mods on GameBanana, installs V-Slice (base game) mods into your game's `mods` folder and starts the game.

It uses the same official assets as the site: menu art, the Alphabet font, the logo, menu music and sounds are downloaded from [FunkinCrew/funkin.assets](https://github.com/FunkinCrew/funkin.assets) on first launch and cached. The UI font is `FunkinOptions` from the `preview/public-playtest` branch. No game assets are stored in this repository.

## Features

- Browse V-Slice, Top, New and Updated mods, or search GameBanana
- Mod pages with screenshots, description, stats and files
- One-click install for `.zip` mods: finds every `_polymod_meta.json` inside the archive and extracts each mod into `mods/<folder>`, including mod packs
- `.7z` and `.rar` files open in the browser instead
- Installed list with uninstall
- Play FNF button
- Menu music, menu sounds, keyboard, mouse, touch and Android back button support

## Platforms

| Platform | Install mods | Play FNF |
| --- | --- | --- |
| Windows | Into `<game folder>/mods` | Runs `Funkin.exe` |
| macOS | Into `<game folder>/mods` | Opens `Funkin.app` |
| Linux | Into `<game folder>/mods` | Runs `Funkin` |
| Android | Into the mods folder you set | Opens the package you set |
| iOS | Opens the download in the browser | Not possible on iOS |

On Android 11 and newer the launcher asks for "All files access" so it can write into another app's mods folder. Point it at the folder your FNF build actually reads.

## Building

```sh
haxelib install lime 8.2.2
haxelib install openfl 9.4.1
haxelib install flixel 6.1.0
haxelib run lime setup

cd launcher
lime test windows
lime build android
lime build ios
```

Replace `windows` with `linux`, `mac`, `android` or `ios`. Builds go to `launcher/export`.

## Structure

```
Project.xml
source/Main.hx
source/launcher/GameBanana.hx    GameBanana apiv11 client
source/launcher/ModInstaller.hx  download, zip extraction, installed mods
source/launcher/GameRunner.hx    starts FNF on each platform
source/launcher/AndroidBridge.hx JNI calls for launching apps and storage access
source/launcher/RemoteAssets.hx  downloads and caches funkin.assets files and thumbnails
source/launcher/Config.hx        saved settings
source/launcher/Sfx.hx           music, sounds and beat timing
source/launcher/ui/              Alphabet, buttons, mod capsules, images, progress bar
source/launcher/states/          boot, menu, browse, mod page, installed, settings
```
