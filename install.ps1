# Installs YourZip on Windows from the latest release, or updates it.
#
#   irm https://raw.githubusercontent.com/latiefahmad/yourzip/main/install.ps1 | iex
#
# It downloads the Windows build, checks it against the published checksum,
# puts it in %LOCALAPPDATA%\Programs\YourZip and adds that folder to your
# PATH. No administrator rights needed.
#
# To remove it again:
#
#   $env:YOURZIP_UNINSTALL = 1; irm https://raw.githubusercontent.com/latiefahmad/yourzip/main/install.ps1 | iex

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Repo = 'latiefahmad/yourzip'
$Dir = Join-Path $env:LOCALAPPDATA 'Programs\YourZip'

function Get-UserPath {
    [Environment]::GetEnvironmentVariable('Path', 'User') -split ';' | Where-Object { $_ }
}

if ($env:YOURZIP_UNINSTALL) {
    Remove-Item Env:\YOURZIP_UNINSTALL
    Write-Host 'Removing YourZip' -ForegroundColor White
    Remove-Item -Recurse -Force $Dir -ErrorAction SilentlyContinue
    $kept = Get-UserPath | Where-Object { $_ -ne $Dir }
    [Environment]::SetEnvironmentVariable('Path', ($kept -join ';'), 'User')
    Write-Host 'Removed. Half-finished extractions keep their .yourzip files next to the archive.'
    return
}

$arch = $env:PROCESSOR_ARCHITECTURE
if ($arch -ne 'AMD64' -and $arch -ne 'ARM64') {
    throw "YourZip needs 64-bit Windows, this is $arch."
}
# ARM64 Windows runs the x64 build through its built-in emulation.
$name = 'yourzip-x86_64-windows'
$base = "https://github.com/$Repo/releases/latest/download"
if ($env:YOURZIP_VERSION) {
    $base = "https://github.com/$Repo/releases/download/$env:YOURZIP_VERSION"
}
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("yourzip-" + [Guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null

try {
    Write-Host 'Downloading YourZip for Windows' -ForegroundColor White
    $zip = Join-Path $tmp "$name.zip"
    $sum = Join-Path $tmp "$name.zip.sha256"
    Invoke-WebRequest -UseBasicParsing -Uri "$base/$name.zip" -OutFile $zip
    # Saved to a file and read back as text: GitHub serves it as binary, so
    # reading the response directly gives bytes, not the hash.
    Invoke-WebRequest -UseBasicParsing -Uri "$base/$name.zip.sha256" -OutFile $sum
    $expected = ((Get-Content -Raw $sum).Trim() -split '\s+')[0]
    $actual = (Get-FileHash -Algorithm SHA256 $zip).Hash
    if ($actual -ne $expected.ToUpper()) {
        throw 'The download does not match its checksum, nothing was installed.'
    }

    Write-Host "Installing to $Dir" -ForegroundColor White
    New-Item -ItemType Directory -Force -Path $Dir | Out-Null
    Expand-Archive -Force -Path $zip -DestinationPath $Dir
    Get-ChildItem $Dir | Unblock-File

    if ((Get-UserPath) -notcontains $Dir) {
        $paths = @(Get-UserPath) + $Dir
        [Environment]::SetEnvironmentVariable('Path', ($paths -join ';'), 'User')
        $env:Path = "$env:Path;$Dir"
        Write-Host "Added $Dir to your PATH. New terminals pick it up automatically."
    }

    # `yz` is the short name, unless some other program already answers to it.
    $otherYz = Get-Command yz -ErrorAction SilentlyContinue | Where-Object { $_.Source -ne (Join-Path $Dir 'yz.exe') }
    if ($otherYz) {
        Write-Host "Skipping the short name yz: $($otherYz.Source) already uses it."
    } else {
        Copy-Item -Force (Join-Path $Dir 'yourzip.exe') (Join-Path $Dir 'yz.exe')
    }

    $version = & (Join-Path $Dir 'yourzip.exe') --version
    Write-Host ''
    Write-Host "$version installed." -ForegroundColor Green
    Write-Host 'Try: yourzip check some-archive.zip (or the short name: yz check some-archive.zip)'
    Write-Host "Tab completion: add '. $Dir\yourzip-completion.ps1' to your `$PROFILE."
} finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
