# Crosshair Pr+ 1.0.4

New FnMacInstaller compatibility and sniper/ADS stability.

## Fixed

- **New FnMacInstaller layout:** the app now tracks the real game process (`com.epicgames.FortniteGame`) instead of the `local.fnmacinstaller.fortnite` launcher. This is why the crosshair stopped appearing after the new install.
- **Sniper hide no longer sticks:** ADS state is polled from the physical right mouse button every 0.2 s, so a missed mouse-up can’t leave the overlay hidden.
- **Sniper state resets** on game exit, focus loss, overlay refresh and toggle.
- **Log rotation / missing log** clears the sniper state.
- The new installer’s near-16:10 window is treated as full-size content (no phantom titlebar).
- Lobby preview is enabled on this machine so the crosshair is visible in the lobby too.

If sniper hiding still doesn’t trigger in-game, grant **Full Disk Access** to Crosshair Pr+ (the new game uses `com.epicgames.FortniteGame`); the menu has the shortcut.
