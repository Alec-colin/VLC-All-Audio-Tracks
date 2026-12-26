# SPDX-License-Identifier: GPL-3.0-or-later
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^v[0-9]+\.[0-9]+\.[0-9]+$')]
    [string] $Tag,
    [string] $OutputRoot = (Join-Path $PSScriptRoot '..\dist')
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath "$PSScriptRoot\..").Path
$commit = git -C $root rev-parse --verify "refs/tags/$Tag^{commit}"
if ($LASTEXITCODE) { throw "Missing release tag $Tag." }

# Read every release file from the tag, even if the working tree has changed.
$lua = git -C $root show "${commit}:all-audio-toggle.lua"
if ($LASTEXITCODE -or -not ($lua -match ('^\s*version = "' + [regex]::Escape($Tag.Substring(1)) + '",'))) {
    throw "The plugin version does not match $Tag."
}
git -C $root cat-file -e "${commit}:releases/$Tag.md"
if ($LASTEXITCODE) { throw "Missing release notes for $Tag." }

$dir = Join-Path $OutputRoot "vlc-all-audio-tracks-$Tag"
if (Test-Path -LiteralPath $dir) { throw "Choose a fresh output folder. $dir already exists." }
$dir = (New-Item -ItemType Directory -Path $dir).FullName
$name = "vlc-all-audio-tracks-$Tag"
$plugin = Join-Path $dir "$name.zip"
$source = Join-Path $dir "$name-source.zip"

git -C $root archive --format=zip "--output=$plugin" $commit -- all-audio-toggle.lua INSTALL.txt LICENSE
if ($LASTEXITCODE) { throw 'Could not package the plugin.' }
git -C $root archive --format=zip "--prefix=$name/" "--output=$source" $commit
if ($LASTEXITCODE) { throw 'Could not package the source.' }

# Copy notes as UTF-8 bytes, including non-ASCII menu labels on Windows.
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::OpenRead($source)
try {
    $entry = $archive.GetEntry("$name/releases/$Tag.md")
    [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, "$dir\RELEASE_NOTES.md")
} finally {
    $archive.Dispose()
}
$checksums = foreach ($path in $plugin, $source) {
    $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $(Split-Path -Leaf $path)"
}
Set-Content -LiteralPath "$dir\SHA256SUMS.txt" -Value $checksums -Encoding ASCII
Write-Output "Packaged $Tag in $dir"
