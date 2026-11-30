# Settings

Every setting in the desktop app, with its default.

Open them with **File > Settings…** (Ctrl+, or Cmd+, on macOS), or the gear at the top right of the window. Every change applies at once and is saved; the main window's own controls and the right-click menu's windows use the same settings.

The app is in English, Spanish, Hindi, Simplified Chinese and Turkish. It follows the system language until another is chosen under **Language**.

| Section | Setting | Default |
|---|---|---|
| General | **Language**: the system's, or English, Spanish, Hindi, Simplified Chinese or Turkish | The system language |
| General | **Appearance**: System, Light or Dark | System |
| General | **After extracting**: do nothing, or open the destination folder | Do nothing |
| General | **Close the progress window when extraction completes**, for the window the right-click menu opens | On |
| Extraction | **Remove the archive during extraction** | On |
| Extraction | **Verify archive before extracting** | Off |
| Extraction | **Reserved space**: free space left untouched on the destination drive, in GB | 2 GB |
| Extraction | **Default destination**: next to the archive, or always inside a chosen folder, each archive in a folder named after it. **Extract here** in the right-click menu still extracts next to the archive. A chosen folder that no longer exists, or is on a drive that is not connected, is not used: the archive is extracted next to itself | Next to the archive |
| Extraction | **When a file already exists**: ask, replace (as `--replace`), or skip (as `--skip-existing`) | Ask |
| Integration | **Show in the Explorer context menu** on Windows, **Show in the file manager's context menu** on Linux: the right-click menu entries | As installed |
| Advanced | The settings file's location, and **Reset all settings** | |

The settings file is `%APPDATA%\YourZip\settings.json` on Windows, `~/Library/Application Support/YourZip/settings.json` on macOS and `~/.config/yourzip/settings.json` on Linux. A missing or damaged file, or a value the app does not recognize, means the default for that setting.
