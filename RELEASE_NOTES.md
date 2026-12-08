# Crosshair Pr+ 1.0.3

Live window tracking update.

## New

- The tracker now polls at **10 Hz** (was ~3 Hz) so the crosshair follows window moves and resizes immediately.
- Adds an **AX move/resize observer** when Accessibility is available, making drags/resizes update instantly.
- Caches the detected titlebar mode (0 px for KBM/full-size content, 32 px for real Catalyst titlebars) so resizing does not flip the vertical offset.
- Keeps the 1.0.2 alignment fix: overlay and game content share the exact center, so ADS Aim-size stays accurate.

No game files are touched by this update.
