# VLC All Audio Tracks

Play the audio tracks in a local file together in **VLC 3 for Windows**. If your recording has game sound on one track, your microphone on another and voice chat on a third, you can hear all three while watching the video.

The extension runs inside VLC. It leaves the recording unchanged and requires no conversion or additional software.

## Install

1. Download and extract the **vlc-all-audio-tracks** release ZIP. If you already have the source code, use the Lua file in the project root.
2. Close VLC completely. Paste `%APPDATA%\vlc\lua\extensions\` into the File Explorer address bar. If needed, create the `lua` and `extensions` folders inside `%APPDATA%\vlc`.
3. Copy **`all-audio-toggle.lua`** into that folder. This is the only file VLC needs.
4. Start VLC and open a local recording.

To update, replace that file while VLC is closed. To uninstall, remove it and restart VLC.

## Play all tracks

Choose **View → Toggle simultaneous audio playback**. VLC briefly stops the original item and opens an **[All audio]** entry near the same position. If playback was paused, press Play when ready.

> Start at low volume. Several tracks playing together can be louder than a single track. If your recording already contains a full mix, you may hear some sounds twice.

| Action | Result |
| --- | --- |
| Open **View** again | A checkmark indicates simultaneous playback is on. |
| Pause or resume | The checkmark stays on. |
| Choose the checked command | VLC returns to the original item and restores the position when possible. |
| Stop or skip | The checkmark clears and the temporary entry is removed. |

Keep the original playlist item until you switch back. The extension uses it to restore normal playback.

## Compatibility and limitations

Tested with VLC **3.0.24** on Windows. This is an independent community extension.

- Use a local file with embedded audio tracks that VLC can decode. Network streams, discs and external audio files are unsupported.
- Only the selected video track plays. To keep it in the main window, enable **Tools → Preferences → Interface → Integrate video in interface**.
- Subtitles are disabled during simultaneous playback. Switch back to use them.
- VLC opens separate audio outputs. If VLC's volume slider affects only one track, use the Windows volume mixer. The extension has no per-track gain controls.
- The switch can briefly interrupt playback. Seek accuracy depends on the file.

## Troubleshooting

**The command is missing.** Confirm the file is named `all-audio-toggle.lua`, without a trailing `.txt`. Make sure it is directly inside the `extensions` folder and restart VLC.

**Only one track is audible.** Switch back to normal playback and check **Audio → Audio Track**. Try each track separately to confirm it contains sound. Multiple channels in a single stereo or surround track count as one track.

## Development

See [CONTRIBUTING.md](CONTRIBUTING.md) for playback tests and bug reports. The [changelog](CHANGELOG.md) lists the changes in each version.

## License

Copyright © 2026 VLC All Audio Tracks contributors. Released under the [GNU General Public License, version 3 or later](LICENSE) (`GPL-3.0-or-later`).
