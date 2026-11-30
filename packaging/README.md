# Packaging

How each download on the releases page is made. The release workflow
(`.github/workflows/release.yml`) does all of it on a tag; this is what it
runs, so any step can be repeated by hand.

| Download | Contents | Built with | On |
|---|---|---|---|
| `yourzip-<arch>-<os>.tar.gz`, `yourzip-x86_64-windows.zip` | The CLI, man page, completions | `cargo build`, `tar`, `7z` | Each OS |
| `YourZip-x64-setup.exe` | App, CLI (`yourzip.exe` and `yz.exe`) | [Inno Setup 6](https://jrsoftware.org/isinfo.php) | Windows |
| `YourZip-x64.msi` | The same as the setup | [WiX Toolset 5](https://wixtoolset.org) | Windows |
| `YourZip-x64-portable.zip` | The setup's files, nothing to install; the app adds the right-click menu from Settings | `7z` | Windows |
| `YourZip-aarch64.dmg`, `YourZip-x86_64.dmg` | `YourZip.app`, with the CLI and man page inside | `hdiutil`, `codesign` | macOS |
| `yourzip_amd64.deb`, `yourzip-x86_64.rpm` | App, CLI, `yz` link, man pages, completions, menu entry, icons | [nfpm](https://nfpm.goreleaser.com) | Ubuntu 22.04 |
| `YourZip-x86_64.AppImage` | App | [linuxdeploy](https://github.com/linuxdeploy/linuxdeploy), [appimagetool](https://github.com/AppImage/appimagetool) | Ubuntu 22.04 |

Every file gets a `.sha256` next to it. Every package is installed and run
before anything is published: in clean Ubuntu 22.04 and Fedora containers
for the .deb and .rpm, by a silent install and uninstall of the setup and
of the MSI on the Windows runner, and by opening the dmg on the Mac runner.

The AUR, winget, Homebrew, Scoop, Chocolatey, Flathub and Snap manifests
are in this folder too: see [Package managers](#package-managers).

The manifests carry the version and checksums of the last release they were
written for. For the first YourZip release there is no such release yet, so
the checksums still in them belong to the project this one was forked from:
fill in the published ones by hand after `yourzip-v.1.0.0` is out, or run
`packaging/update-manifests.py` once a release the script can read exists.
The maintainer fields name the GitHub profile rather than an email address
for the same reason: put your own address in before publishing anywhere.

The Windows and macOS jobs build the app next to the CLI and package both.
The Linux packages have a job of their own on Ubuntu 22.04: the app links
the C library and fontconfig, so it's built on the oldest system it should
run on, while the CLI inside is the static musl build from the tarball.

## Why these tools

One tool for everything, [cargo-packager](https://github.com/crabnebula-dev/cargo-packager),
was the other candidate. It's maintained, but its releases ship no binaries
(the latest, 0.11.8, is from November 2025), so every CI job would compile
it first, and the Windows requirements below would need NSIS hooks anyway.
These tools are all prebuilt, pinned by version and SHA-256, and each one
does one thing that's easy to check:

- **nfpm** writes .deb and .rpm from one YAML file, without dpkg or rpmbuild.
- **Inno Setup** is already on GitHub's Windows runners, installs per user
  without admin rights, and its Pascal code makes the PATH edit exact.
- **WiX** writes the MSI from one XML file. It's a .NET tool, installed at
  a fixed version by `build-msi.ps1`. It stays on version 5: WiX 6
  introduced the [Open Source Maintenance Fee](https://docs.firegiant.com/wix/osmf/),
  and WiX 7 won't build until its EULA is accepted.
- **hdiutil** and **codesign** come with macOS; an `.app` is a folder and a
  plist.
- **linuxdeploy** copies in any shared library the app links that isn't on
  every desktop, and **appimagetool** packs the folder. The AppImage runtime
  is pinned too, rather than downloaded at whatever version is newest.

## Icon

`assets/icon/yourzip.svg` is the drawing, on a 16 px grid. 16 and 24 px
have their own pixel-fitted drawings next to it. Everything else is generated
and committed, so packaging never needs librsvg:

```sh
python3 -I assets/icon/build.py   # needs rsvg-convert
```

It writes the PNGs in `assets/icon/png/`, `yourzip.ico` (16 to 256 px),
`yourzip.icns` (32 to 1024 px, covering 16 to 512 pt on normal and Retina screens) and the `hicolor` set in
`packaging/linux/icons/`. `site/favicon.svg` is a copy of the drawing.

## Linux: .deb and .rpm

`linux/nfpm.yaml` lists every file. It reads them from `dist/pkg/`:

```sh
cargo build --release --locked --bin yourzip-gui
mkdir -p dist/pkg/completions
cp path/to/static/yourzip target/release/yourzip-gui dist/pkg/
dist/pkg/yourzip man | gzip -9n > dist/pkg/yourzip.1.gz
dist/pkg/yourzip completions bash > dist/pkg/completions/yourzip.bash
dist/pkg/yourzip completions zsh > dist/pkg/completions/_yourzip
dist/pkg/yourzip completions fish > dist/pkg/completions/yourzip.fish
YOURZIP_VERSION=1.0.0 nfpm package -f packaging/linux/nfpm.yaml -p deb -t dist/yourzip_amd64.deb
YOURZIP_VERSION=1.0.0 nfpm package -f packaging/linux/nfpm.yaml -p rpm -t dist/yourzip-x86_64.rpm
sh packaging/linux/test-packages.sh   # docker; DOCKER=podman works too
```

The CLI is the static musl build from the
tarball, so the packages' only real dependency is the app's C library.
`linux/check-installed.sh` is what the container test checks.

Both packages install to `/usr`: `yourzip`, `yz` (a link to it) and
`yourzip-gui` in `/usr/bin`, `yourzip.1.gz` and `yz.1.gz` so
`man yourzip` and `man yz` work, bash, zsh and fish completions, the desktop
entry, AppStream metadata and icons. They don't add the right-click menu:
that lives in each user's home, and a package runs as root, so the app turns
it on.

Desktop entry and metadata checks:

```sh
desktop-file-validate packaging/linux/io.github.latiefahmad.yourzip.desktop
appstreamcli validate --no-net packaging/linux/io.github.latiefahmad.yourzip.metainfo.xml
```

## Linux: AppImage

```sh
sh packaging/linux/build-appimage.sh target/release/yourzip-gui
```

Build it on the oldest system it should run on: it uses that system's C
library. CI uses Ubuntu 22.04.

## Windows: setup

```powershell
cargo build --release --locked --bin yourzip-gui
# dist\payload: the files of yourzip-x86_64-windows.zip, plus yourzip-gui.exe
packaging\windows\build-setup.ps1 dist\payload 1.0.0
packaging\windows\test-setup.ps1 dist\YourZip-x64-setup.exe
```

The setup installs for the current user to
`%LOCALAPPDATA%\Programs\YourZip`, the folder `install.ps1` uses, with no
admin prompt. It adds a Start menu entry, an entry in Settings > Apps that
uninstalls it, `yz.exe` as a copy of `yourzip.exe`, the folder on the user
PATH, and YourZip under "Open with" for .zip, .7z, .tar, .tgz, .gz, .001,
.rar and .r00 files. It runs `yourzip-gui --register-shell` after
installing and `yourzip-gui --unregister-shell` before uninstalling.
Uninstalling removes all of it, PATH entry included.

The setup carries a full version resource (company, description, product
name, copyright, version), which Windows shows under Properties > Details
and antivirus engines read. Its compression (`lzma2/max`, solid) is left as
it is: any compressed installer holds high-entropy data, and there is no
measurement showing that another setting changes what the heuristic
engines report.

## Windows: MSI

```powershell
# dist\payload: the same folder as for the setup
packaging\windows\build-msi.ps1 dist\payload 1.0.0
packaging\windows\test-msi.ps1 dist\YourZip-x64.msi dist\YourZip-x64-setup.exe
```

`windows/yourzip.wxs` installs the same files to the same folder as the
setup, for the current user and without an admin prompt (`Scope="perUser"`):
`yourzip-gui.exe`, `yourzip.exe`, `yz.exe`, the PowerShell completion
script, the README and the three licenses. It adds the Start menu shortcut,
the folder to the user PATH, the same "Open with" keys as the setup, and an
entry in Settings > Apps with the icon and links to yourzip.dev and the
repository. A deferred custom action runs the installed
`yourzip-gui --register-shell` after the files are in, and
`--unregister-shell` before they are removed, each with a rollback action
that undoes it if the install fails later on. A new version replaces the
installed one (`MajorUpgrade`, keyed by the `UpgradeCode`, which never
changes); Windows Installer versions are three numbers, so a pre-release
like 0.2.0-beta.1 is built as 0.2.0.

The setup and the MSI are separate products to Windows, so each refuses to
install while the other is installed: the MSI with a launch condition on
the setup's uninstall entry, the setup by asking Windows Installer for a
product with the MSI's UpgradeCode. A per-user MSI has no key under
`HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall`: Windows
Installer keeps its Settings > Apps entry itself, so `test-msi.ps1` also
reads the installed product's name, version, publisher and links from
Windows Installer. It tries both refusals too.

`build-msi.ps1` checks that the payload holds exactly the files the `.wxs`
lists, since, unlike the setup, the MSI names each file. A file added to the
zip has to be added there too.

## Windows: signing

The release workflow can sign everything Windows runs with Authenticode:
`yourzip.exe` and `yourzip-gui.exe` right after the build, so the zip,
the setup and the MSI all carry signed copies (`yz.exe` is a copy of
`yourzip.exe`), then the setup and the MSI once they are built. The setup's
uninstaller is signed with the programs: Inno Setup writes it unsigned
first, and the setup is built with the signed copy (see `build-setup.ps1`).
Each signed file is checked for a valid, timestamped signature before it
replaces the unsigned one, and the install tests run on the signed
installers and check that every program they install is signed,
`unins000.exe` included.

A dry run on SignPath's `test-signing` policy is checked the same way,
except that the test certificate is self-signed, so a chain ending in an
untrusted root is accepted there (`TEST_CERTIFICATE` in the workflow). A
tag never accepts it, so a release can't ship with the test certificate.

Signing runs when one of the two services below is set up, and is skipped
otherwise; the workflow log says which one it used. Builds of a tag are
signed only when the repository variable `SIGN_RELEASES` is `true`, so a
release can still go out unsigned while the release certificate is set up.
Dry runs (the workflow run by hand without a tag) are signed only
when the repository variable `SIGN_DRY_RUNS` is `true`, since a signing
policy can wait for a person to approve each request. If both services are
set up, SignPath is used.

Secrets and variables are created under the repository's Settings >
Secrets and variables > Actions.

**SignPath** ([signpath.io](https://signpath.io); free for open source
through the [SignPath Foundation](https://signpath.org)):

1. In the SignPath project, add the predefined trusted build system
   "GitHub.com" and link it to the project.
2. Create two artifact configurations with the slugs `programs` and
   `installers`, from `.signpath/artifact-configurations/programs.xml` and
   `installers.xml`. SignPath keeps artifact configurations in the project,
   so these files are the copies to paste in; change both together.
3. Create a signing policy, and an API token for a user that can submit
   signing requests with it.

| Kind | Name | Value |
|---|---|---|
| Secret | `SIGNPATH_API_TOKEN` | The API token |
| Variable | `SIGNPATH_ORGANIZATION_ID` | The organization ID |
| Variable | `SIGNPATH_PROJECT_SLUG` | The project slug |
| Variable | `SIGNPATH_SIGNING_POLICY_SLUG` | The signing policy slug, such as `release-signing` |

The workflow uploads the files to sign as the artifacts `signing-programs`
and `signing-installers`, which SignPath downloads (the Windows job has
`actions: read` for that), and waits up to 2.5 hours for each request. The
publish job leaves those two artifacts out, since they hold unsigned
copies.

With the SignPath Foundation's production certificate, a person approves
each signing request in the SignPath web app; the test certificate signs at
once. A release sends two requests, the programs first and then the
installers built from them, so watch for the second one too. A request left
unapproved for 2.5 hours fails the Windows job, and with it the release.

**Azure Artifact Signing** (formerly Trusted Signing): an Artifact Signing
account with a certificate profile, and an app registration with a client
secret that has the "Artifact Signing Certificate Profile Signer" role on
the account.

| Kind | Name | Value |
|---|---|---|
| Secret | `AZURE_TENANT_ID` | The directory (tenant) ID |
| Secret | `AZURE_CLIENT_ID` | The app registration's client ID |
| Secret | `AZURE_CLIENT_SECRET` | The app registration's client secret |
| Variable | `AZURE_SIGNING_ENDPOINT` | The account's endpoint, such as `https://eus.codesigning.azure.net/` |
| Variable | `AZURE_SIGNING_ACCOUNT` | The signing account name |
| Variable | `AZURE_CERTIFICATE_PROFILE` | The certificate profile name |

Files are signed with SHA-256 and timestamped by
`http://timestamp.acs.microsoft.com`.

Either way, the uninstaller the setup writes on the user's machine
(`unins000.exe`) is not signed: Inno Setup signs it while compiling, through
its `SignTool` setting, which needs a signing command on the build machine
rather than a service the workflow calls afterwards.

## macOS: dmg

```sh
cargo build --release --locked --bin yourzip-gui --target aarch64-apple-darwin
sh packaging/macos/build-dmg.sh aarch64 \
    target/aarch64-apple-darwin/release/yourzip-gui dist/yourzip-aarch64-macos
sh packaging/macos/test-dmg.sh dist/YourZip-aarch64.dmg
```

The last argument of `build-dmg.sh` is the unpacked CLI tarball for the same
architecture. `macos/Info.plist` declares zip, 7z and tar as documents
YourZip can open, so it shows up in Finder's "Open With" without replacing
Archive Utility as the default.

The app is signed ad hoc, not with a Developer ID, and not notarized, so
macOS asks before the first launch:

- macOS 15 and later: open YourZip, close the warning, then go to System
  Settings > Privacy & Security and click "Open Anyway".
- macOS 14 and earlier: Control-click YourZip in Applications, choose Open,
  then Open again.
- Or, in Terminal: `xattr -dr com.apple.quarantine /Applications/YourZip.app`

The CLI and its man page are inside the app. To use them from a terminal:

```sh
sudo mkdir -p /usr/local/bin /usr/local/share/man/man1
sudo ln -sf /Applications/YourZip.app/Contents/MacOS/yourzip /usr/local/bin/yourzip
sudo ln -sf /Applications/YourZip.app/Contents/MacOS/yourzip /usr/local/bin/yz
sudo ln -sf /Applications/YourZip.app/Contents/Resources/man/man1/yourzip.1 /usr/local/share/man/man1/yourzip.1
```

## Package managers

The manifests for the AUR, winget, Homebrew, Scoop, Chocolatey, Flathub and
Snap live here, ready to submit. They install the release downloads above,
checked against their published `.sha256`, except the AUR `yourzip`
package, the homebrew-core formula, the Flatpak and the snap, which build
from the tagged source. The Flatpak and the snap build without the `rar`
feature, since UnRAR's license is not a free software license.

| Folder | Package | Installs |
|---|---|---|
| `aur/yourzip-bin/` | AUR `yourzip-bin`, x86_64 | CLI, `yz`, app, man pages, completions, menu entry, icons, licenses. The CLI is the static tarball build, the app comes from the .deb |
| `aur/yourzip/` | AUR `yourzip`, x86_64 and aarch64 | The same files, built from source with `cargo build --release` |
| `winget/manifests/l/LatiefAhmad/YourZip/<version>/` | winget `LatiefAhmad.YourZip` | `YourZip-x64-setup.exe`, per user, silent. Not the MSI yet: see below |
| `homebrew/Formula/yourzip.rb` | tap formula, macOS and Linux, arm64 and x86_64 | CLI, `yz`, man pages, completions, from the tarballs |
| `homebrew/Casks/yourzip.rb` | tap cask, macOS | `YourZip.app` from the dmg, plus the CLI, `yz` and man page inside it |
| `homebrew/core/yourzip.rb` | for a later homebrew-core pull request | CLI built from source |
| `scoop/yourzip.json` | Scoop | CLI and `yz` from `yourzip-x86_64-windows.zip` |
| `chocolatey/` | Chocolatey `yourzip` | `YourZip-x64-setup.exe`, per user, silent. See [chocolatey/README.md](chocolatey/README.md) |
| `flatpak/` | Flathub `io.github.latiefahmad.yourzip`, x86_64 and aarch64 | App and CLI, built from source, no RAR. See [flatpak/README.md](flatpak/README.md) |
| `snap/` | Snap Store `yourzip`, amd64 and arm64 | App and CLI, built from source, no RAR. See [snap/README.md](snap/README.md) |

The formula and the cask both put `yourzip` on PATH, so a Mac user
installs one or the other: the cask when they want the app too.

winget lists only the setup. Its manifests can list an MSI next to it for
the same architecture and scope, since installers differ by type, but the
ones in this folder were carried over from before the first release, so
their checksums still belong to the project this one was forked from. Fill
in the published ones after `yourzip-v.1.0.0` is out, or run
`update-manifests.py` once a release it can read exists; it only swaps the
checksums of installers a manifest already lists. `YourZip-x64.msi` ships
with 1.0.0, so it can be added as a second installer with `InstallerType:
wix` and an `AppsAndFeaturesEntries` entry carrying the MSI's `UpgradeCode`
(in `windows/yourzip.wxs`), plus `YourZip-x64.msi` in `ASSETS` in the script.

### After each release

The release workflow runs `update-manifests.py` after publishing and
uploads the result as the `package-manifests` artifact of the run. It
pushes nothing. To do the same by hand:

```sh
python3 packaging/update-manifests.py yourzip-v.<version>
git diff packaging
```

It reads the version the manifests are at now, downloads that release's
`.sha256` files and the new release's, and swaps each checksum for the new
one of the same download, along with the version, the URLs, `pkgrel`, the
winget `ReleaseDate` and the winget version folder. A checksum it can't
match to a download stops it before it writes anything. Commit the result,
then publish each one as below. The Flatpak is updated by hand, as
[flatpak/README.md](flatpak/README.md) describes, since it names the tag's
commit and needs its crate list regenerated.

Chocolatey, Flathub and the Snap Store are published as their own READMEs
describe.

### Publishing, the first time

None of this is automated: each registry is published from the owner's own
account.

**AUR.** Create an account at <https://aur.archlinux.org/register> and add
an SSH public key under My Account. Then, for `yourzip-bin` and again for
`yourzip`:

```sh
git clone ssh://aur@aur.archlinux.org/yourzip-bin.git aur-yourzip-bin
cp packaging/aur/yourzip-bin/PKGBUILD aur-yourzip-bin/
cd aur-yourzip-bin
makepkg --printsrcinfo > .SRCINFO
makepkg -si                 # on Arch: build, install and try it once
namcap PKGBUILD *.pkg.tar.zst
git add PKGBUILD .SRCINFO
git commit -m "yourzip-bin 1.0.0"
git push origin HEAD:master
```

Cloning a name nobody has taken yet gives an empty repository, and the
first push creates the package. The AUR only accepts the `master` branch.
For later versions, copy the updated PKGBUILD, regenerate `.SRCINFO` and
push again.

**winget.** Either let `wingetcreate` fork and open the pull request, with a
GitHub token that has the `public_repo` scope:

```powershell
winget install Microsoft.WingetCreate
wingetcreate submit --token <token> packaging\winget\manifests\l\LatiefAhmad\YourZip\1.0.0
```

or fork [microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs),
copy the folder to the same path in the fork, and open the pull request by
hand. On Windows, check it first:

```powershell
winget validate --manifest packaging\winget\manifests\l\LatiefAhmad\YourZip\1.0.0
winget settings --enable LocalManifestFiles   # once, as administrator
winget install --manifest packaging\winget\manifests\l\LatiefAhmad\YourZip\1.0.0
```

The first pull request is reviewed by hand, the installer is scanned, and
a bot asks for the Microsoft CLA to be signed. Later versions go the same
way, or with `wingetcreate update LatiefAhmad.YourZip --version <version>
--urls <setup URL> --submit`.

**Homebrew.** Create a public repository named `latiefahmad/homebrew-tap` and
copy `Formula/` and `Casks/` into it:

```sh
gh repo create latiefahmad/homebrew-tap --public --clone
cp -r packaging/homebrew/Formula packaging/homebrew/Casks homebrew-tap/
cd homebrew-tap
git add Formula Casks
git commit -m "yourzip 1.0.0"
git push
brew install latiefahmad/tap/yourzip           # then check it works
brew test latiefahmad/tap/yourzip
```

`homebrew/core/yourzip.rb` is for later. homebrew-core takes software
that is notable enough (`brew audit --new` checks the stars, forks and
watchers) and builds it from source. When it qualifies, fork
[Homebrew/homebrew-core](https://github.com/Homebrew/homebrew-core), add
the file as `Formula/h/yourzip.rb`, run `brew audit --new --formula
yourzip`, `brew install --build-from-source yourzip` and `brew test
yourzip`, and open the pull request. Then drop the formula from the tap,
so the two don't shadow each other; the cask stays in the tap.

**Scoop.** Create a public bucket repository, for example from
[ScoopInstaller/BucketTemplate](https://github.com/ScoopInstaller/BucketTemplate),
named `latiefahmad/scoop-bucket`, and add the manifest as `bucket/yourzip.json`:

```sh
gh repo create latiefahmad/scoop-bucket --public --clone \
    --template ScoopInstaller/BucketTemplate
cp packaging/scoop/yourzip.json scoop-bucket/bucket/
cd scoop-bucket
git add bucket/yourzip.json
git commit -m "yourzip: Add version 1.0.0"
git push
```

The manifest's `checkver` and `autoupdate` let Scoop's own tools update it:
the template's scheduled workflow does that inside the bucket repository,
if it is left enabled. Once YourZip is well known, the same file can go to
[ScoopInstaller/Main](https://github.com/ScoopInstaller/Main) by pull
request.

## What the packages expect from `yourzip-gui`

- `--help` prints and exits without opening a window or needing a display:
  the Linux and macOS tests run it to prove the app starts.
- `--register-shell` and `--unregister-shell` exit when done, with no window.
- On Windows, the exe carries `assets/icon/yourzip.ico` as its first icon
  resource (the right-click menu, Start menu and "Open with" all show icon 0
  of the exe) and a version resource. `yourzip.exe` carries a version
  resource too (`crates/cli/build.rs`), with the same product and company
  names.
- On Linux, the window's Wayland app ID and X11 class are
  `io.github.latiefahmad.yourzip`, so the desktop shows the menu entry's icon.
- Inside an AppImage the program runs from a temporary mount, so
  `--register-shell` should point the menu at `$APPIMAGE`, not at its own path.
- On macOS, "Open With" and drops on the Dock icon arrive as an Apple Event,
  not as a command line argument.
