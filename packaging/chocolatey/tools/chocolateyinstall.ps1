$ErrorActionPreference = 'Stop'

# YourZip-x64-setup.exe is an Inno Setup installer that always installs for
# the current user (PrivilegesRequired=lowest in packaging/windows/yourzip.iss).
# It runs on ARM64 Windows through its x64 emulation, so there is no 32-bit
# or ARM64 download.
$packageArgs = @{
  packageName    = $env:ChocolateyPackageName
  fileType       = 'exe'
  url64bit       = 'https://github.com/latiefahmad/yourzip/releases/download/yourzip-v1.0.0/YourZip-x64-setup.exe'
  checksum64     = 'c031cb65854cf9f3729f45148b8fa46f42134e86d56991ef40a726ad31b10e61'
  checksumType64 = 'sha256'
  softwareName   = 'YourZip'
  silentArgs     = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-'
  validExitCodes = @(0)
}

Install-ChocolateyPackage @packageArgs
