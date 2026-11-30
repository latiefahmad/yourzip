# Command line

The `yourzip` command (short name `yz`) extracts, checks, lists and tests archives. It is the same engine the desktop app uses, with no window.

## Usage

### See whether it fits

```sh
yourzip check game.zip
```

```
game.zip  180.2 MB zip, 200.0 MB uncompressed in 22 entries
  available                    50.5 MB
  standard extraction needs    200.0 MB
  required                     29.9 MB (+5.0 MB reserved)
  available after              30.6 MB
```

`check` reads the archive's index and the disk's free space and changes nothing. "Standard extraction needs" is what extracting while keeping the archive requires; when that fits too, `check` says so. `yourzip check game.zip --keep-archive` shows the plan for keeping it.

### Extract

```sh
yourzip extract game.zip                 # into ./game/
yourzip extract game.zip -o D:\Games\Foo # somewhere else
yourzip x game.7z.001                    # split archive; any part's name works
yourzip x game.z01                       # split ZIP (game.z01, ..., game.zip); any part works
```

YourZip prints the same space plan, asks for confirmation, then extracts. When the extraction is complete, the archive has been removed and the files are in the output folder. For a split archive, each volume is deleted as soon as everything in it is extracted.

| Option | Effect |
|---|---|
| `-o, --output <dir>` | Output folder. Defaults to a folder named after the archive, next to it. It may hold other files, but none where the archive's files go, unless `--replace` is given. |
| `--keep-archive` | Keep the archive: a normal extraction that removes nothing. Space is required for all extracted files. No confirmation is asked. |
| `--only <path>` | Extract only this entry, or everything in this folder, and keep the archive. Repeat it for several. See [Extract some entries](#extract-some-entries). |
| `--replace` | Replace files that already exist in the output folder. See [Extract over existing files](#extract-over-existing-files). |
| `--skip-existing` | Keep files that already exist in the output folder instead of the archive's copies. |
| `--keep-free <size>` | Free space YourZip never uses, such as `500MB` or `10GB`. Default `2GB`, so the disk never fills to zero. |
| `--verify-first` | Read the whole archive and check every file's checksum before deleting anything. Takes extra time, recommended for downloads you can't easily get again. |
| `-y, --yes` | Skip the confirmation prompt. Required when not run from a terminal, unless `--keep-archive` is given. |
| `--nested` | After extracting, also extract the archives among the files it wrote, one level deep. See [Archives inside an archive](#archives-inside-an-archive). |
| `-q, --quiet` | Print only errors and prompts. |

### Keep the archive

```sh
yourzip extract game.zip --keep-archive
```

When the disk has room for the archive and all its files, `--keep-archive` extracts like any other tool and leaves the archive byte for byte as it was, for when it is needed again. The space check, path and collision checks, checksums and password handling are the same as for an extraction in place. If keeping the archive does not fit, YourZip says so, by how much, and what extracting in place would require instead.

An interrupted run resumes like any other, and goes on keeping the archive even when resumed without `--keep-archive`. An extraction that started in place cannot switch to keeping the archive, since part of it is already removed. `yourzip restore` on an archive being kept only discards the progress: the archive was never changed.

### Extract some entries

```sh
yourzip list game.zip
yourzip extract game.zip --only docs --only bin/tool.exe
```

`--only` takes a path as `list` shows it: a file, or a folder with everything inside it. Only those entries are extracted, with the folders above them; nothing else is written. `--only` implies `--keep-archive`, since the entries left out stay in the archive, so the archive is left byte for byte as it was and the space check counts only the selected files. A path that is not in the archive is refused before anything is written.

A hard link brings its target along, since the link is made from the extracted target. A symbolic link is extracted as it is, even when what it points to is left out. An interrupted run resumes with the same entries, with or without `--only`; resuming with entries that are not part of the selection is refused. It takes one archive at a time.

### Extract over existing files

```sh
yourzip extract patch.zip -o "D:\Games\Foo" --replace
```

YourZip does not overwrite files. When a file the archive contains already exists in the output folder, extraction is refused before anything is changed, unless `--replace` or `--skip-existing` is given, as for a game patch or a mod extracted over an installed game. In the desktop app, YourZip asks about each file instead: **Replace**, **Skip**, which keeps the existing file, or **Keep both**, which adds the archive's copy beside it as `name (2).ext`, with an option to do the same for the rest.

When the archive is removed during extraction, a skipped file's copy in the archive is not kept: it is extracted, then discarded, and the existing file stays.

With `--replace`, before anything is extracted, every existing file or link at the path of a file in the archive is moved into a `.yourzip-replaced` folder inside the output folder, keeping its relative path. The move is a rename on the same disk, so it needs no extra space and no data is copied; a link is moved, never followed. The replaced files are deleted when the extraction completes, and the ones to keep are moved back. The space plan is unchanged: the replaced files keep their space until the end.

- An interrupted run resumes as usual, with or without `--replace`: the progress file records that files were moved aside.
- `yourzip restore` moves the replaced files back to where they were. An extraction in place is the exception: a file already extracted there is no longer in the archive, so the file it replaced stays in `.yourzip-replaced`, and restore says how many did. With `--keep-archive`, every replaced file goes back.
- A folder is never replaced: a folder where the archive has a file, or a file where it needs a folder, is refused as before. So is a link on the way to any path, and an archive that contains `.yourzip-replaced` itself.

### Several archives

```sh
yourzip extract a.zip b.7z c.tar.gz
```

The archives are extracted one after another, each into its own folder, or all into the folder given with `-o`. The space for each one is checked just before it starts, so the space one archive frees is available to the next. The first archive that does not complete stops the run, and YourZip lists which archives were extracted, which one stopped and whether its progress is saved, and which were not started; the exit status is that archive's. `check`, `test` and `list` also take several archives, go through all of them, and exit with the status of the first one that did not succeed. Naming every volume of a split archive, as a shell pattern like `game.7z.*` does, counts as that archive once.

### Archives inside an archive

```sh
yourzip extract bundle.zip --nested
```

With `--nested`, once the archives given are extracted, YourZip looks among the files they wrote for archives and extracts those too, each into its own folder next to it. A file counts as an archive only when its name has an archive extension and its contents start with that format's signature, so a `.jar` or a `.docx` is left alone. It goes one level deep: archives inside those are not looked for. A split set counts once, by its first volume. Only files the run wrote are considered, never files that were already in the output folder.

YourZip lists the archives it found and asks once before extracting them, since each one is removed during its extraction; `--yes` skips the question. With `--keep-archive`, they are kept too and nothing is asked. As with several archives, the first one that does not complete stops the run. The desktop app does not have this option.

### Stop and resume

Press `Ctrl+C` and YourZip finishes the files it is writing, saves its progress and exits. A second `Ctrl+C` quits immediately, which is also safe. To continue, run the same command again:

```sh
yourzip extract game.zip
```

The same applies after a crash, a power cut, or running out of space because something else filled the disk. Progress lives in small files next to the archive: `game.zip.yourzip` and `game.zip.yourzip-tail`, and `game.zip.yourzip-folders` when the archive's folders have permissions or times to set. **Do not delete them while an extraction is unfinished**: they hold the archive's index, which is no longer inside the archive itself.

Anyone who supplies an archive could also supply progress files next to it, so YourZip follows them only to the archive's own files, and only for an extraction started on this computer. Every extraction notes its output folder in your user profile, outside the archive's folder, so a resume on the same computer needs no options, and progress files without that note are refused. That includes an extraction started on another computer: delete its progress files if you did not start it, or finish it with the release or computer that started it. An archive that holds files named like progress files is refused.

### Stop for good

To give up on an unfinished extraction instead, restore the archive:

```sh
yourzip restore game.zip
```

What is left of the archive becomes a normal archive again, holding exactly the entries not yet extracted, which 7-Zip, WinRAR, `unzip` or `tar` open as usual. The files already extracted stay in the output folder. Restore only appends a new index, so it needs only the free space that index takes, and if it is interrupted, running it again finishes it.

### List and test

```sh
yourzip list game.7z    # what's inside, with sizes
yourzip test game.7z    # read every file and verify its checksum, writing nothing
```

Plain tar has no checksums for file contents, so `test` on a tar only proves every file can be read in full.

### Machine-readable output (JSON)

The `list` and `check` commands support `--json` for scripts and other tools:

```sh
yourzip list game.zip --json
yourzip check game.zip --json
```

Both commands emit one JSON document on stdout, using the same top-level envelope. The following is an example of a successful `list --json` result. A `check --json` result uses `space_plan` instead of `entries`:

```json
{
  "version": 1,
  "archives": [
    {
      "archive_path": "game.zip",
      "state": "fresh",
      "format": "zip",
      "archive_size_bytes": 123456,
      "entry_count": 1,
      "remaining_uncompressed_size_bytes": 4096,
      "entries": [
        {
          "path": "readme.txt",
          "kind": "file",
          "size_bytes": 4096,
          "mode": null,
          "modified_at": null,
          "encrypted": false,
          "hard_link_target": null
        }
      ],
      "error": null
    }
  ]
}
```

`version` identifies the JSON schema. `archives` contains one result for each distinct archive, in input order. A split archive appears once, with `archive_path` naming its first volume.

The archive metadata fields are:

| Field | Meaning |
|---|---|
| `archive_path` | Archive path, or the first volume of a split archive |
| `state` | `fresh` or `resuming`; `null` when the archive could not be opened |
| `format` | Archive format, or `null` when unavailable |
| `archive_size_bytes` | Original archive size in bytes; `null` when resuming or unavailable |
| `entry_count` | Number of entries still to extract |
| `remaining_uncompressed_size_bytes` | Uncompressed size still to extract, in bytes |

The `format` field can be `zip`, `split-zip`, `7z`, `tar`, `tar.gz`, `tar.bz2`, `tar.xz`, `tar.zst`, or `rar` when RAR support is enabled.

Fields that are unavailable are present as `null`, rather than omitted. For a resumed archive, `entry_count` and `remaining_uncompressed_size_bytes` describe only the entries and data still to extract. The original archive size is not reported because parts may already have been removed.

`list --json` adds an `entries` array. Each entry has:

| Field | Meaning |
|---|---|
| `path` | Safe archive member path, using `/` separators |
| `kind` | `file`, `directory`, `symlink` or `hard_link` |
| `size_bytes` | The size recorded by YourZip's archive model, in bytes |
| `mode` | The mode as the archive stores it, as an integer, or `null` when unavailable. ZIP usually includes the file-type bits (`33188` for a plain file); tar usually stores only the permission bits (`420`) |
| `modified_at` | Modification time in RFC 3339 UTC, or `null` |
| `encrypted` | Whether the entry is encrypted |
| `hard_link_target` | Target path for a hard link, otherwise `null` |

Paths containing invalid UTF-8 are represented using U+FFFD, the Unicode replacement character, matching the paths YourZip extracts.

`size_bytes` reports the archive model's value without estimating or recalculating it. Its meaning can depend on the format and entry type. TAR and RAR directory entries have a size of zero. TAR symbolic links use the byte length of their target path. TAR hard links use the target file's size when it can be found, otherwise zero. ZIP and 7z report the size supplied by their respective archive readers.

`check --json` adds a `space_plan` object:

| Field | Meaning |
|---|---|
| `needed_bytes` | Space required by the selected extraction mode |
| `available_bytes` | Usable available space |
| `reserved_bytes` | Space reserved by `--keep-free` |
| `fits_in_place` | Whether extraction fits while removing the archive |
| `fits_with_archive_kept` | Whether extraction fits while keeping the archive |
| `in_place_refusal_reason` | Why in-place extraction is unavailable, or `null` |

A fit field is `null` when that extraction mode cannot be selected. For example, a resumed extraction must continue in the mode recorded in its journal, so the alternative mode is `null`. An orphaned archive has no remaining space plan and reports `space_plan: null`.

When in-place extraction is refused, `check --json` exits with code `1`, sets `in_place_refusal_reason`, and leaves the archive result's `error` field as `null`. The archive can still be extracted with `--keep-archive` when that mode is supported.

Each archive result has an `error` field containing an error message or `null`. If one archive in a multi-archive command cannot be read, the other results are still emitted. The command continues through the inputs and exits with the status of the first archive that did not succeed.

JSON output is written only to stdout. Progress messages and errors are written to stderr. Existing exit codes are preserved, including exit code `3` for insufficient disk space.

### Exit status

| Code | Meaning |
|---|---|
| 0 | Success |
| 1 | Failure. If extraction had started, progress is saved. |
| 2 | Invalid command line |
| 3 | Not enough free space. Nothing was changed. |
| 4 | The archive is damaged. Nothing was deleted. |
| 5 | The archive is password protected and no correct password was given. |
| 130 | Paused with Ctrl+C. Run the same command to continue. |

With several archives, the status is that of the first archive that did not succeed.
