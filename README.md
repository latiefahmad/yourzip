<h1 align="center">YourZip</h1>

<p align="center">
  Extract huge archives in place. The archive gives its space back as the files<br>
  come out, so you only need free space for the output, not for the output <em>and</em> the archive.
</p>

<h4 align="center">
  <a href="https://latief.id/yourzip">Download</a> |
  <a href="#quick-start">Quick start</a> |
  <a href="docs/cli.md">Command line</a> |
  <a href="#safety">Safety</a> |
  <a href="docs/how-it-works.md">How it works</a> |
  <a href="#support">Support</a>
</h4>

<p align="center">
  <a href="https://github.com/latiefahmad/yourzip/actions/workflows/ci.yml"><img src="https://github.com/latiefahmad/yourzip/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
  <a href="https://scorecard.dev/viewer/?uri=github.com/latiefahmad/yourzip"><img src="https://api.scorecard.dev/projects/github.com/latiefahmad/yourzip/badge" alt="OpenSSF Scorecard" /></a>
  <a href="#license"><img src="https://img.shields.io/badge/license-MIT%20OR%20Apache--2.0-blue.svg" alt="MIT or Apache-2.0 licensed" /></a>
  <img src="https://img.shields.io/badge/platform-linux%20%7C%20windows%20%7C%20macos-blue.svg" alt="Linux, Windows and macOS" />
</p>

<p align="center">
  <img src="docs/media/yourzip.gif" width="720" alt="YourZip extracts the last part of the archive, then cuts it off the archive file, so the disk never holds the archive and all the files at once" />
</p>

YourZip is a free, open-source archive extractor for Windows, macOS and Linux, with a desktop app, a command line tool and a Rust library. It extracts ZIP, 7z, RAR, tar and split archives in place, for when there is not enough disk space to extract an archive next to itself, such as a large game download on a nearly full disk.

A 180 GB game download that unpacks to 200 GB needs 380 GB of disk with WinRAR, 7-Zip or `unzip`, because the archive and everything extracted from it have to exist at the same time. YourZip needs a little over 200 GB: it extracts from the end and cuts each finished part off the archive file as it goes.

It checks that the extraction will fit before it changes anything, verifies every file's checksum, and can be stopped or crash at any moment and pick up where it left off.

## Download

