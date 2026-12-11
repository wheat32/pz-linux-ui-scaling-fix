# Linux UI Scaling Fix

A Project Zomboid (Build 42) mod for Linux. It fixes the UI starting too small when **Font Size** is set to **Scale with window height**.

## The bug

When the game starts in fullscreen on Linux, it asks for the screen's resolution, then reads the window size back before the window manager has finished resizing it. For the whole loading screen the game believes the screen is **640x480**. The log shows it:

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

## Notes

- The mod id `LinuxUIScalingFix` only uses letters and digits, so it meets the mod id rules that 42.23 introduces for ModStorage.
- Checked against the game code of Build 42.22.2.
