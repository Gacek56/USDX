## About this branch: File encoding tool

This branch of a [UltraStar Deluxe](https://github.com/UltraStar-Deluxe/USDX) fork contains **only this change**. Everything else is the same as in the original game.

**Based on the original version:** 2026.12.1+dev, development state of 2026-12-25 (commit [`1931780`](https://github.com/UltraStar-Deluxe/USDX/commit/1931780))

[Show the changes compared to the original game](https://github.com/UltraStar-Deluxe/USDX/compare/master...Gacek56:USDX:file-encoding-tool)

Other branches:

| Branch | Content |
|---|---|
| [`all-mods-included`](https://github.com/Gacek56/USDX/tree/all-mods-included) | **Complete version with all changes** |
| [`song-folder-selection`](https://github.com/Gacek56/USDX/tree/song-folder-selection) | Choose a song folder before sing, party and jukebox |
| [`Polish_letters`](https://github.com/Gacek56/USDX/tree/Polish_letters) | Covers for the Polish letters when songs are sorted by artist or title |

---

# UltraStar Deluxe

[![License](https://img.shields.io/badge/license-GPL--2.0--or--later-blue.svg)](LICENSE)

Official Project Website: https://usdx.eu/

![UltraStar Deluxe Logo](https://github.com/UltraStar-Deluxe/USDX/blob/master/icons/ultrastardx-icon_256.png)


### 1. About
This is a copy (fork) of UltraStar Deluxe, a free and open source karaoke game. The original game and its developers can be found at https://github.com/UltraStar-Deluxe/USDX, the project website is https://usdx.eu/.

This branch adds a tool that corrects the encoding of the song files. Older files are often not UTF-8, so special characters, for example Polish letters, are shown wrongly in the game.

- finds song files that are not UTF-8, have a BOM or a wrong `#ENCODING` tag
- shows the detected encoding, it can be changed for each file
- converts the selected files, with an optional backup and a log
- restores all or only selected files from a backup
- optionally adjusts scores and playlists to the corrected artist and title
- can copy all `.txt` files and remove header fields that are not used by the game
- optional check in the background after the start

### 2. Installation
These versions contain the original game and only the change of this branch:

| System | Download |
|---|---|
| Windows, without installation | [UltraStarDeluxe-file-encoding-tool-windows-portable.zip](https://github.com/Gacek56/USDX/releases/download/2026.12.1-file-encoding-tool/UltraStarDeluxe-file-encoding-tool-windows-portable.zip), unpack it and start `ultrastardx.exe` |
| Windows, installer | [UltraStarDeluxe-file-encoding-tool-windows-installer.exe](https://github.com/Gacek56/USDX/releases/download/2026.12.1-file-encoding-tool/UltraStarDeluxe-file-encoding-tool-windows-installer.exe) |
| Linux (x86_64) | [UltraStarDeluxe-file-encoding-tool-linux-x86_64.AppImage](https://github.com/Gacek56/USDX/releases/download/2026.12.1-file-encoding-tool/UltraStarDeluxe-file-encoding-tool-linux-x86_64.AppImage) |
| Linux (ARM64) | [UltraStarDeluxe-file-encoding-tool-linux-aarch64.AppImage](https://github.com/Gacek56/USDX/releases/download/2026.12.1-file-encoding-tool/UltraStarDeluxe-file-encoding-tool-linux-aarch64.AppImage) |

All versions of this fork are listed under [Releases](https://github.com/Gacek56/USDX/releases). They are unofficial and not digitally signed, so Windows may show a warning. There are no builds for macOS.

To compile it yourself, see the [instructions for compiling](https://github.com/Gacek56/USDX/blob/file-encoding-tool/COMPILING.md).

### 3. Configuration
Only the options that were added by this branch are described here. For all other options see the [original page](https://github.com/UltraStar-Deluxe/USDX#3-configuration).

#### File encoding tool
In the game: *Tools » File encoding*

| Option in section `[Game]` | Default | Meaning |
|---|---|---|
| `FileEncodingBackup` | `On` | Make a backup of the files before they are changed |
| `FileEncodingScores` | `On` | Also adjust scores and playlists to the corrected artist and title |
| `FileEncodingAtStart` | `Off` | Check the files in the background after the start |
| `FileEncodingRemoveEncoding`, `...Resolution`, `...Empty`, `...Album`, `...Source`, `...Youtube`, `...Length`, `...Fixer` | `Off` | Remove this header field, for example `#ENCODING` |

The backups are stored in the folder `songs_encoding_backup` next to the `songs` folder of the game, never inside of a song folder. They only contain the `.txt` files (and a copy of the scores and playlists), no music, videos or pictures.

### 4. Further documentation
See the original page of the UltraStar Deluxe project: https://github.com/UltraStar-Deluxe/USDX#4-further-documentation

### 5. Compiling
The game has an Autotools-based buildsystem and can be compiled by running `./autogen.sh && ./configure [--enable-debug] && make`. The executable will be `game/ultrastardx[.exe]`.

For extended information, dependencies, OS-specific notes and configure flags, see [COMPILING.md](COMPILING.md).

### 6. Making a release
See [RELEASING.md](RELEASING.md).
