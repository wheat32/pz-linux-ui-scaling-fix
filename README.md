# Linux UI Scaling Fix

A Project Zomboid (Build 42) mod for Linux. It fixes the UI starting too small when **Font Size** is set to **Scale with window height**.

## The bug

At startup the game creates its window at 640x480, switches it to fullscreen, and immediately reads the window size to set up the screen for the whole loading phase. The size it reads is a cached value that only updates when the game processes window events, which it hasn't done yet at that point. So on Linux the game loads believing the screen is **640x480**. The log shows it:

```
Display mode changed to 640x480 freq=180 fullScreen=true.
Desktop resolution 2560x1440.
Initial resolution 640x480 fullScreen=true.
```

"Scale with window height" sets the font size from the screen height, so fonts load at the smallest size (16px instead of 26px at 1440p). Every Lua UI is then built around those small fonts. On the first frame of the main menu the game picks up the real size:

```
Screen resolution changed from 640x480 to 2560x1440 fullScreen=true.
```

It never rebuilds the UI, though, so everything stays small. Toggling a mod or applying a video setting reloads Lua, which reloads the fonts at the real height. That is why those workarounds fix it.

It isn't caused by Wayland or by a particular window manager. On Linux the game runs as an X11 app (through XWayland on a Wayland desktop) unless it's launched with `-Dzomboid.wayland=1`. Replaying the game's window calls with its own copy of GLFW gave it a stale 640x480 in every setup tested:

| Setup | Actual window size at that moment | Size the game reads |
|---|---|---|
| X11 through XWayland, under KDE's KWin | 640x480 (KWin resizes it a few ms later) | 640x480 |
| X11 server with no window manager | 2560x1440 | 640x480 |
| Native Wayland (`-Dzomboid.wayland=1`), under KWin | 640x480 | 640x480 |

Windows reports the resize straight away, which is presumably why Windows players don't see this.

An [Indie Stone forum report from Build 42.3.0](https://theindiestone.com/forums/index.php?/topic/80481-4230-linux-fedora-41-game-always-starts-in-super-low-resolution-when-in-fullscreen-mode/) had fullscreen switching the whole monitor to 640x480 on several Linux desktops. The Indie Stone patched that in March 2025, but the stale 640x480 inside the game appears to have survived the patch.

## The fix

On the main menu, the mod waits for the screen size to settle. If that size calls for a different font size than the UI was built with, it asks the game to reload Lua once (`Core.DelayResetLua`), the same reload the workarounds trigger. You'll see one "reloading Lua" pause after the main menu first appears, and then the UI is the right size.

It does nothing:

- with a fixed font size (16px–38px), because the screen size doesn't affect those
- in game, because it only runs on the main menu
- more than once in a row: if its own reload still comes back at the wrong size, it logs that and stops

It only watches the main menu for 30 seconds after each Lua load, so resizing the window later won't cause a reload.

## Install

Copy or symlink `Contents/mods/LinuxUIScalingFix` into `~/Zomboid/mods/`, then enable **Linux UI Scaling Fix** in the Mods menu.

```bash
ln -s "$PWD/Contents/mods/LinuxUIScalingFix" ~/Zomboid/mods/LinuxUIScalingFix
```

When it works, `~/Zomboid/console.txt` contains a line like:

```
[LinuxUIScalingFix] UI was built for 640x480 (font size 1) but the screen is 2560x1440 (font size 3). Reloading Lua to rebuild the UI.
```

## Known issues the mod doesn't fix

- **The game starts minimized on KDE.** The game hides its window, switches it to fullscreen, then shows it again. Under KWin that briefly takes focus away from the window, and GLFW minimizes any fullscreen window that loses focus. Click the game in the taskbar to bring it back. Fixing this needs a change to the game's Java code, which a Lua mod can't make.
- **Don't launch with `-Dzomboid.wayland=1`.** It switches the game to native Wayland, but on KDE Plasma 6.8 the game's window never appears: you can hear the main menu but not see it. The game hides its window around the fullscreen switch and shows it again, and on Wayland the window never comes back. Even if it did, GLFW would put it on the first monitor rather than your primary (Wayland has no primary monitor), the game couldn't position its window, and it would still start at 640x480. Tested on Build 42.22.2.

## Notes

- The mod id `LinuxUIScalingFix` only uses letters and digits, so it meets the mod id rules that 42.23 introduces for ModStorage.
- Checked against the game code of Build 42.22.2.
