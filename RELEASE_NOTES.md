# Crosshair Pr+ 1.0.2

Crosshair alignment fix.

## Fixed

- **KBM/full-size-content windows:** the overlay no longer subtracts a phantom 32 px titlebar when the game window is already the full content rect. This was shifting the crosshair about 16 px downward.
- **ADS scaling:** with the true content center restored, Aim-size shrinking now stays on the real aim point instead of orbiting a low center.
- **Borderless fullscreen:** full-width/full-height windows keep a zero titlebar.
- **Windowed Catalyst:** real 32 px titlebars are still detected and subtracted.

Verified live against the Fortnite window: overlay and game content both **1339×837**, centers both **732.5,449.5**.

Existing installs update in place; no game files are touched.
