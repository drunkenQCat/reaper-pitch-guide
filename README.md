# Pitch Guide for REAPER

[简体中文](README.zh-CN.md)

Pitch Guide shows a scrolling pitch lane and live score for vocal practice and recording in REAPER. Each instance follows one MIDI reference track, including muted tracks.

![Pitch Guide showing the reference melody and live vocal pitch](Pitch%20Guide%20-%20Live%20trace.jpg)

## Installation

Use REAPER 7. On Windows, run the installer from the repository and restart REAPER. The installer copies the JSFX and ReaScripts into the resource directory and configures the bridge to start with REAPER.

```powershell
.\Install.ps1
```

For a portable installation, use `-ResourcePath` to specify the resource directory. In REAPER, choose **Options → Show REAPER resource path in explorer/finder** to find it.

### Manual installation

1. Copy `Pitch Guide.jsfx` to `Effects/Pitch Guide/` in the resource directory.
2. Copy the three `.lua` files to `Scripts/Pitch Guide/`.
3. Add the following block at the top of `Scripts/__startup.lua`, keeping any other startup code. Save and restart REAPER.

```lua
do
  local start = loadfile(reaper.GetResourcePath() .. "/Scripts/Pitch Guide/Pitch Guide bridge.lua")
  if start then start() end
end
```

If a project saved with an earlier release still points to the old effect path, replace that instance in the Input FX chain with the newly installed Pitch Guide and select the MIDI reference again.

## Usage

1. Add **JS: Pitch Guide (microphone)** to the microphone track's **Input FX**. Select your hardware input and arm the track.
2. Use the **MIDI reference** menu to choose a track that contains MIDI items. The reference may stay muted and requires no MIDI send. Saving the project stores each instance's selection.
3. On playback or record, the notes scroll from right to left. The dot follows your pitch and leaves a trail. In-tune sections fill in teal, off-pitch traces are orange, and the trace breaks during silence.
4. Pause holds the current view. Stop follows REAPER's edit cursor, which normally returns to the playback start when using Space. The trace stays at its original times for the current project session. Replay overwrites just the positions the playhead passes, including with silence when you leave a section unsung.
5. While paused or stopped, drag the plot left or right or use the mouse wheel over it to review the trace. **Back to playhead** returns to REAPER's current position. Resuming playback also returns to the playhead.

The score covers intervals with reference notes. Use **Tolerance** to set the pitch tolerance and **Mic delay compensation** to align microphone timing.

## How it works

The Lua bridge reads MIDI items from the project and sends note timing and pitch to the JSFX through shared memory. The JSFX handles microphone pitch detection, display, and scoring.

If **Connecting to REAPER...** stays on screen, check the bridge entry in `Scripts/__startup.lua` and restart REAPER.
