# SKYSTACK

A one-thumb tower-stacking game for mobile, built in Godot 4.3 and exported to Android and the web.

**Play:** https://22joeuni.github.io/skystack/

Tap to drop the block. A clean landing (dead centre) widens the block and builds a combo; anything else shaves the block down, and a sloppy drop costs one of three hearts. When the block gets too small to support the tower, it topples and the run ends.

## The loop

- **Timer** on every block: the bar under the falling piece drains, and the block drops itself if you hesitate.
- **Points**: 10 a block, plus a growing bonus for each perfect landing in a row.
- **Combo**: consecutive perfect drops multiply the score and regrow the block toward full width.
- **Hearts**: three per run; a drop that lands badly costs one.
- **Sound**: eight synthesized effects (drop, good, perfect, combo, miss, heart lost, game over, new best), generated from scratch, plus haptics on Android.
- **Progression**: the piece moves faster and the timer shortens as the tower grows; the camera scrolls to keep the stack on screen.
- **Best score** is saved locally.

## Tech

- Godot 4.3, GL Compatibility renderer, 720x1280 portrait, canvas-items stretch so it fills any phone.
- All visuals drawn in code (`scripts/game.gd`, `scripts/hud.gd`): rounded style boxes, particles, screen shake, floating score text. No sprite sheets.
- Fonts: Baloo 2 (headings) and Nunito (UI), SIL Open Font License.
- The web export runs without threads, so it works on plain GitHub Pages with no special headers.

## Build

```
godot --headless --path . --export-release "Android" build/SKYSTACK.apk
godot --headless --path . --export-release "Web" build/web/index.html
```

Android export needs JDK 17 and the Android SDK (platform 34, build-tools 34.0.0). The APK shared alongside this repo is signed with a debug key so it installs on any phone for testing; a Google Play upload needs your own upload key and an AAB built with the Gradle build template.
