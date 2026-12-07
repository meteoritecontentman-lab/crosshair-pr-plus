# Crosshair Pr+ 1.0.1

Fullscreen support and ownership credit update.

**Owner & developer: Meteorite.**  
Crosshair Pr+ is an independent crosshair app for the **FnMacAssistant** ecosystem, inspired by **Alexito**'s FnMacAssistant work.

## New in 1.0.1

- **Native macOS fullscreen support.** The overlay now follows the game into its fullscreen Space, sits above it, and uses the full display rect instead of the windowed content rect.
- **Fullscreen frontmost detection fixed.** macOS can report a helper process (`storeuid`) as frontmost while a fullscreen game is on screen; the overlay now uses the game window's real on-screen state and front-to-back order.
- **Space/screen changes handled live.** Entering or leaving fullscreen, moving displays, or changing Spaces re-asserts the overlay immediately.
- **Refresh Overlay** menu command and **Fullscreen Help…**.
- Borderless/windowed fullscreen remains supported.
- **Credits corrected:** Meteorite is the owner/developer; Alexito is credited as the FnMacAssistant developer and inspiration, not as co-author.

## Notes

- Exclusive fullscreen — where a game takes over the display — cannot be overlaid by any Mac app. If the crosshair disappears in that mode, switch Fortnite to **Windowed Fullscreen** / **Borderless**.
- If the overlay is ever missing after a Space change, choose **Refresh Overlay** or press ⌘⇧X twice.

## Install

1. Open `Crosshair-Pr-Plus-1.0.1.dmg`.
2. Drag **Crosshair Pr+** to **Applications**.
3. First launch: right-click the app → **Open** (ad-hoc signed, not notarized).
   - If macOS still blocks it: `xattr -dr com.apple.quarantine "/Applications/Crosshair Pr+.app"`

Requires macOS 13 or later (Apple Silicon). Not affiliated with Epic Games.
