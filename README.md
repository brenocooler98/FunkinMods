# FunkinMods

A Friday Night Funkin' mod browser powered by the [GameBanana API](https://gamebanana.com/games/8694), styled with the official game assets.

## Features

- Top, New, Updated and Ripe feeds with infinite scroll
- Search across GameBanana mods
- Installable app (PWA) with offline cache and home screen shortcuts
- Update screen listing what changed since the last visit, plus a reload prompt when a new version goes live
- Mod tags and categories on every card, with a tag bar to filter the loaded mods
- Mod pages with screenshots, downloads, mirrors, videos, description and credits
- Animated title screen (logo bump and Girlfriend dance synced to Freaky Menu's BPM)
- Alphabet bold font rendered from the original Sparrow atlas
- Menu music and scroll/confirm/cancel sounds, toggleable
- Keyboard navigation: arrows to browse, Enter to open, Esc to close, `/` to search
- Shareable links: `#mod/<id>`, `#search/<query>`, `#new`, `#updated`

## Launcher

The `launcher` folder has a standalone HaxeFlixel app for Windows, macOS, Linux, Android and iOS that installs V-Slice mods from GameBanana straight into your game and starts it. See [launcher/README.md](launcher/README.md).

## Assets

No game assets are stored in this repository. Images, fonts, music and sounds are loaded at runtime from the official [FunkinCrew/funkin.assets](https://github.com/FunkinCrew/funkin.assets) repository. The UI font is `FunkinOptions`, the Quick Panel font from the `preview/public-playtest` branch. All Friday Night Funkin' content belongs to The Funkin' Crew Inc.

## Releasing an update

Add a new entry at the top of `changelog.json` with a higher `version`, and set the same version in `sw.js` so installed apps refresh their cached files. Returning visitors see the update screen on their next visit, and open tabs get a reload prompt within a few minutes.

## Running locally

Any static server works:

```sh
python3 -m http.server 8080
```

Then open http://localhost:8080.

## Structure

```
index.html
css/style.css
js/main.js       app state, routing, title screen, keyboard
js/api.js        GameBanana apiv11 client
js/ui.js         cards and mod page rendering
js/sparrow.js    Sparrow atlas parser and animated sprites
js/alphabet.js   Alphabet bold text renderer
js/audio.js      Web Audio music and sound effects
js/assets.js     funkin.assets paths and loaders
js/updates.js    update screen and version checks
js/install.js    service worker registration and install button
sw.js            offline cache
manifest.webmanifest
icons/
js/sanitize.js   HTML sanitizer for mod descriptions
js/dom.js        DOM and formatting helpers
```
