$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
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
$sourceManifestBytes = [System.IO.File]::ReadAllBytes((Join-Path $repositoryRoot "manifest.json"))
$sourceManifest = [System.Text.Encoding]::UTF8.GetString($sourceManifestBytes) | ConvertFrom-Json
$version = [string]$sourceManifest.version
$fixtureRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("catan-bga-package-test-" + [Guid]::NewGuid().ToString("N"))

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        throw "Package test failed: $Message"
    }
}

function Assert-BytesEqual {
    param([byte[]]$Actual, [byte[]]$Expected, [string]$Message)
    Assert-True ([Convert]::ToBase64String($Actual) -ceq [Convert]::ToBase64String($Expected)) $Message
}

function Read-Package {
    param([string]$ArchivePath)
    $files = @{}
    $archive = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
    try {
        foreach ($entry in $archive.Entries) {
            Assert-True (-not $files.ContainsKey($entry.FullName)) "Duplicate archive entry: $($entry.FullName)"
            Assert-True ($entry.LastWriteTime.ToString("yyyy-MM-ddTHH:mm:ss") -eq "2000-01-01T00:00:00") "Unfixed timestamp: $($entry.FullName)"
            $inputStream = $entry.Open()
            $buffer = New-Object System.IO.MemoryStream
            try {
                $inputStream.CopyTo($buffer)
                $files[$entry.FullName] = $buffer.ToArray()
            }
            finally {
                $buffer.Dispose()
                $inputStream.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }
    return $files
}

function Assert-Package {
    param([string]$ArchivePath, [string]$TargetBrowser)
    Assert-True (Test-Path -LiteralPath $ArchivePath -PathType Leaf) "Missing $TargetBrowser archive"
    $files = Read-Package $ArchivePath
    Assert-True ($files.Count -eq $runtimeFiles.Count) "$TargetBrowser has an unexpected runtime file count"
    Assert-True ((@($files.Keys | Sort-Object) -join "`n") -ceq (@($runtimeFiles | Sort-Object) -join "`n")) "$TargetBrowser archive file list differs from the runtime allowlist"

    foreach ($relativePath in $runtimeFiles) {
        if ($relativePath -ne "manifest.json") {
            $expected = [System.IO.File]::ReadAllBytes((Join-Path $fixtureRoot $relativePath))
            Assert-BytesEqual $files[$relativePath] $expected "$TargetBrowser changed $relativePath"
        }
    }

    $manifest = [System.Text.Encoding]::UTF8.GetString($files["manifest.json"]) | ConvertFrom-Json
    foreach ($field in @(
        "manifest_version", "version", "name", "description", "homepage_url",
        "permissions", "host_permissions", "icons", "action",
        "content_security_policy", "content_scripts"
    )) {
        $actual = $manifest.$field | ConvertTo-Json -Depth 100 -Compress
        $expected = $sourceManifest.$field | ConvertTo-Json -Depth 100 -Compress
        Assert-True ($actual -ceq $expected) "$TargetBrowser changed the shared manifest field $field"
    }

    if ($TargetBrowser -eq "Firefox") {
        Assert-True ((@($manifest.background.scripts) -join ",") -eq "background.js") "Firefox must use background.scripts"
        Assert-True ($null -eq $manifest.background.PSObject.Properties["service_worker"]) "Firefox must not retain service_worker"
        $gecko = $manifest.browser_specific_settings.gecko
        Assert-True ($gecko.id -eq "catan-bga-analyzer@soft2u.ro") "Firefox add-on ID changed"
        Assert-True ($gecko.strict_min_version -eq "140.0") "Firefox must require the built-in data-consent version"
        Assert-True ((@($gecko.data_collection_permissions.required) -join ",") -eq "websiteContent,browsingActivity") "Firefox data declaration does not match the board and source-table transfer"
        foreach ($field in @("update_url", "minimum_chrome_version", "key")) {
            Assert-True ($null -eq $manifest.PSObject.Properties[$field]) "Firefox retained Chromium metadata: $field"
        }
    }
    else {
        Assert-True ($manifest.background.service_worker -eq "background.js") "$TargetBrowser must retain the service worker"
        Assert-True ($null -eq $manifest.background.PSObject.Properties["scripts"]) "$TargetBrowser contains Firefox background metadata"
        Assert-True ($null -eq $manifest.PSObject.Properties["browser_specific_settings"]) "$TargetBrowser contains Mozilla metadata"
        if ($TargetBrowser -eq "Chrome") {
            Assert-BytesEqual $files["manifest.json"] $sourceManifestBytes "Default Chrome manifest must remain byte-for-byte unchanged"
        }
        else {
            Assert-True ($null -eq $manifest.PSObject.Properties["update_url"]) "Edge must not contain a Chrome update URL"
        }
    }
}

try {
    foreach ($relativePath in ($runtimeFiles + @("scripts/package.ps1", "manifests/firefox.json"))) {
        $destination = Join-Path $fixtureRoot $relativePath
        New-Item -ItemType Directory -Path ([System.IO.Path]::GetDirectoryName($destination)) -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $repositoryRoot $relativePath) -Destination $destination
    }
    [System.IO.File]::WriteAllText((Join-Path $fixtureRoot "not-for-release.txt"), "Source-only files must not be packaged.")
    $packager = Join-Path $fixtureRoot "scripts/package.ps1"
    $distPath = Join-Path $fixtureRoot "dist"
    $archives = @{
        Chrome = Join-Path $distPath "catan-bga-analyzer-v$version.zip"
        Firefox = Join-Path $distPath "catan-bga-analyzer-firefox-v$version.zip"
        Edge = Join-Path $distPath "catan-bga-analyzer-edge-v$version.zip"
    }

    & $packager | Out-Null
    Assert-True (@(Get-ChildItem -LiteralPath $distPath -File).Count -eq 1) "The default build must create only the legacy Chrome ZIP"
    Assert-Package $archives.Chrome "Chrome"
    Write-Output "PASS: default Chrome package and original manifest"

    & $packager -Browser Firefox | Out-Null
    Assert-Package $archives.Firefox "Firefox"
    Write-Output "PASS: Firefox manifest, shared runtime, and data declarations"

    & $packager -Browser Edge | Out-Null
    Assert-Package $archives.Edge "Edge"
    Write-Output "PASS: Edge manifest and shared runtime"

    $individualHashes = @{}
    foreach ($targetBrowser in @("Chrome", "Firefox", "Edge")) {
        $individualHashes[$targetBrowser] = (Get-FileHash -LiteralPath $archives[$targetBrowser] -Algorithm SHA256).Hash
    }
    foreach ($build in 1..2) {
        & $packager -Browser All | Out-Null
        Assert-True (@(Get-ChildItem -LiteralPath $distPath -File).Count -eq 3) "All must create exactly the three named browser archives"
        foreach ($targetBrowser in @("Chrome", "Firefox", "Edge")) {
            Assert-Package $archives[$targetBrowser] $targetBrowser
            $hash = (Get-FileHash -LiteralPath $archives[$targetBrowser] -Algorithm SHA256).Hash
            Assert-True ($hash -eq $individualHashes[$targetBrowser]) "$targetBrowser output changed between individual and repeated All builds"
        }
    }
    Assert-BytesEqual ([System.IO.File]::ReadAllBytes((Join-Path $fixtureRoot "manifest.json"))) $sourceManifestBytes "Packaging modified the source manifest"
    Write-Output "PASS: All targets, deterministic archives, and unchanged source manifest"

    Remove-Item -LiteralPath (Join-Path $fixtureRoot "background.js")
    $failure = $null
    try {
        & $packager -Browser Firefox | Out-Null
    }
    catch {
        $failure = $_.Exception.Message
    }
    Assert-True ($failure -like "*Required runtime file is missing: background.js*") "A missing runtime file must stop the build"
    Assert-True (@(Get-ChildItem -LiteralPath $distPath -File).Count -eq 3) "A failed build left temporary artifacts"
    foreach ($targetBrowser in @("Chrome", "Firefox", "Edge")) {
        $hash = (Get-FileHash -LiteralPath $archives[$targetBrowser] -Algorithm SHA256).Hash
        Assert-True ($hash -eq $individualHashes[$targetBrowser]) "A failed build changed the existing $targetBrowser archive"
    }
    Write-Output "PASS: missing-runtime failure preserves completed archives"
}
finally {
    if (Test-Path -LiteralPath $fixtureRoot) {
        Remove-Item -LiteralPath $fixtureRoot -Recurse -Force
    }
}

Write-Output "All package integration tests passed."
