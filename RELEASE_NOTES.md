# Crosshair Pr+ 1.0.0

First release — premium crosshair overlay for Fortnite on Mac, part of the **FnMacAssistant** family.

## Highlights

- **61 built-in crosshairs**, including the **Pr+ Pro** pack (Mint, Aurora, Voltage, Onyx, Nova, Ghost, Ember, Royal).
- Full builder: shape, colors, gap, length, thickness, dot, ring, outline, outer lines, rotation, opacity, hip size.
- Global **Aim size** for every crosshair (right-click aim shrinks, release restores).
- **Hotkeys without Accessibility**: ⌘⇧B builder, ⌘⇧X toggle, ⌘⇧N/⌘⇧P presets, ⌘⇧= / ⌘⇧- size, ⌘⇧0 recenter.
- Auto-centres on Fortnite's content rect on every launch.
- Hides in the lobby and while scoped with a sniper when Fortnite's log is readable.
- **Launch with Fortnite** and **Launch at Login**, both opt-in and persistent.
- Click-through, always on top, excluded from screen capture.
- New premium app icon and dark builder UI.

## Fixes and improvements over Fortnite Crosshair Studio

- Hotkeys now work on a fresh install (Carbon hotkeys, no Accessibility requirement).
- The crosshair is visible even when macOS hides Fortnite's container: lobby detection is optional, not a show blocker. Grant Full Disk Access to enable lobby/sniper detection.
- Correct Fortnite container selection when several side-loaded builds exist (prefers the most recently written log).
- Config and presets migrate automatically from the old app; launch agents are migrated too.
- Launch-with-Fortnite and Launch-at-Login toggles now persist and respect being disabled.
- Single-instance guard: login item + watcher + manual launch can no longer stack overlays.
- Multi-display and borderless/fullscreen content-rect fixes.
- Crosshair color alpha is honoured.
- Aim-size slider no longer writes the config on every tick.
- Inspector action objects are released when the inspector rebuilds.
- Search filters as you type.
- Opening the game from the builder works even when Fortnite is closed.
- Header clears the macOS traffic-light buttons.

## Install

1. Open `Crosshair-Pr-Plus-1.0.0.dmg`.
2. Drag **Crosshair Pr+** to **Applications**.
3. First launch: right-click the app → **Open** (the app is ad-hoc signed, not notarized).
   - If macOS still blocks it: `xattr -dr com.apple.quarantine "/Applications/Crosshair Pr+.app"`
4. The menu-bar scope appears; the builder opens on first run.

Requires macOS 13 or later (Apple Silicon).

## Optional permissions

- **Accessibility** — only for dynamic bloom and mouse-state effects.
- **Full Disk Access** — only for lobby/sniper detection and the Aim/Performance profile. Without it the crosshair stays visible, which is the safe default.

## Notes

- Use Windowed or Borderless Fullscreen; an external overlay cannot draw over exclusive fullscreen.
- Crosshair Pr+ is not affiliated with Epic Games. Fortnite is a trademark of Epic Games, Inc.
