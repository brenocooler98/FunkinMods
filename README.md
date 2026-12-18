# FunkinMods

A Friday Night Funkin' mod browser powered by the [GameBanana API](https://gamebanana.com/games/8694), styled with the official game assets.

## Features

- Top, New, Updated and Ripe feeds with infinite scroll
- Search across GameBanana mods
- Mod pages with screenshots, downloads, mirrors, videos, description and credits
- Animated title screen (logo bump and Girlfriend dance synced to Freaky Menu's BPM)
- Alphabet bold font rendered from the original Sparrow atlas
- Menu music and scroll/confirm/cancel sounds, toggleable
- Keyboard navigation: arrows to browse, Enter to open, Esc to close, `/` to search
- Shareable links: `#mod/<id>`, `#search/<query>`, `#new`, `#updated`

## Assets

No game assets are stored in this repository. Images, fonts, music and sounds are loaded at runtime from the official [FunkinCrew/funkin.assets](https://github.com/FunkinCrew/funkin.assets) repository. All Friday Night Funkin' content belongs to The Funkin' Crew Inc.

## Running locally

Any static server works:

```sh
python3 -m http.server 8080
```

Then open http://localhost:8080.

## Deploying

The `Deploy to GitHub Pages` workflow publishes the site on every push to `main`. If it fails on the first run, set **Settings → Pages → Source** to **GitHub Actions**.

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
js/sanitize.js   HTML sanitizer for mod descriptions
js/dom.js        DOM and formatting helpers
```
