## About this fork

This is a fork of [UltraStar Deluxe](https://github.com/UltraStar-Deluxe/USDX) with some additional features.

**Based on the original version:** 2026.12.1+dev, development state of 2026-12-25 (commit [`1931780`](https://github.com/UltraStar-Deluxe/USDX/commit/1931780))

Each change has its own branch based on the original game, and one branch contains all of them:

| Branch | Content |
|---|---|
| [`all-mods-included`](https://github.com/Gacek56/USDX/tree/all-mods-included) | **Complete version with all changes below** |
| [`file-encoding-tool`](https://github.com/Gacek56/USDX/tree/file-encoding-tool) | Finds song files that are not UTF-8, converts them and restores them from backups |
| [`song-folder-selection`](https://github.com/Gacek56/USDX/tree/song-folder-selection) | Choose a song folder before sing, party and jukebox |
| [`Polish_letters`](https://github.com/Gacek56/USDX/tree/Polish_letters) | Covers for the Polish letters when songs are sorted by artist or title |
| [`only-song-path`](https://github.com/Gacek56/USDX/tree/only-song-path) | Parameter `-OnlySongPath` to start the game with the songs of one folder only |

---

# UltraStar Deluxe

[![Build Status](https://github.com/Gacek56/USDX/actions/workflows/main.yml/badge.svg?branch=all-mods-included)](https://github.com/Gacek56/USDX/actions/workflows/main.yml?query=branch%3Aall-mods-included)
[![License](https://img.shields.io/badge/license-GPL--2.0--or--later-blue.svg)](LICENSE)

Official Project Website: https://usdx.eu/

![UltraStar Deluxe Logo](https://github.com/UltraStar-Deluxe/USDX/blob/master/icons/ultrastardx-icon_256.png)


### 1. About
This is a copy (fork) of UltraStar Deluxe, a free and open source karaoke game. The original game and its developers can be found at https://github.com/UltraStar-Deluxe/USDX, the project website is https://usdx.eu/.

This version contains the additional features listed above. Everything else is the same as in the original game.

### 2. Installation
#### This version *(this fork)*
| System | Download |
|---|---|
| Windows, without installation | [UltraStarDeluxe-all-mods-included-windows-portable.zip](https://github.com/Gacek56/USDX/releases/download/2026.12.1-all-mods-included/UltraStarDeluxe-all-mods-included-windows-portable.zip), unpack it and start `ultrastardx.exe` |
| Windows, installer | [UltraStarDeluxe-all-mods-included-windows-installer.exe](https://github.com/Gacek56/USDX/releases/download/2026.12.1-all-mods-included/UltraStarDeluxe-all-mods-included-windows-installer.exe) |
| Linux (x86_64) | [UltraStarDeluxe-all-mods-included-linux-x86_64.AppImage](https://github.com/Gacek56/USDX/releases/download/2026.12.1-all-mods-included/UltraStarDeluxe-all-mods-included-linux-x86_64.AppImage) |
| Linux (ARM64) | [UltraStarDeluxe-all-mods-included-linux-aarch64.AppImage](https://github.com/Gacek56/USDX/releases/download/2026.12.1-all-mods-included/UltraStarDeluxe-all-mods-included-linux-aarch64.AppImage) |

All versions of this fork are listed under [Releases](https://github.com/Gacek56/USDX/releases). They are unofficial and not digitally signed, so Windows may show a warning. There are no builds for macOS.

#### Original game
These installation channels contain the original game **without the changes of this fork**:
- installer (or portable version) for [the latest release](https://github.com/UltraStar-Deluxe/USDX/releases/latest)
- flatpak from [flathub](https://flathub.org/apps/eu.usdx.UltraStarDeluxe)
- Arch Linux [AUR](https://aur.archlinux.org/packages/ultrastardx-git)

### 3. Configuration
Only the options that were added by this fork are described here. They are stored in `config.ini` and can also be changed in the game. For all other options see the [original page](https://github.com/UltraStar-Deluxe/USDX#3-configuration).

#### File encoding tool *(this fork, branch `file-encoding-tool`)*
In the game: *Tools » File encoding*

| Option in section `[Game]` | Default | Meaning |
|---|---|---|
| `FileEncodingBackup` | `On` | Make a backup of the files before they are changed |
| `FileEncodingScores` | `On` | Also adjust scores and playlists to the corrected artist and title |
| `FileEncodingAtStart` | `Off` | Check the files in the background after the start |
| `FileEncodingRemoveEncoding`, `...Resolution`, `...Empty`, `...Album`, `...Source`, `...Youtube`, `...Length`, `...Fixer` | `Off` | Remove this header field, for example `#ENCODING` |

The backups are stored in the folder `songs_encoding_backup` next to the `songs` folder of the game, never inside of a song folder. They only contain the `.txt` files (and a copy of the scores and playlists), no music, videos or pictures.

#### Song folder selection *(this fork, branch `song-folder-selection`)*
In the game: *Tools » Options » Game*

| Option in section `[Game]` | Default | Meaning |
|---|---|---|
| `SongFolderMenu` | `On` | Show the folder selection before sing, party and jukebox |
| `SongFolder` | empty | The folder that was chosen last, empty for all songs |

The selection is shown if there are at least two folders with songs below the song directory.

#### Polish letters *(this fork, branch `Polish_letters`)*
There is no option. The covers are shown in the song selection if tabs are turned on and the songs are sorted by artist or title (*Tools » Options » Game*, or `Tabs=On` and `Sorting=Artist` or `Sorting=Title`).

#### Only one song folder *(this fork, branch `only-song-path`)*
This is a command line parameter, there is no option in the game:

```
ultrastardx.exe -OnlySongPath "C:\New songs"
```

Only the songs of this folder and its subfolders are loaded, for example to test new songs before they are moved into the library. The `songs` folder of the game, the `SongDir` entries in `config.ini` and the song folder selection are ignored for this start, nothing of them is changed. Without the parameter the game starts as usual.

### 4. Further documentation
See the original page of the UltraStar Deluxe project: https://github.com/UltraStar-Deluxe/USDX#4-further-documentation

### 5. Compiling
The game has an Autotools-based buildsystem and can be compiled by running `./autogen.sh && ./configure [--enable-debug] && make`. The executable will be `game/ultrastardx[.exe]`.

For extended information, dependencies, OS-specific notes and configure flags, see [COMPILING.md](COMPILING.md).

### 6. Making a release
See [RELEASING.md](RELEASING.md).
