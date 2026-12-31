[CmdletBinding()]
param(
    [ValidateSet("Chrome", "Firefox", "Edge", "All")]
    [string]$Browser = "Chrome"
)

$ErrorActionPreference = "Stop"

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$manifestPath = Join-Path $repositoryRoot "manifest.json"
$manifestText = [System.IO.File]::ReadAllText($manifestPath)
$manifest = $manifestText | ConvertFrom-Json
$version = [string]$manifest.version

if ($version -notmatch '^\d+\.\d+\.\d+(?:\.\d+)?$') {
    throw "manifest.json contains an invalid extension version: $version"
}

$runtimeFiles = @(
    "manifest.json",
    "background.js",
    "content.js",
    "popup.html",
    "popup.css",
    "icons/island.svg",
    "icons/android-qr.svg",
    "popup.js",
    "import.html",
    "import.js",
    "icons/icon-16.png",
    "icons/icon-32.png",
    "icons/icon-48.png",
    "icons/icon-128.png"
)

$resolvedFiles = foreach ($relativePath in $runtimeFiles) {
    $candidate = Join-Path $repositoryRoot $relativePath
    if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
        throw "Required runtime file is missing: $relativePath"
    }

    [PSCustomObject]@{
        SourcePath = (Resolve-Path -LiteralPath $candidate).Path
        EntryName = $relativePath
    }
}

$distPath = Join-Path $repositoryRoot "dist"
if (-not (Test-Path -LiteralPath $distPath)) {
    New-Item -ItemType Directory -Path $distPath | Out-Null
}

$resolvedDistPath = (Resolve-Path -LiteralPath $distPath).Path

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
$targetBrowsers = if ($Browser -eq "All") { @("Chrome", "Firefox", "Edge") } else { @($Browser) }

foreach ($targetBrowser in $targetBrowsers) {
    # Start afresh for every target: Firefox overrides must never leak into a
    # Chromium package or change the checked-in source manifest.
    $packageManifest = $manifestText | ConvertFrom-Json
    $manifestBytes = [System.IO.File]::ReadAllBytes($manifestPath)
    $browserSuffix = ""

    if ($targetBrowser -eq "Firefox") {
        $overridePath = Join-Path $repositoryRoot "manifests/firefox.json"
        $overrides = [System.IO.File]::ReadAllText($overridePath) | ConvertFrom-Json
        foreach ($property in $overrides.PSObject.Properties) {
            $packageManifest | Add-Member -NotePropertyName $property.Name -NotePropertyValue $property.Value -Force
        }
        $packageManifest.PSObject.Properties.Remove("update_url")
        $packageManifest.PSObject.Properties.Remove("minimum_chrome_version")
        $packageManifest.PSObject.Properties.Remove("key")
        $browserSuffix = "-firefox"
    }
    elseif ($targetBrowser -eq "Edge") {
        # Edge Add-ons manages updates independently of the Chrome Web Store.
        $packageManifest.PSObject.Properties.Remove("update_url")
        $browserSuffix = "-edge"
    }

    if ($targetBrowser -ne "Chrome") {
        $packageManifestText = ($packageManifest | ConvertTo-Json -Depth 100) -replace "`r`n", "`n"
        $manifestBytes = $utf8WithoutBom.GetBytes($packageManifestText + "`n")
    }

    $archivePath = Join-Path $resolvedDistPath "catan-bga-analyzer$browserSuffix-v$version.zip"
    $archiveParent = [System.IO.Path]::GetDirectoryName(
        [System.IO.Path]::GetFullPath($archivePath)
    )
    if ($archiveParent -ne $resolvedDistPath) {
        throw "Refusing to write the release archive outside the dist directory."
    }

    # Explicit entry names retain icons/ paths while excluding store artwork,
    # tests, manifest overrides, documentation, and other source-only files.
    $temporaryArchivePath = Join-Path $resolvedDistPath ([Guid]::NewGuid().ToString("N") + ".zip.tmp")
    try {
        $archive = [System.IO.Compression.ZipFile]::Open(
            $temporaryArchivePath,
            [System.IO.Compression.ZipArchiveMode]::Create
        )
        try {
            foreach ($file in $resolvedFiles) {
                $entry = $archive.CreateEntry(
                    $file.EntryName,
                    [System.IO.Compression.CompressionLevel]::Optimal
                )
                $entry.LastWriteTime = [DateTimeOffset]::Parse("2000-01-01T00:00:00Z")
                $entryStream = $entry.Open()
                try {
                    if ($file.EntryName -eq "manifest.json") {
                        $entryStream.Write($manifestBytes, 0, $manifestBytes.Length)
                    }
                    else {
                        $sourceStream = [System.IO.File]::OpenRead($file.SourcePath)
                        try {
                            $sourceStream.CopyTo($entryStream)
                        }
                        finally {
                            $sourceStream.Dispose()
                        }
                    }
                }
                finally {
                    $entryStream.Dispose()
                }
            }
        }
        finally {
            $archive.Dispose()
        }
        # Replace the previous release only after the complete archive is closed.
        Move-Item -LiteralPath $temporaryArchivePath -Destination $archivePath -Force
    }
    finally {
        if (Test-Path -LiteralPath $temporaryArchivePath) {
            Remove-Item -LiteralPath $temporaryArchivePath -Force
        }
    }
    Write-Output "Created $archivePath"
}
