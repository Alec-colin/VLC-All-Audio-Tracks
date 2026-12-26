<h1 align="center">VLC All Audio Tracks</h1>

<p align="center">
  Hear game audio, your mic, and Discord together when you play an OBS recording in VLC.
</p>

<p align="center">
  <strong><a href="https://github.com/Aleccolin/VLC-All-Audio-Tracks/releases/tag/Release">↓ Download for Windows</a></strong>
  &nbsp; · &nbsp; <a href="CHANGELOG.md">Changelog</a>
  &nbsp; · &nbsp; <a href="CONTRIBUTING.md">Contribute</a>
</p>

> [!WARNING]
> This extension was developed with the help of AI. Please review the [source code](all-audio-toggle.lua) before installing it.

## Install

1. Close VLC and extract the [plugin ZIP](https://github.com/Alec-colin/VLC-All-Audio-Tracks/releases/tag/Release).
2. In File Explorer, open `%APPDATA%\vlc\lua\extensions\`. Create the missing folders if needed.
3. Copy **`all-audio-toggle.lua`** into that folder and restart VLC.

## Play all tracks

Open a local recording and choose **View → Toggle simultaneous audio playback**.

A **✓** means all tracks are enabled, even while paused. Choose the same command again to switch back. Your recording stays unchanged.

> [!TIP]
> Start at low volume. If your recording includes a full mix alongside individual tracks, you may hear some sounds twice.

<details>
<summary><strong>Playback details and troubleshooting</strong></summary>

- **Missing menu option?** Check that the file ends in `.lua`, not `.lua.txt`, then fully restart VLC.
- **Only one track?** Check **Audio → Audio Track** for separate tracks. Stereo channels count as one track.
- **Switching modes?** VLC briefly reopens the file near your current position. Keep the original playlist entry so you can switch back.
- **Missing subtitles?** Subtitles are off during simultaneous playback. Switch back to use them.
- **Updating or uninstalling?** Close VLC and replace or remove `all-audio-toggle.lua`.

</details>

## Credits

Thanks to **Joolace** for [Play All Audio Tracks VLC Extension](https://github.com/Joolace/Play-All-Audio-Tracks-VLC-Extension-), which inspired this project.

---

Tested with **VLC 3.0.24 on Windows** · [GPL-3.0-or-later](LICENSE)
