## About this branch: Song folder selection

This branch of a [UltraStar Deluxe](https://github.com/UltraStar-Deluxe/USDX) fork contains **only this change**. Everything else is the same as in the original game.

**Based on the original version:** 2026.12.1+dev, development state of 2026-12-25 (commit [`1931780`](https://github.com/UltraStar-Deluxe/USDX/commit/1931780))

[Show the changes compared to the original game](https://github.com/UltraStar-Deluxe/USDX/compare/master...Gacek56:USDX:song-folder-selection)

Other branches:

| Branch | Content |
|---|---|
| [`all-mods-included`](https://github.com/Gacek56/USDX/tree/all-mods-included) | **Complete version with all changes** |
| [`file-encoding-tool`](https://github.com/Gacek56/USDX/tree/file-encoding-tool) | Finds song files that are not UTF-8, converts them and restores them from backups |
| [`Polish_letters`](https://github.com/Gacek56/USDX/tree/Polish_letters) | Covers for the Polish letters when songs are sorted by artist or title |

---

# UltraStar Deluxe

[![License](https://img.shields.io/badge/license-GPL--2.0--or--later-blue.svg)](LICENSE)

Official Project Website: https://usdx.eu/

![UltraStar Deluxe Logo](https://github.com/UltraStar-Deluxe/USDX/blob/master/icons/ultrastardx-icon_256.png)


### 1. About
This is a copy (fork) of UltraStar Deluxe, a free and open source karaoke game. The original game and its developers can be found at https://github.com/UltraStar-Deluxe/USDX, the project website is https://usdx.eu/.

This branch adds a screen to choose a song folder. It is shown before sing, party and jukebox and lists the first folder level below the song directory with the number of songs. Only the songs of the chosen folder are used then.

### 2. Installation
These versions contain the original game and only the change of this branch:

| System | Download |
|---|---|
| Windows, without installation | [UltraStarDeluxe-song-folder-selection-windows-portable.zip](https://github.com/Gacek56/USDX/releases/download/2026.12.1-song-folder-selection/UltraStarDeluxe-song-folder-selection-windows-portable.zip), unpack it and start `ultrastardx.exe` |
| Windows, installer | [UltraStarDeluxe-song-folder-selection-windows-installer.exe](https://github.com/Gacek56/USDX/releases/download/2026.12.1-song-folder-selection/UltraStarDeluxe-song-folder-selection-windows-installer.exe) |
| Linux (x86_64) | [UltraStarDeluxe-song-folder-selection-linux-x86_64.AppImage](https://github.com/Gacek56/USDX/releases/download/2026.12.1-song-folder-selection/UltraStarDeluxe-song-folder-selection-linux-x86_64.AppImage) |
| Linux (ARM64) | [UltraStarDeluxe-song-folder-selection-linux-aarch64.AppImage](https://github.com/Gacek56/USDX/releases/download/2026.12.1-song-folder-selection/UltraStarDeluxe-song-folder-selection-linux-aarch64.AppImage) |

All versions of this fork are listed under [Releases](https://github.com/Gacek56/USDX/releases). They are unofficial and not digitally signed, so Windows may show a warning. There are no builds for macOS.

To compile it yourself, see the [instructions for compiling](https://github.com/Gacek56/USDX/blob/song-folder-selection/COMPILING.md).

### 3. Configuration
Only the options that were added by this branch are described here. For all other options see the [original page](https://github.com/UltraStar-Deluxe/USDX#3-configuration).

#### Song folder selection
In the game: *Tools » Options » Game*

| Option in section `[Game]` | Default | Meaning |
|---|---|---|
| `SongFolderMenu` | `Off` | Show the folder selection before sing, party and jukebox |
| `SongFolder` | empty | The folder that was chosen last, empty for all songs |

The selection has to be turned on first. It is shown if there are at least two folders with songs below the song directory.

### 4. Further documentation
See the original page of the UltraStar Deluxe project: https://github.com/UltraStar-Deluxe/USDX#4-further-documentation

### 5. Compiling
The game has an Autotools-based buildsystem and can be compiled by running `./autogen.sh && ./configure [--enable-debug] && make`. The executable will be `game/ultrastardx[.exe]`.

For extended information, dependencies, OS-specific notes and configure flags, see [COMPILING.md](COMPILING.md).

### 6. Making a release
See [RELEASING.md](RELEASING.md).
