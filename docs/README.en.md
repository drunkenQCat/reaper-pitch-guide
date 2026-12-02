# Pitch Guide for REAPER

[简体中文](README.zh-CN.md)

Pitch Guide shows a scrolling pitch lane and live score for vocal practice and recording in REAPER. Each instance follows one MIDI reference track, including muted tracks.

## Installation

Use REAPER 7. Open REAPER once to create its resource directory. Choose **Options → Show REAPER resource path in explorer/finder** to find the exact directory for your installation.

Run the installer from the repository root, then restart REAPER. The installer copies the plugin files and merges the bridge entry into your startup script.

**Windows**

```powershell
.\install\Install.ps1
# Portable or custom resource directory
.\install\Install.ps1 -ResourcePath 'D:\REAPER Portable'
```

**macOS and Linux**

```sh
sh install/install.sh
# Portable or custom resource directory
sh install/install.sh "/path/to/REAPER resource directory"
```

| System | Default resource directory |
| --- | --- |
| Windows | `%APPDATA%\REAPER` |
| macOS | `~/Library/Application Support/REAPER` |
| Linux | `~/.config/REAPER`, or `$XDG_CONFIG_HOME/REAPER` when set |

### Manual installation

1. Copy the repository's [Effects/Pitch Guide](../Effects/Pitch%20Guide) folder into the resource directory's `Effects/` folder.
2. Copy the repository's [Scripts/Pitch Guide](../Scripts/Pitch%20Guide) folder into the resource directory's `Scripts/` folder.
3. Paste the [startup block](../install/startup.lua) at the top of `Scripts/__startup.lua`. When updating, replace the existing block between the Pitch Guide markers. If there is no startup file, create it and use the block as its contents.
4. Restart REAPER.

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
