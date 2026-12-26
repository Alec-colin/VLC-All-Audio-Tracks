# Contributing

The extension lives in `all-audio-toggle.lua`. It uses VLC 3's built-in Lua interpreter and has no build step.

## Report a problem

Include the VLC version, Windows version, file format, number of audio and video tracks, and steps to reproduce. Say whether you started playback paused and whether you saw a separate video window. Remove personal paths from logs before posting. A sample recording is optional.

## Test a change

Use Windows PowerShell, Node.js and VLC 3 for Windows. Run these commands from the repository root.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\tests\run.ps1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\tests\run.ps1 -CheckWindow
```

The first command runs without a video window. The second exercises the Qt interface and checks Direct3D11 window attachment. For a portable VLC installation, append `-VlcDir "D:\Apps\VLC"`.

The test runner copies VLC into a temporary directory, generates a Matroska file with two video tracks, three audio tracks and subtitles, and calls the extension from VLC's Lua interface. The test simulates the callbacks normally sent by Qt. It checks the stream selection, playback position, pause state, playlist order and extension lifetime. The temporary files are removed after each run.

Audio is silent during these tests. For a manual check, install the edited Lua file and restart VLC. Open a recording with distinct tracks, then verify the following.

- You can hear every track, with one video in the main window.
- The checkmark stays visible in **View** while paused.
- Toggling off returns to the original item near the same position.
- Stopping or skipping clears the checkmark and leaves the next item alone.

In a pull request, describe the user-visible change and the checks you ran. Keep generated media, VLC binaries and local settings out of the repository.

## Package a release

Update the descriptor version, changelog and matching `releases/vX.Y.Z.md` file. Run the playback tests, commit the changes and tag the commit. To package an existing tag, run the following with its version.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\scripts\package.ps1 -Tag v1.2.0
```

The script uses Git to produce a plugin ZIP, a complete source ZIP, SHA-256 checksums and release notes under `dist`. It reads from the tag and refuses to overwrite an existing release folder. Use `-OutputRoot` to choose a different destination. Paste the release notes into the GitHub release description and attach both ZIPs and `SHA256SUMS.txt`.