**[Download YourZip](https://latief.id/yourzip)**

| System | File |
|---|---|
| Windows 10 and 11 (x64) | `YourZip-x64-setup.exe`, or `YourZip-x64.msi` for deployment tools |
| Windows 10 and 11 (x64), portable | `YourZip-x64-portable.zip` |
| macOS, Apple Silicon | `YourZip-aarch64.dmg` |
| macOS, Intel | `YourZip-x86_64.dmg` |
| Linux | `YourZip-x86_64.AppImage`, `yourzip_amd64.deb` or `yourzip-x86_64.rpm` |

The Windows and macOS installers and the `.deb` and `.rpm` packages add `yourzip` (and its short name `yz`) to your `PATH`. The Windows and macOS builds are not code-signed yet: on Windows choose **More info**, then **Run anyway**; on macOS 15 and later, allow the app under System Settings, Privacy & Security.

Every release file is built by [the release workflow](.github/workflows/release.yml) and carries signed build provenance. Check a download with:

```sh
gh attestation verify YourZip-x64-setup.exe --repo latiefahmad/yourzip
```

The files themselves are published on the [releases page](https://github.com/latiefahmad/yourzip/releases).

## Quick start

**Desktop app.** Run the installer, right-click an archive, choose **YourZip**, then **Extract here**. On Windows 11 the menu is under **Show more options**. To pick the destination first, choose **Extract files…** instead.

**Command line.**

```sh
yourzip check game.zip      # will it fit? changes nothing
yourzip extract game.zip    # extract in place, then remove the archive
yourzip list game.zip       # what is inside
yourzip test game.zip       # read every file and verify its checksum
```

`check` prints the space plan before anything is touched. `extract` asks for confirmation, writes every file, verifies it, and only then cuts those bytes off the archive. The full option list, JSON output and exit codes are in [docs/cli.md](docs/cli.md). The app's settings are in [docs/settings.md](docs/settings.md).

## Why in place

The same 200 MB of game data (21 files), packed by the real tools, extracted on a 220 MiB disk with about 50 MB free:

| Archive | `unzip` / 7-Zip | YourZip |
|---|---|---|
| ZIP, 180 MB | ran out of space at file 6 of 21 | finished, every file byte-identical |
| 7z from 7-Zip 25.01, `-ms=20m` (10 solid blocks) | needs 380 MB | finished in 0.64 s, every file byte-identical |
| 7z from 7-Zip with default settings (1 solid block) | needs 380 MB | refused before touching anything: one solid block can't be freed until all of it is out |

Measured on Fedora 43, Intel Core i7-14700HX, SK Hynix NVMe SSD, warm page cache; the disk-space runs used a 220 MiB tmpfs to stand in for a full laptop disk. Speed comes from decompressing files in parallel, so an archive holding one giant file extracts at the speed of a single core.

The extra space YourZip needs beyond the output is about the size of the largest single unit it can free at once: one file for ZIP and tar, one solid block for 7z. On filesystems that can punch holes (ext4, XFS, btrfs, tmpfs), a large file stored or deflated in a ZIP, or in a tar, frees its archive bytes every 256 MiB while it is extracted. `yourzip check` computes the exact figure for any archive.

## Safety

YourZip destroys the archive as it extracts, so it is built around never losing a file that has not safely landed on disk.

- **Nothing changes until the plan fits.** The space check replays the whole extraction to find the moment that needs the most free space, not just the total.
- **A file is written, flushed to the physical disk and renamed into place before the part of the archive holding it is cut off.** A crash leaves either the file or its bytes in the archive, never neither.
- **Damage stops the run where it is.** Every file's checksum is verified as it is extracted. A damaged file is not written, and it stays in the archive along with everything before it.
- **Hostile archives are refused before anything is deleted:** paths that escape the output folder, overlapping or duplicate entries, names that differ only in case, and links where other entries need a folder. Setuid and setgid bits are never restored, and links are created only after every regular file is written.
- **A hard-linked archive is left alone**, since shrinking it would shrink every name it has. `--keep-archive` still extracts it.

What it cannot protect against: if the download itself is damaged, the files before the damaged spot are extracted and the archive is partly gone. Use `--verify-first` when the archive can't be downloaded again and has no `.sfv` file. On btrfs or APFS, space held by a snapshot that includes the archive is not freed until the snapshot is deleted.

YourZip has no networking code and no networking library, and CI fails if an HTTP, TLS or socket crate enters the dependency tree ([deny.toml](deny.toml)). It collects nothing and sends nothing.

## Supported formats

| Format | Notes |
|---|---|
| ZIP, ZIP64, self-extracting ZIP | Stored, Deflate, Deflate64, bzip2, LZMA, PPMd, XZ and Zstandard; ZipCrypto and AES passwords. Freed one file at a time. |
| 7z, solid and non-solid | LZMA, LZMA2, BCJ, bzip2, Deflate, PPMd, Zstandard, LZ4 and Brotli. Freed one solid block at a time; a single-block archive needs room for the whole block. |
| tar, `.tar.gz`, `.tar.bz2`, `.tar.xz`, `.tar.zst` | Long names, symlinks and hard links. Compressed tar is extracted from the front and frees used bytes where the filesystem can punch holes; otherwise use `--keep-archive`. |
| RAR 4 and RAR 5, single files and volume sets | Release builds only, decoded by UnRAR. Passwords, encrypted file names, and one file at a time. Solid RAR extracts only with `--keep-archive`. |
| Split archives | `.001`, `.002`, ... sets and native split ZIP (`.z01`, ..., `.zip`). Each volume is deleted once every file reaching into it is out. |

Anything a format cannot free in place is refused before the archive is touched, with a message naming `--keep-archive` when that mode can extract it. [docs/formats.md](docs/formats.md) has the design notes for each format.

## Installation

### Command line only

Linux and macOS:

```sh
curl -fsSL https://raw.githubusercontent.com/latiefahmad/yourzip/main/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/latiefahmad/yourzip/main/install.ps1 | iex
```

Both download the build for your machine from the latest release, check it against its published SHA-256 checksum, and install `yourzip` and `yz` for your user only, with the man page and shell completions. No root or administrator rights.

### Package managers

The manifests for Homebrew, Scoop, Chocolatey, winget, the AUR, Flatpak and Snap are kept in [packaging/](packaging/README.md), but none of them is published yet. Until a channel is listed as live there, a package under one of these names does not come from this project.

### With Cargo

Once the crates are on crates.io, `cargo install yourzip` builds the command line tool from source. The engine is a library too: `yourzip-core`. It reads every format but RAR; `cargo install yourzip --features rar` adds RAR support, which compiles UnRAR's C++ source under its own [license](#license) and needs a C++ compiler.

With [cargo-binstall](https://github.com/cargo-bins/cargo-binstall), `cargo binstall yourzip` downloads the release build for your system instead of compiling it, with RAR support, on Linux, macOS and Windows (x64; Arm on Linux and macOS).

### From source

With [Rust](https://rustup.rs) (the version is pinned in `rust-toolchain.toml` and installed automatically):

```sh
git clone https://github.com/latiefahmad/yourzip.git
cd yourzip
cargo build --release
```

The binaries are `target/release/yourzip` and `target/release/yourzip-gui` (`.exe` on Windows). Building the desktop app on Linux needs the fontconfig headers (`libfontconfig1-dev` or `fontconfig-devel`). `cargo build --release --features rar` adds RAR support, as in the release builds; it needs a C++ compiler.

### Shell completions and man page

```sh
yourzip completions bash > ~/.local/share/bash-completion/completions/yourzip
yourzip completions zsh > "${fpath[1]}/_yourzip"
yourzip completions fish > ~/.config/fish/completions/yourzip.fish
yourzip completions powershell >> $PROFILE

yourzip man > ~/.local/share/man/man1/yourzip.1    # then: man yourzip
```

## Support

YourZip is free and open source, and it stays that way. Support its maintenance, macOS signing, more formats and an outside security review:

<p>
  <a href="https://saweria.co/latiefahmad"><img src="assets/saweria.png" width="20" height="20" alt="" /> Saweria</a> |
  <a href="https://github.com/sponsors/latiefahmad">GitHub Sponsors</a> |
  <a href="https://buymeacoffee.com/latiefahmad">Buy Me a Coffee</a>
</p>

[yourzip.dev/sponsor](https://yourzip.dev/sponsor.html) has the details, including options for companies that embed `yourzip-core`. Sponsors from 10 USD a month are listed here, and companies from 100 USD a month with their logo.

## Development

More than 130 tests run on Linux, macOS and Windows for every change. Crash tests kill the process at every step where it writes a file, saves its progress or cuts the archive, then resume and compare every extracted file byte for byte. Damaged and hostile archives are part of the suite. [AGENTS.md](AGENTS.md) has the rules, and [CONTRIBUTING.md](CONTRIBUTING.md) explains how to build and test. [docs/releasing.md](docs/releasing.md) describes how a release is tagged and published.

Bug reports, especially from filesystems and operating systems not covered by CI, are welcome.

## License

YourZip is licensed under either of [Apache License, Version 2.0](LICENSE-APACHE) or [MIT license](LICENSE-MIT), at your option.

It is derived from [HatchZip](https://github.com/xevrion/hatchzip) by Yash Bavadiya, whose copyright notice the MIT license in this repository keeps. The name, the icon and the website are new.

RAR archives are decoded by the UnRAR source code, which is freeware under its own [license](LICENSE-UNRAR): free to use for extracting RAR archives, but not to build a RAR compatible archiver. It is compiled in only with the `rar` cargo feature, which is off by default, so `cargo install yourzip`, the crates on crates.io and distribution builds are open source throughout and need no C++ compiler. The release builds on the [releases page](https://github.com/latiefahmad/yourzip/releases) have it on, and every release download includes `LICENSE-UNRAR`.

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in YourZip by you, as defined in the Apache-2.0 license, shall be dual licensed as above, without any additional terms or conditions.
