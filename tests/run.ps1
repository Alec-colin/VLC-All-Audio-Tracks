# SPDX-License-Identifier: GPL-3.0-or-later
param([string] $VlcDir, [switch] $CheckWindow)
$ErrorActionPreference = 'Stop'
if (-not $VlcDir) {
    $VlcDir = (Get-ItemProperty 'HKLM:\SOFTWARE\VideoLAN\VLC').InstallDir
}
$root = (Resolve-Path -LiteralPath "$PSScriptRoot\..").Path
$testDir = Join-Path $root ('.test-vlc-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testDir | Out-Null
try {
    New-Item -ItemType Directory -Path "$testDir\lua\intf" | Out-Null
    Copy-Item -LiteralPath "$PSScriptRoot\check.lua" -Destination "$testDir\lua\intf\all_audio_check.lua"
    foreach ($file in 'vlc.exe','libvlc.dll','libvlccore.dll','plugins') {
        Copy-Item -LiteralPath (Join-Path $VlcDir $file) -Destination $testDir -Recurse
    }
    node "$PSScriptRoot\fixture.cjs" "$testDir\three tracks.mkv"
    if ($LASTEXITCODE) { throw 'Failed to generate test clip.' }
    Copy-Item -LiteralPath "$testDir\three tracks.mkv" -Destination "$testDir\other.mkv"
    $interface = '-I luaintf --vout=dummy'
    if ($CheckWindow) {
        $interface = '-I qt --extraintf=luaintf --vout=direct3d11 --no-qt-recentplay --no-qt-privacy-ask --no-qt-updates-notif'
    }
    $options = '--ignore-config --no-one-instance --no-plugins-cache --no-media-library ' +
        "$interface --lua-intf=all_audio_check --aout=dummy " +
        '--file-logging --logfile=check.log -vvv "three tracks.mkv" other.mkv vlc://quit'
    $vlc = Start-Process -FilePath "$testDir\vlc.exe" -WorkingDirectory $testDir -ArgumentList $options -PassThru -WindowStyle Hidden
    # A cold VLC launch scans the full plug-in directory before playback.
    if (-not $vlc.WaitForExit(60000)) {
        $vlc.Kill()
        $vlc.WaitForExit()
        throw 'Timed out waiting for test VLC.'
    }
    $log = Get-Content -LiteralPath "$testDir\check.log" -Raw
    if ($log -notmatch 'ALL_AUDIO_PASS') {
        $errors = ($log -split "`n" | Select-String 'ALL_AUDIO_FAIL|error:') -join "`n"
        throw "VLC test did not finish successfully. $errors"
    }
    $segment = ($log -split 'using sout stream module "display"')[1] -split 'removing a sout input' | Select-Object -First 1
    foreach ($rate in 32000,44100,48000) {
        if ($segment -notmatch "output '.*?' $rate Hz") { throw "Missing $rate Hz output." }
    }
    if ([regex]::Matches($segment, 'using video decoder module "rawvideo"').Count -ne 1 -or $segment -match 'using spu decoder module') {
        throw 'Unexpected video or subtitle selection.'
    }
    if ($CheckWindow) {
        $opens = $log -split 'main debug: using sout chain='
        if ($opens.Count -ne 5) { throw 'Expected four switches to all-audio playback.' }
        foreach ($index in 1,2,3,4) {
            $previous = ($opens[$index-1] -split 'main debug: nothing to play')[-1]
            $mixed = ($opens[$index] -split 'main debug: destroying useless sout')[0]
            if ($previous -notmatch 'qt debug: video widget is released' -or
                $mixed -notmatch 'using vout window module "qt"' -or
                [regex]::Matches($mixed, 'using vout display module "direct3d11"').Count -ne 1) {
                throw "Expected one embedded Direct3D11 output on switch $index."
            }
        }
        Write-Output 'PASS - Direct3D11 used the Qt video widget when playing and paused.'
    }
    Write-Output 'PASS - checkable activation, manual toggle, pause, next item, stop, seeking, three audio outputs and one video.'
} finally {
    $resolved = (Resolve-Path -LiteralPath $testDir).Path
    if ((Split-Path $resolved -Parent) -eq $root -and (Split-Path $resolved -Leaf) -match '^\.test-vlc-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
